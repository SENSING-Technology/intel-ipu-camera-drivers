#### Linux kernel version

* Linux 6.18.23

#### Supported Camera Modules

* SHF3L
  * support max 8 cameras to bring up at the same time

* M3A
  * support max 8 cameras to bring up at the same time 

* SG3S_GMSL2F
  * support max 8 cameras to bring up at the same time 

* SG2-AR0233C-5200-G2A-HXXX
  * support max 8 cameras to bring up at the same time 

* SG2-IMX390C-5200-G2A-HXXX
  * support max 8 cameras to bring up at the same time 

* SG5-IMX490C-5300-GMSL2-HXXX
  * support max 6 cameras to bring up at the same time 

* SG8S-AR0820C-5300-G2A-HXXX
  * support max 4 cameras to bring up at the same time 

* SG8-OX08DC-5300-G2G-HXXX
  * support max 4 cameras to bring up at the same time 

* SG8-ISX028C-G2G-HXXX
  * support max 4 cameras to bring up at the same time 

* S56C
  * support max 4 cameras to bring up at the same time 

* SHW5G
  * support max 8 cameras to bring up at the same time 

* SI20-AR2020M-G2G-HXXX 
  * support max 6 cameras to bring up at the same time 

#### Quick Bring Up

#### 1. BIOS Setting

System I/O --> 
  ```
  Camera1: Disabled
  Camera2: Disabled
  Camera3: Disabled
  ```

System I/O --> Digital IO Port Configuration --> 
  ```
  PWM0: Enabled
  ```

#### 2. Connect the Camera to the ports on the adapter board.

   ![Camera](pictures/camera_connection.png)

   GroupA (CAM1/CAM2/CAM3/CAM4)

   GroupB (CAM5/CAM6/CAM7/CAM8)

#### 3. Install Required Dependencies
  Once Ubuntu 24.04 is installed on the Robinson Bay, install the required dependencies, including v4l-utils and acpica.

3.1 Install v4l-utils

  ```
  sudo apt install debhelper doxygen gcc git graphviz libasound2-dev libjpeg-dev libqt5opengl5-dev \
  libudev-dev libx11-dev meson pkg-config qtbase5-dev udev libsdl2-dev libbpf-dev llvm clang

  git clone git@github.com:gjasny/v4l-utils.git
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


#### 4. Install Kernel and Camera Driver

  Copy the driver package to the Robinson bay, run the command below to install kernel and camera driver.

  ```
  cd ROBINSON_BAY_INTEL_PTL_IPU7_CAMERA/
  chmod a+x ./install.sh
  sudo ./install.sh
  ```

  then, reboot the system
  ```
  sudo reboot
  ```

#### 5. Bring up the GMSL Camera

5.1 YUV GMSL2 CAMERAS

  This configuration file needs to be modified according to the actual YUV camera model connected, acpi/ipu7/robinson_bay/max96724_sensing_sgyuvcamx8_fs.asl

  The following fields need to be changed according to the actual situation

  ```
//Whether the deserializer uses trigger  mode. 1:Trigger 0:Non-trigger
#define EXTERNAL_FRAME_SYNC 0    

//Connect the trigger pin of the sensor to the add-on device; configuration is required by default. 7:MFP7 8:MFP8
#define DESCH_SER_FSIN_GPIO 7

//Actual camera model. sg3-isx031:M3A,SG3S_GMSL2F,SHF3L
#define CAM_MODULE "sg3-isx031"
  ```

| Camera Model                | CAM_MODULE  | DESCH_SER_FSIN_GPIO |
| :-------------------------- | :---------- | :-----------------: |
| SG3S-ISX031C-GMSL2F-HXXX    | sg3-isx031  |        MFP7         |
| SHF3L                       | sg3-isx031  |        MFP7         |
| M3A                         | sg3-isx031  |        MFP7         |
| SG2-AR0233C-5200-G2A-HXXX   | sg2-ar0233c |        MFP7         |
| SG2-IMX390C-5200-G2A-HXXX   | sg2-imx390  |        MFP7         |
| SG5-IMX490C-5300-GMSL2-HXXX | sg5-imx490c |        MFP8         |
| SG8S-AR0820C-5300-G2A-HXXX  | sg8-ar0820c |        MFP7         |
| SG8-OX08DC-5300-G2G-HXXX    | sg8-ox08dc  |        MFP7         |
| SG8-ISX028C-G2G-HXXX        | sg8-isx028c |        MFP7         |


  ```
  cd ROBINSON_BAY_INTEL_PTL_IPU7_CAMERA/
  chmod a+x script/acpi/*

  sudo ./script/acpi/gen_ssdt.sh ./acpi/ipu7/robinson_bay/max96724_sensing_sgyuvcamx8_fs.asl

  sudo update-grub
  sudo reboot
  ```
  Continue execution after waiting for the machine to restart
  ```
  cd ROBINSON_BAY_INTEL_PTL_IPU7_CAMERA/
  sudo ./script/acpi/mc-setup.sh
  ```


  Check the log output to identify the device node associated with each camera.

  ```
WARN: DES1 link 0: serializer has no v4l-subdev; skipping
WARN: DES1 link 1: serializer has no v4l-subdev; skipping
WARN: DES1 link 2: serializer has no v4l-subdev; skipping
WARN: DES1 link 3: serializer has no v4l-subdev; skipping
WARN: DES1 (\_SB_.PC00.DES1): no supported cameras discovered; skipping
Discovered topology:
  DES0  \_SB_.PC00.DES0                    max96724 0-0027 -> Intel IPU7 CSI2 0 (capture base /dev/video0)
    SER0  \_SB_.PC00.DES0.CH00.SER0          max96717 4-0040
    CAM0.0 \_SB_.PC00.DES0.CH00.SER0.CAM0     sgyuv 22-001a  (model=sgyuv, hid=INTSGYUV)
    SER1  \_SB_.PC00.DES0.CH01.SER1          max96717 15-0040
    CAM1.0 \_SB_.PC00.DES0.CH01.SER1.CAM1     sgyuv 23-001a  (model=sgyuv, hid=INTSGYUV)
    SER2  \_SB_.PC00.DES0.CH02.SER2          max96717 16-0040
    CAM2.0 \_SB_.PC00.DES0.CH02.SER2.CAM2     sgyuv 24-001a  (model=sgyuv, hid=INTSGYUV)
    SER3  \_SB_.PC00.DES0.CH03.SER3          max96717 17-0040
    CAM3.0 \_SB_.PC00.DES0.CH03.SER3.CAM3     sgyuv 25-001a  (model=sgyuv, hid=INTSGYUV)


Configuration summary:
  DES0 LINK0 PHY0        Sensor model    sgyuv
                 Stream          [single] 1920x1536  UYVY8_1X16       n/a FPS -->  /dev/video0
  DES0 LINK1 PHY0        Sensor model    sgyuv
                 Stream          [single] 1920x1536  UYVY8_1X16       n/a FPS -->  /dev/video1
  DES0 LINK2 PHY0        Sensor model    sgyuv
                 Stream          [single] 1920x1536  UYVY8_1X16       n/a FPS -->  /dev/video2
  DES0 LINK3 PHY0        Sensor model    sgyuv
                 Stream          [single] 1920x1536  UYVY8_1X16       n/a FPS -->  /dev/video3
  ```

  Print the camera frame rate

  ```
  ## Example: For Video0
  v4l2-ctl -d /dev/video0 --stream-mmap
  ```

Preview the camera feed

  ```
  ## Example: For Video0
  ## 1920X1536 For the current camera’s resolution, refer to the resolution settings printed when installing the driver for the other cameras
  
  gst-launch-1.0 -v \
      v4l2src device=/dev/video0 io-mode=mmap \
      ! 'video/x-raw,format=UYVY,width=1920,height=1536,framerate=30/1' \
      ! videoconvert \
      ! autovideosink sync=false
  ```

5.2 RAW GMSL2 CAMERAS

Just use the corresponding ASL configuration file for the camera actually connected.
(S56C, being a dual camera, can only be connected to ports 1, 3, 5, and 7)

  ```
  cd ROBINSON_BAY_INTEL_PTL_IPU7_CAMERA/
  chmod a+x script/acpi/* 
  
  #SHW5G
   sudo ./script/acpi/gen_ssdt.sh ./acpi/ipu7/robinson_bay/max96724_sensing_shw5gx8_fs.asl
  
  #S56C
  sudo ./script/acpi/gen_ssdt.sh ./acpi/ipu7/robinson_bay/max96724_sensing_s56cx4_fs.asl
  
  #AR2020
   sudo ./script/acpi/gen_ssdt.sh ./acpi/ipu7/robinson_bay/max96724_sensing_ar2020x8_fs.asl

  sudo update-grub
  sudo reboot
  ```
  Continue execution after waiting for the machine to restart
  ```
  cd ROBINSON_BAY_INTEL_PTL_IPU7_CAMERA/
  sudo ./script/acpi/mc-setup.sh
  ```
  Check the log output to identify the device node associated with each camera.

  ```
intel@intel-CEXD-INTRBL:~/workspace/Intel-MIPI-CSI-Camera-Reference-Driver$ sudo ./script/acpi/mc-setup.sh
WARN: DES1 link 0: serializer has no v4l-subdev; skipping
WARN: DES1 link 1: serializer has no v4l-subdev; skipping
WARN: DES1 link 2: serializer has no v4l-subdev; skipping
WARN: DES1 link 3: serializer has no v4l-subdev; skipping
WARN: DES1 (\_SB_.PC00.DES1): no supported cameras discovered; skipping
Discovered topology:
  DES0  \_SB_.PC00.DES0                    max96724 0-0027 -> Intel IPU7 CSI2 0 (capture base /dev/video0)
    SER0  \_SB_.PC00.DES0.CH00.SER0          max96717 4-0040
    CAM0.0 \_SB_.PC00.DES0.CH00.SER0.CAM0     shw5g 22-0010  (model=shw5g, hid=INTC1194)
    SER1  \_SB_.PC00.DES0.CH01.SER1          max96717 5-0040
    CAM1.0 \_SB_.PC00.DES0.CH01.SER1.CAM1     shw5g 23-0010  (model=shw5g, hid=INTC1194)
    SER2  \_SB_.PC00.DES0.CH02.SER2          max96717 15-0040
    CAM2.0 \_SB_.PC00.DES0.CH02.SER2.CAM2     shw5g 24-0010  (model=shw5g, hid=INTC1194)
    SER3  \_SB_.PC00.DES0.CH03.SER3          max96717 17-0040
    CAM3.0 \_SB_.PC00.DES0.CH03.SER3.CAM3     shw5g 25-0010  (model=shw5g, hid=INTC1194)


Configuration summary:
  DES0 LINK0 PHY0        Sensor model    shw5g
                 Stream          [single] 2560x1984  SGBRG10_1X10     n/a FPS -->  /dev/video0
  DES0 LINK1 PHY0        Sensor model    shw5g
                 Stream          [single] 2560x1984  SGBRG10_1X10     n/a FPS -->  /dev/video1
  DES0 LINK2 PHY0        Sensor model    shw5g
                 Stream          [single] 2560x1984  SGBRG10_1X10     n/a FPS -->  /dev/video2
  DES0 LINK3 PHY0        Sensor model    shw5g
                 Stream          [single] 2560x1984  SGBRG10_1X10     n/a FPS -->  /dev/video3
  ```
  Print the camera frame rate

  ```
  ## Example: For Video0
  v4l2-ctl -d /dev/video0 --stream-mmap
  ```

Preview the camera feed

  ```
  ## Example: For Video0

  #Install the Preview environment
  sudo apt install libexpat1-dev libjsoncpp-dev libgstreamer1.0-dev libgstreamer-plugins-base1.0-dev

  #Install icamerasrc
  #Refer to Intel's official GitHub and install the corresponding files
  #1. ipu7-camera-bins : https://github.com/intel/ipu7-camera-bins.git
  #2. ipu7-camera-hal  : https://github.com/intel/ipu7-camera-hal.git
  #3. icamerasrc       : https://github.com/intel/icamerasrc.git

  #Install the ISP files
  sudo ./script/acpi/install-isp-tuning.py

  #Set up the system environment
  unset XDG_RUNTIME_DIR
  export DISPLAY=:0; xhost +
  export GST_PLUGIN_PATH=/usr/lib/gstreamer-1.0
  export LIBVA_DRIVER_NAME=iHD
  export GST_GL_API=gles2
  export GST_GL_PLATFORM=egl
  export LIBVA_DRIVERS_PATH=/usr/lib/x86_64-linux-gnu/dri
  export PKG_CONFIG_PATH=/usr/local/lib/pkgconfig:/usr/lib64/pkgconfig:/usr/lib/pkgconfig
  export LD_LIBRARY_PATH=/usr/local/lib/pkgconfig:/usr/local/lib:/usr/lib64:/usr/lib:/usr/lib/x86_64-linux-gnu
  export logSink=terminal
  rm -rf ~/.cache/gstreamer-1.0

  #Preview S56C or SHW5G camera image
  #XXXXX-1 Set based on the naming when loading from the ISP file
  #eg:shw5g_acpi-1
  
  sudo env CAMERA_CFG_PATH=/etc/camera/ipu75xa/ \
    GST_PLUGIN_PATH=/usr/lib/gstreamer-1.0 \
    gst-launch-1.0 -v icamerasrc device-name=XXXXX-1 \
    num-vc=1 scene-mode=normal io-mode=userptr printfps=true \
    ! 'video/x-raw,format=NV12,width=1920,height=1080,framerate=30/1' \
    ! glimagesink sync=false
    
   #Preview AR2020 camera image
   gst-launch-1.0 -e -v \
  v4l2src device=/dev/video0 io-mode=mmap ! \
  'video/x-bayer,format=bggr10le,width=5120,height=3840' ! \
  queue max-size-buffers=3 max-size-bytes=0 max-size-time=0 leaky=downstream ! \
  bayer2rgb ! \
  'video/x-raw,format=RGBA' ! \
  videoconvert ! \
  videoscale ! \
  'video/x-raw,format=BGRx,width=1280,height=960' ! \
  waylandsink sync=false
  ```

#### 6. Camera Trigger Sync

  Perform the required hardware modifications according to "928999_Robinson Bay GMSL PWM Hardware Rework Fsync Guide_Rev1p0.pdf", and update the BIOS to version V06J2M13 or later.

6.1  Set the camera fsync Mode

  Update the corresponding asl configuration file located in the acpi/ipu7/robinson_bay directory.

  ```
  #define EXTERNAL_FRAME_SYNC 1
  ```

  Then, rerun the gen_ssdt.sh script and reboot the system.
  ```
  sudo ./script/acpi/gen_ssdt.sh ./acpi/ipu7/robinson_bay/xxxxx.asl

  sudo update-grub
  sudo reboot
  
  ```

6.2 Enable PWM Output

  ```
  chmod a+x ./pwm.sh
  sudo ./pwm.sh
  ```

6.3 bring up the camera

  Print the camera frame rate

  ```
  script/acpi/mc-setup.sh
  
  ## Example: For Video0
  v4l2-ctl -d /dev/video0 --stream-mmap
  ```