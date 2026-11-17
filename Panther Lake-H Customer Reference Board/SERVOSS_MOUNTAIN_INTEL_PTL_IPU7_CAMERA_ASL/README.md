#### Linux kernel version

* Ubuntu 24.04, x86_64; Linux `7.0.0-34-generic`.
* Install and boot this exact kernel before running `install.sh`; the script does not install a kernel.

#### Supported Camera Modules

* SHF3L

  * support max 8 cameras to bring up at the same time  
* M3A 

  * support max 8 cameras to bring up at the same time
* ISX031F 

  * support max 8 cameras to bring up at the same time
* S36

  * support max 4 cameras to bring up at the same time    
* S56

  * support max 4 cameras to bring up at the same time
  
#### Quick Bring Up

#### 1. BIOS Setting

CRB_Advanced --> SA Configuration --> MIPI Camera Configuration
  ```
  Camera1: Disabled
  Camera2: Disabled
  Camera3: Disabled
  Camera4: Disabled
  ```

#### 2. Connect the Camera to the ports on the adapter board.

   GroupA (CAM1/CAM2/CAM3/CAM4)

   GroupB (CAM5/CAM6/CAM7/CAM8)

#### 3. Install Required Dependencies
  Once Ubuntu 24.04 is installed on the PTL CRB, install the required dependencies, including v4l-utils and acpica.

3.1 Install v4l-utils

  ```
  sudo apt install debhelper doxygen gcc git graphviz libasound2-dev libjpeg-dev libqt5opengl5-dev \
  libudev-dev libx11-dev meson pkg-config qtbase5-dev udev libsdl2-dev libbpf-dev llvm clang ninja-build build-essential wget cpio kmod initramfs-tools

  git clone https://github.com/gjasny/v4l-utils.git
  cd v4l-utils/
  meson setup build/
  ninja -C build/
  sudo ninja -C build/ install
  ```

3.2 Install acpica

  ```
  sudo apt install flex bison

  wget https://github.com/acpica/acpica/releases/download/20260408/acpica-unix-20260408.tar.gz
  tar zxf ./acpica-unix-20260408.tar.gz
  cd acpica-unix-20260408
  make
  sudo make install
  ```


#### 4. Install Camera Drivers and ACPI Configuration

  Copy the completed driver package to the PTL CRB. Confirm `uname -r` reports `7.0.0-34-generic`, then run the commands below to install the precompiled drivers and ACPI configuration. The default mode is master/free-running (`EXTERNAL_FRAME_SYNC=0`).

  ```
  cd CRB_ASL_INTEL_PTL_IPU7_CAMERA/
  chmod a+x ./install.sh
  sudo ./install.sh
  ```

Before installation, edit `CAMERA` in `install.sh` to select the camera
configuration. The default is `CAMERA=8_isx031f_frame_sync` (ISX031F).
Keep `KERNEL=7.0.0-34-generic` for the precompiled drivers in this package.

In addition, the S36 and S56 cameras can only be connected to the link0 and link2 of the MAX96724.

For S56, change the `CAMERA` line inside `install.sh` to:

```bash
CAMERA=4_s56_frame_sync
```

Save the file, then install:

```bash
sudo ./install.sh
```

  then, reboot the system
  ```
  sudo reboot
  ```

#### 5. Bring up the GMSL Camera

5.1 Construct pipeline

  ```
  cd CRB_ASL_INTEL_PTL_IPU7_CAMERA/
  chmod a+x script/acpi/mc-setup.sh
  chmod a+x script/acpi/gen_ssdt.sh
  sudo ./script/acpi/mc-setup.sh
  ```

  Check the log output to identify the device node associated with each camera. The example below has only four cameras connected to DES0

  ```
WARN: DES1 link 0: serializer at \_SB_.PC00.DES1.CH00.SER0 has no v4l-subdev (driver loaded?); skipping
WARN: DES1 link 1: serializer at \_SB_.PC00.DES1.CH01.SER1 has no v4l-subdev (driver loaded?); skipping
WARN: DES1 link 2: serializer at \_SB_.PC00.DES1.CH02.SER2 has no v4l-subdev (driver loaded?); skipping
WARN: DES1 link 3: serializer at \_SB_.PC00.DES1.CH03.SER3 has no v4l-subdev (driver loaded?); skipping
WARN: DES1 (\_SB_.PC00.DES1): no supported cameras discovered; skipping
Discovered topology:
  DES0  \_SB_.PC00.DES0                    max96724 1-0027 -> Intel IPU7 CSI2 0 (capture base /dev/video0)
    SER0  \_SB_.PC00.DES0.CH00.SER0          max96717 7-0040
    CAM0  \_SB_.PC00.DES0.CH00.SER0.CAM0     isx031 27-001a  (model=isx031, hid=INTC113C)
    SER1  \_SB_.PC00.DES0.CH01.SER1          max96717 8-0040
    CAM1  \_SB_.PC00.DES0.CH01.SER1.CAM1     isx031 28-001a  (model=isx031, hid=INTC113C)
    SER2  \_SB_.PC00.DES0.CH02.SER2          max96717 18-0040
    CAM2  \_SB_.PC00.DES0.CH02.SER2.CAM2     isx031 29-001a  (model=isx031, hid=INTC113C)
    SER3  \_SB_.PC00.DES0.CH03.SER3          max96717 19-0040
    CAM3  \_SB_.PC00.DES0.CH03.SER3.CAM3     isx031 30-001a  (model=isx031, hid=INTC113C)


Configuration summary:
  DES0 LINK0     Sensor model    isx031
                 Stream          [single] 1920x1536  UYVY8_1X16    30.000 FPS -->  /dev/video0
  DES0 LINK1     Sensor model    isx031
                 Stream          [single] 1920x1536  UYVY8_1X16    30.000 FPS -->  /dev/video1
  DES0 LINK2     Sensor model    isx031
                 Stream          [single] 1920x1536  UYVY8_1X16    30.000 FPS -->  /dev/video2
  DES0 LINK3     Sensor model    isx031
                 Stream          [single] 1920x1536  UYVY8_1X16    30.000 FPS -->  /dev/video3
  ```

5.2 Print the camera frame rate

  ```
  ## Example: For Video0
  v4l2-ctl -d /dev/video0 --stream-mmap
  ```

5.3 Preview the camera feed

  ```
  ## Example: For Video0
  gst-launch-1.0 -v \
      v4l2src device=/dev/video0 io-mode=mmap \
      ! 'video/x-raw,format=UYVY,width=1920,height=1536,framerate=30/1' \
      ! videoconvert \
      ! autovideosink sync=false
  ```

5.3.1Preview S56 (VB1940 RAW10)

Install the Bayer conversion plugin:

```bash
sudo apt install gstreamer1.0-tools gstreamer1.0-plugins-base gstreamer1.0-plugins-good gstreamer1.0-plugins-bad gstreamer1.0-x
```

Run this from a terminal in the CRB desktop session. Replace `/dev/video0`
with the node reported by mc-setup.sh; 

```bash
gst-launch-1.0 -e \
  v4l2src device=/dev/video0 io-mode=mmap ! \
  'video/x-bayer,format=grbg10le,width=2560,height=1984,framerate=30/1' ! \
  queue max-size-buffers=2 max-size-bytes=0 max-size-time=0 leaky=downstream ! \
  bayer2rgb ! videoconvert ! videoscale ! \
  'video/x-raw,width=1280,height=992' ! autovideosink sync=false
```

5.4 Modify the video link

 If you are using the same PORT port and have not connected all four cameras, you need to follow the following steps to change the configuration file in order to obtain the correct images.

 a.Locate the corresponding asl configuration file in the acpi/ipu7/ptl_crb directory.

 b.Depending on the actual connection method, comment out the link paths that are not connected.

 For instance, I am using the ISX031F camera, which is connected to PORT0, 1, and 2 of the GMSL0 port. Port 3 is not connected to the camera.Then you need to modify the corresponding ASL file, acpi/ipu7/ptl_crb /8_isx031f_frame_sync.asl.In Device (DES0), disable all settings for LINK3,

 Then run the "install.sh" script again to compile and install, and finally restart and configure the pipeline.

#### 6. Camera Trigger Sync

Not supported