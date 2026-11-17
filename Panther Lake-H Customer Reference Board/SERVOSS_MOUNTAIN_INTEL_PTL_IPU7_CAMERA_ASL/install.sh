#!/bin/bash
set -e
cd "$(dirname "$0")"

# CAMERA CONFIG：
# SHF3L:  		8_shf3l_frame_sync
# M3A:  		8_m3a_frame_sync
# SG3S_GMSL2F:  8_isx031f_frame_sync
# S36:			4_s36_frame_sync
# S56: 			4_s56_frame_sync
# 
CAMERA=8_isx031f_frame_sync
KERNEL=7.0.0-34-generic

# Install SSDT.
mkdir -p /etc/default/grub.d
bash script/acpi/gen_ssdt.sh "acpi/ipu7/ptl_crb/$CAMERA.asl"

# Install precompiled drivers and firmware.
mkdir -p "/lib/modules/$KERNEL/updates/dkms"
find drivers ipu7-drivers -type f -name '*.ko' -exec cp -t "/lib/modules/$KERNEL/updates/dkms" {} +
cp -r firmware/. /lib/firmware/

# Configure GRUB.
cat > /etc/default/grub.d/ssdt.cfg <<EOF
GRUB_EARLY_INITRD_LINUX_CUSTOM="img_ssdt.img"
EOF

# Update modules and boot files.
depmod -a "$KERNEL"
update-initramfs -u -k "$KERNEL"
update-grub
