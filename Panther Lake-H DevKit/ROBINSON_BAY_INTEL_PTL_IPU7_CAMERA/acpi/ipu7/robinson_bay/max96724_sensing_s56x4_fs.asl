/*
 * SPDX-License-Identifier: GPL-2.0
 * Copyright (c) 2026 Intel Corporation.
 *
 * SSDT overlay for S56C with external frame sync on Robinson Bay.
 *   DES0 connects I2C0 to IPU port 0 through PHY0.
 *   DES1 connects I2C1 to IPU port 2 through PHY2.
 *   Both MAX96724 deserializers use 2-trio C-PHY and populate links 0 and 2.
 *   Each link has two VB1940 sensors behind a MAX9295D serializer.
 *   Serializer MFP3 and MFP8 reset the sensors. MFP7 drives their shared FSIN.
 *
 * DES-level defines (set per DESx, undef'd at the end of each Device):
 *   DES_PHY_TYPE             - DES PHY type (0 for CPHY, 1 for DPHY)
 *   DES_I2C_ADDR             - DES I2C slave address (e.g. 0x0027 for MAX96724)
 *   DES_INTERNAL_PHY         - DES internal PHY (PHY0 = 4, PHY1 = 5, PHY2 = 6, PHY3 = 7)
 *   DES_TO_MIPI_PORT         - DES connected to IPU0 MIPI port (e.g. 0/1/2/3)
 *   DES_I2C_BUS              - DES I2C bus path (e.g. "\\_SB.PC00.I2C1")
 *   DES_PATH                 - DES ACPI path string (e.g. "\\_SB.PC00.DES0")
 *   DES_REF                  - DES ACPI namespace reference (e.g. \_SB.PC00.DES0)
 *   DES_PIPE_STR_AUTOSELECT  - DES pipe stream autoselect (0/1)
 *
 * Channel-level defines (set per CHxx, undef'd by _des_ch_common_s56.asl):
 *   DESCH_LINK_NUM           - Channel/link number (0..3 for MAX96724) - used for _ADR, reg, SER remote port
 *   DESCH_CH                 - Channel device name (e.g. CH00)
 *   DESCH_SER                - Serializer device name (e.g. SER0)
 *   DESCH_CAM                - Camera device name (e.g. CAM0)
 *   DESCH_SER_I2C            - SER I2C slave address (e.g. 0x40 for MAX9295D)
 *   DESCH_CH_PATH            - CHxx ACPI path string (e.g. "\\_SB.PC00.DES0.CH00")
 *   DESCH_SER_PATH           - SERx ACPI path string (e.g. "\\_SB.PC00.DES0.CH00.SER0")
 *   DESCH_SER_REF            - SERx ACPI namespace reference (e.g. \_SB.PC00.DES0.CH00.SER0)
 *   DESCH_SER_GPIOREF        - SERx GPIO controller reference (e.g. ^^SER0)
 *   DESCH_SER_EXTRA_GPIO_PIN - Optional: Extra SER GPIO pin number
 *   EXTERNAL_FRAME_SYNC      - Optional: Camera external frame sync FSIN GPIO enablement
 *   CAM_ALIAS                - Camera alias I2C address used in i2c-alias-pool of the SER
 *   CAM_LANES                - Number of MIPI data lanes for the camera (e.g. 2, 4)
 */

DefinitionBlock ("", "SSDT", 2, "", "IMG_IPU", 0x20260513)
{
    External (_SB.PC00, DeviceObj)

    Include ("_ipu.asl")

    Scope (\_SB.PC00)
    {
        Device (DES0)
        {
            #define EXTERNAL_FRAME_SYNC 1

            // DES-level defines for DES0
            #define DES_PHY_TYPE 0
            #define DES_LANES 2
            #define DES_I2C_ADDR 0x0027
            #define DES_INTERNAL_PHY 4
            #define DES_TO_MIPI_PORT 0
            #define DES_I2C_BUS "\\_SB.PC00.I2C0"
            #define DES_PATH "\\_SB.PC00.DES0"
            #define DES_REF \_SB.PC00.DES0
            #define LINK_FREQ 1000000000
            #define DES_FSIN_GPIO_PIN 7
            #define DES_PIPE_STR_AUTOSELECT 0
            #include "_des_common_max96724.asl"

            // Channel 0
            #define DESCH_LINK_NUM 0
            #define DESCH_CH CH00
            #define DESCH_SER SER0
            #define DESCH_SER_I2C 0x40
            #define DESCH_CH_PATH "\\_SB.PC00.DES0.CH00"
            #define DESCH_SER_PATH "\\_SB.PC00.DES0.CH00.SER0"
            #define DESCH_SER_REF \_SB.PC00.DES0.CH00.SER0
            #define DESCH_CAM CAM0
            #define DESCH_SER_GPIOREF ^^^SER0
            #define CAM_ALIAS 0x54, 0x55
            #define DESCH_RESET_GPIO_PIN    3
            #define DESCH_RESET_GPIO_PIN2   8
            #define DESCH_EXTRA_GPIO_PIN    7
            #define DESCH_CAM_FSIN_GPIO 1
            #define DESCH_SER_FSIN_GPIO 7
            #define DESCH_SER_FSYNC_RX_ID 7
            #include "_des_ch_common_s56.asl"

            // Clean up DES0-level defines
            #undef DESCH_SER_FSIN_GPIO
            #undef DESCH_SER_FSYNC_RX_ID
            #undef DES_PHY_TYPE
            #undef DES_I2C_ADDR
            #undef DES_I2C_BUS
            #undef DESCH_SER_I2C
            #undef DESCH_SER_GPIOREF
            #undef CAM_ALIAS
            #undef CAM_LANES
            #undef DESCH_LINK_NUM
#ifdef DESCH_SER_EXTRA_GPIO_PIN
            #undef DESCH_SER_EXTRA_GPIO_PIN
#endif
#ifdef DESCH_CAM_FSIN_GPIO
            #undef DESCH_CAM_FSIN_GPIO
#endif
			// Channel 1 is not populated
			// Channel 2
			#define DESCH_LINK_NUM 2
			#define DESCH_CH CH02
			#define DESCH_SER SER2
			#define DESCH_SER_I2C 0x40
			#define DESCH_CH_PATH "\\_SB.PC00.DES0.CH02"
			#define DESCH_SER_PATH "\\_SB.PC00.DES0.CH02.SER2"
			#define DESCH_SER_REF \_SB.PC00.DES0.CH02.SER2
			#define DESCH_CAM CAM2
			#define DESCH_SER_GPIOREF ^^^SER2
			#define CAM_ALIAS 0x56, 0x57
			#define DESCH_RESET_GPIO_PIN    3
			#define DESCH_RESET_GPIO_PIN2   8
			#define DESCH_EXTRA_GPIO_PIN    7
			#define DESCH_CAM_FSIN_GPIO 1
            #define DESCH_SER_FSIN_GPIO 7
            #define DESCH_SER_FSYNC_RX_ID 7
			#include "_des_ch_common_s56.asl"

			// Clean up DES0-level defines

            #undef DESCH_SER_FSIN_GPIO
            #undef DESCH_SER_FSYNC_RX_ID
            #undef EXTERNAL_FRAME_SYNC
            #undef DES_FSIN_GPIO_PIN
			#undef DES_PHY_TYPE
			#undef DES_I2C_ADDR
			#undef DES_I2C_BUS
			#undef DESCH_SER_I2C
			#undef DESCH_SER_GPIOREF
			#undef CAM_ALIAS
			#undef CAM_LANES
			#undef DESCH_LINK_NUM

		    #undef DESCH_CAM_FSIN_GPIO
            #undef DES_LANES
            #undef DES_INTERNAL_PHY
            #undef DES_TO_MIPI_PORT
            #undef DES_PATH
            #undef DES_REF
            #undef LINK_FREQ
            #undef DES_PIPE_STR_AUTOSELECT
        }

        Device (DES1)
        {
            #define EXTERNAL_FRAME_SYNC 0
            #define DES_PHY_TYPE 0
            #define DES_LANES 2
            #define DES_I2C_ADDR 0x0027
            #define DES_INTERNAL_PHY 6
            #define DES_TO_MIPI_PORT 2
            #define DES_I2C_BUS "\\_SB.PC00.I2C1"
            #define DES_PATH "\\_SB.PC00.DES1"
            #define DES_REF \_SB.PC00.DES1
            #define LINK_FREQ 1000000000
            #define DES_FSIN_GPIO_PIN 7
            #define DES_PIPE_STR_AUTOSELECT 0
            #include "_des_common_max96724.asl"

            // Link 0
            #define DESCH_LINK_NUM 0
            #define DESCH_CH CH00
            #define DESCH_SER SER0
            #define DESCH_SER_I2C 0x40
            #define DESCH_CH_PATH "\\_SB.PC00.DES1.CH00"
            #define DESCH_SER_PATH "\\_SB.PC00.DES1.CH00.SER0"
            #define DESCH_SER_REF \_SB.PC00.DES1.CH00.SER0
            #define DESCH_SER_GPIOREF ^^^SER0
            #define CAM_ALIAS 0x54, 0x55
            #define DESCH_RESET_GPIO_PIN 3
            #define DESCH_RESET_GPIO_PIN2 8
            #define DESCH_SER_FSIN_GPIO 7
            #define DESCH_SER_FSYNC_RX_ID 7
            #include "_des_ch_common_s56.asl"
            #undef DESCH_SER_FSIN_GPIO
            #undef DESCH_SER_FSYNC_RX_ID

            // Link 2
            #define DESCH_LINK_NUM 2
            #define DESCH_CH CH02
            #define DESCH_SER SER2
            #define DESCH_SER_I2C 0x40
            #define DESCH_CH_PATH "\\_SB.PC00.DES1.CH02"
            #define DESCH_SER_PATH "\\_SB.PC00.DES1.CH02.SER2"
            #define DESCH_SER_REF \_SB.PC00.DES1.CH02.SER2
            #define DESCH_SER_GPIOREF ^^^SER2
            #define CAM_ALIAS 0x56, 0x57
            #define DESCH_RESET_GPIO_PIN 3
            #define DESCH_RESET_GPIO_PIN2 8
            #define DESCH_SER_FSIN_GPIO 7
            #define DESCH_SER_FSYNC_RX_ID 7
            #include "_des_ch_common_s56.asl"
            #undef DESCH_SER_FSIN_GPIO
            #undef DESCH_SER_FSYNC_RX_ID

            #undef EXTERNAL_FRAME_SYNC
            #undef DES_PHY_TYPE
            #undef DES_I2C_ADDR
            #undef DES_I2C_BUS
            #undef DES_FSIN_GPIO_PIN
            #undef DES_LANES
            #undef DES_INTERNAL_PHY
            #undef DES_TO_MIPI_PORT
            #undef DES_PATH
            #undef DES_REF
            #undef LINK_FREQ
            #undef DES_PIPE_STR_AUTOSELECT
        }
    }
}
