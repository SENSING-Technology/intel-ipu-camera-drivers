#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-2.0

"""Install IPU75XA tuning and CamHAL profiles for routed GMSL cameras."""

import argparse
from collections import defaultdict
from copy import deepcopy
from dataclasses import dataclass, field
import fcntl
import json
import os
from pathlib import Path
import re
import shutil
import subprocess
from tempfile import TemporaryDirectory, mkdtemp


CONFIG_ROOT = Path(__file__).resolve().parents[2] / "config"
SENSORS = {"s56c": "vb1940", "shw5g": "shw5g"}
COMMON = Path("libcamhal_configs.json")
SHARED_PROFILES = (Path("pipe_scheduler_profiles.json"), Path("pnp_profiles.json"))

ENTITY = re.compile(r"^- entity \d+: (.+) \(\d+ pads?, \d+ links?\b")
PAD = re.compile(r"^\s+pad(\d+):")
LINK = re.compile(r'^\s+-> "(.+)":(\d+) \[ENABLED\b')
ROUTE = re.compile(r"^\s+(\d+)/(\d+) -> (\d+)/(\d+) \[ACTIVE\b")
ACPI_CAMERA = re.compile(r"\.DES(\d+)\.CH0([0-3])\.SER[0-3](?:\.CH0[01])?\.CAM[0-3]$")
JSON_TOKEN = re.compile(r'"(?:\\.|[^"\\])*"|//[^\n]*|/\*[\s\S]*?\*/')


@dataclass
class Entity:
    device: Path | None = None
    routes: dict = field(default_factory=lambda: defaultdict(list))
    links: dict = field(default_factory=lambda: defaultdict(list))


@dataclass
class Capture:
    acpi: str
    csi: str
    vc: int
    vc_count: int
    entity: str
    device: Path


def read_topology(media):
    output = subprocess.run(["media-ctl", "-d", media, "-p"], text=True,
                            capture_output=True, env={**os.environ, "LC_ALL": "C"})
    if output.returncode:
        raise ValueError(output.stderr.strip() or f"Could not read {media}")
    entities = {}
    entity = None
    for line in output.stdout.splitlines():
        if match := ENTITY.match(line):
            entity = entities[match[1]] = Entity()
            pad = None
        elif entity is not None:
            if line.lstrip().startswith("device node name "):
                entity.device = Path(line.split()[-1])
            elif match := PAD.match(line):
                pad = int(match[1])
            elif match := ROUTE.match(line):
                sink_pad, sink_stream, source_pad, source_stream = map(int, match.groups())
                entity.routes[sink_pad, sink_stream].append((source_pad, source_stream))
            elif (match := LINK.match(line)) and pad is not None:
                entity.links[pad].append((match[1], int(match[2])))
    return entities


def find_capture(entities, sensor_name):
    sensor = entities[sensor_name]
    if sensor.device is None:
        raise ValueError(f"{sensor_name}: missing V4L2 subdevice node")
    acpi_file = Path("/sys/class/video4linux") / sensor.device.name / "device/firmware_node/path"
    acpi = acpi_file.read_text().strip()
    if not ACPI_CAMERA.search(acpi):
        raise ValueError(f"{sensor_name}: unsupported GMSL ACPI path {acpi}")

    # VB1940 and SHW5G each produce a single stream on source pad 0.
    name, pad, stream = sensor_name, 0, 0
    csi = None
    visited = set()
    while (name, pad, stream) not in visited:
        visited.add((name, pad, stream))
        links = entities[name].links.get(pad, [])
        if len(links) != 1:
            break
        name, sink = links[0]
        entity = entities[name]
        if name.startswith("Intel IPU7 ISYS Capture ") and entity.device and csi:
            return Capture(acpi, csi, vc, vc_count, name, entity.device)
        if name.startswith("Intel IPU7 CSI2 "):
            csi, vc = name, stream
            vc_count = len({sid for port, sid in entity.routes if port == sink})
        routes = entity.routes.get((sink, stream), [])
        if len(routes) != 1:
            break
        pad, stream = routes[0]
    raise ValueError(f"{sensor_name}: no unique active capture route. Run script/acpi/mc-setup.sh first.")


def read_json(text):
    # CamHAL accepts C/C++ comments. Leave comment markers inside strings intact.
    without_comments = JSON_TOKEN.sub(
        lambda match: " " * len(match[0]) if match[0].startswith("/") else match[0], text
    )
    return json.loads(without_comments), without_comments


def configure_common(text, models):
    common, uncommented = read_json(text)
    available = common["Common"]["availableSensors"]
    supported = set(SENSORS.values())
    sensors = [name for name in available if name not in supported]
    sensors.extend(SENSORS[model] for model in models)
    if sensors == available:
        return text
    key = re.search(r'"availableSensors"\s*:\s*(?=\[)', uncommented)
    if not key:
        raise ValueError("Cannot locate availableSensors in the CamHAL configuration")
    _, length = json.JSONDecoder().raw_decode(uncommented[key.end():])
    line_start = text.rfind("\n", 0, key.start()) + 1
    indent = re.match(r"[ \t]*", text[line_start:key.start()])[0]
    array = json.dumps(sensors, indent=4).replace("\n", "\n" + indent)
    return text[:key.end()] + array + text[key.end() + length:]


def build_profiles(entities, models):
    files = {}
    mapped_devices = set()
    for model in models:
        sensor_name = SENSORS[model]
        source = CONFIG_ROOT / model / "ipu75xa"
        profile_path = Path("sensors") / f"{sensor_name}.json"
        profile = json.loads((source / profile_path).read_text())
        settings = profile["CameraSettings"]
        template = settings["Sensor"][0]
        captures = sorted((find_capture(entities, name) for name in entities
                           if name.split(" ", 1)[0] == sensor_name),
                          key=lambda capture: capture.acpi)
        slots = []
        for index, capture in enumerate(captures, start=1):
            des, link = map(int, ACPI_CAMERA.search(capture.acpi).groups())
            number = 4 * des + link + 1 if model == "shw5g" else index
            sensor = deepcopy(template)
            sensor["name"] = f"{sensor_name}_acpi-{number}"
            sensor["description"] = f"{model.upper()} {capture.acpi}"
            sensor["vcId"] = capture.vc
            sensor["vcCount"] = capture.vc_count
            nodes = sensor["MediaCtlConfig"][0]["videonode"]
            for node in nodes:
                if node["videoNodeType"] == "VIDEO_GENERIC":
                    node["name"] = capture.entity
                elif node["videoNodeType"] == "VIDEO_ISYS_RECEIVER":
                    node["name"] = capture.csi
                elif node["videoNodeType"] == "VIDEO_PIXEL_ARRAY":
                    node["acpiName"] = capture.acpi
            if capture.device in mapped_devices:
                raise ValueError(f"{capture.device} is assigned to more than one sensor")
            mapped_devices.add(capture.device)
            slots.append(sensor)
            print(f'{sensor["name"]}: {capture.device}, {capture.csi}, VC {capture.vc}')

        settings["Sensor"] = slots
        files[profile_path] = (json.dumps(profile, indent=2) + "\n").encode()
        assets = [Path(config[2] + ".aiqb") for config in template["supportedTuningConfig"]]
        assets.append(Path("gcss") / template["graphSettingsFile"])
        for path in assets:
            data = (source / path).read_bytes()
            if files.setdefault(path, data) != data:
                raise ValueError(f"Selected tuning configurations use different data for {path}")
    return files


def install_files(destination, files, models):
    destination.mkdir(parents=True, exist_ok=True)
    directory_fd = os.open(destination, os.O_RDONLY | os.O_DIRECTORY)
    try:
        fcntl.flock(directory_fd, fcntl.LOCK_EX)
        source = CONFIG_ROOT / models[0] / "ipu75xa"
        for path in SHARED_PROFILES:
            if not (destination / path).exists():
                files[path] = (source / path).read_bytes()
        config = destination / COMMON
        base = config if config.exists() else source / COMMON
        files[COMMON] = configure_common(base.read_text(), models).encode()
        changed = [path for path, data in files.items()
                   if not (destination / path).is_file()
                   or (destination / path).read_bytes() != data]
        if not changed:
            print(f"ISP tuning is already current in {destination}")
            return
        existing = [path for path in changed if (destination / path).exists()]
        if existing:
            backup = Path(mkdtemp(prefix=".isp-tuning-backup-", dir=destination))
            for path in existing:
                (backup / path).parent.mkdir(parents=True, exist_ok=True)
                shutil.copy2(destination / path, backup / path)
            print(f"Backup: {backup}")

        # Prepare all files before replacing any, and publish the common config last.
        with TemporaryDirectory(prefix=".isp-tuning-", dir=destination) as temp:
            staging = Path(temp)
            for index, path in enumerate(changed):
                (destination / path).parent.mkdir(parents=True, exist_ok=True)
                entry = staging / str(index)
                entry.write_bytes(files[path])
                entry.chmod(0o644)
            for index, path in enumerate(changed):
                (staging / str(index)).replace(destination / path)
        print(f"Installed {', '.join(models)} ISP tuning in {destination}")
    finally:
        os.close(directory_fd)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("sensor", nargs="?", default="auto",
                        choices=("auto", "s56c", "shw5g", "mixed"),
                        help="sensor selection (default: detect cameras in the media graph)")
    parser.add_argument("--media", default="/dev/media0", help="IPU7 media device")
    parser.add_argument("--dest", type=Path, default=Path("/etc/camera/ipu75xa"),
                        help="CamHAL configuration directory")
    args = parser.parse_args()

    try:
        entities = read_topology(args.media)
        detected = {name.split(" ", 1)[0] for name in entities}
        models = ([model for model in SENSORS if SENSORS[model] in detected]
                  if args.sensor == "auto" else
                  list(SENSORS) if args.sensor == "mixed" else [args.sensor])
        if not models:
            raise ValueError(f"No S56C (vb1940) or SHW5G camera found on {args.media}")
        for model in models:
            if SENSORS[model] not in detected:
                raise ValueError(f"{model} camera not found on {args.media}")
        install_files(args.dest, build_profiles(entities, models), models)
    except (OSError, ValueError, KeyError, TypeError) as error:
        parser.exit(1, f"{parser.prog}: {error}\n")


if __name__ == "__main__":
    main()
