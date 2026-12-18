/*
 * SPDX-License-Identifier: GPL-2.0
 * Copyright (c) 2026 Intel Corporation.
 *
 * CAM-level defines expected by caller:
 *   DESCH_SER_REF      - Path to parent SER (e.g. \_SB.PC00.DESx.CHxx.SERx), used in _DEP
 *   DESCH_SER_PATH     - Path to parent SER (e.g. "\\_SB.PC00.DESx.CHxx.SERx"), used in CSI2Bus and GpioIo
 *   DESCH_SER_GPIOREF  - GPIO controller path for SER (e.g. ^^SERx), used in gpio resources (e.g. reset-gpios)
 *   DESCH_CAM_FSIN_GPIO - (Optional) Add fsin-gpio resource if defined
 *   CAM_LANES    - Number of MIPI data lanes for the camera
 */
Method (_STA, 0, NotSerialized)  // _STA: Status
{
    Return (0x0F)
}

Method (_HID, 0, NotSerialized)  // _HID: Hardware ID
{
    Return ("INTC1940") // VB1940
}

Name(_CRS, ResourceTemplate ()  // _CRS: Current Resource Settings
{
    /*
     * mipi-disco-img.c will use the information in CSI2Bus to create fwnode.
     * CAMx Local Port -> SERx Remote Port
     * CAMx PRT0 -> SERx PRT0 or PRT1
     */
    CSI2Bus(
        DeviceInitiated,        // SlaveMode
        1,                      // PhyType (1 for DPHY)
        0,                      // LocalPort (VB1940 only 1 PHY)
        DESCH_SER_PATH,         // ResourceSource (Path to parent SERx, e.g. "\\_SB.PC00.DESx.CHxx.SERx")
        CAM_CSI_REMOTE_PORT,    // ResourceSourceIndex (e.g. 0 for SERx PRT0)
        ,                       // ResourceUsage
        ,                       // DescriptorName
        )                       // VendorData

    I2cSerialBusV2 (
        SERCH_CAM_I2C,                 // SlaveAddress (VB1940: CAM0 0x11, CAM1 0x10)
        ControllerInitiated,    // SlaveMode
        0x00061A80,             // ConnectionSpeed
        AddressingMode7Bit,     // AddressingMode
        DESCH_SER_PATH,         // ResourceSource (Path to parent SER, e.g. "\\_SB.PC00.DESx.CHxx.SERx")
        0x00,                   // ResourceSourceIndex
        ResourceConsumer,       // ResourceUsage
        ,                       // DescriptorName
        Exclusive,              // Shared
        )                       // VendorData
})

Name (_DEP, Package (0x01)  // _DEP: Dependencies
{
    DESCH_SER_REF
})

Name (_DSD, Package ()  // _DSD: Device-Specific Data
{

    ToUUID("daffd814-6eba-4d8c-8a91-bc9bbf4aa301"), // Device Properties for _DSD
    Package ()
    {
        Package () { "mipi-img-clock-frequency", 96000000 }, // 96 MHz
        /*
         * Sensor specific GPIOs, reset-gpios will be used by vb1940.c
         * when devm_gpiod_get_optional is being called with "reset" consumer.
         * For details, please refer to ACPI GPIO binding documentation
         * https://www.kernel.org/doc/html/latest/firmware-guide/acpi/gpio-properties.html
         *
         * DESCH_SER_GPIOREF is the GPIO controller from parent SERx
         * 0 is the GPIO pin group in parent SERx
         * DESCH_SER_GPIORESETID selects MFP3 or MFP8 in the SER GPIO resource
         * 1 is active low for reset
         * 
         */
        Package () { "reset-gpios", Package () { DESCH_SER_GPIOREF, 0, DESCH_SER_GPIORESETID, 1 } },
        /*
        * FSIN GPIOs, fsin-gpios will be used by vb1940.c
        * when devm_gpiod_get_optional is being called with "fsin" consumer.
        *
        * DESCH_SER_GPIOREF is the GPIO controller from parent SERx
        * 0 is the GPIO pin group in parent SERx
        * DESCH_SER_GPIOFSINID selects MFP7 in the SER GPIO resource
        * 1 is active low: the driver's logical 0 drives MFP7 physically high
        *
        */
#ifdef DESCH_CAM_FSIN_GPIO
        Package () { "fsin-gpios", Package () { DESCH_SER_GPIOREF, 0, DESCH_SER_GPIOFSINID, 1 } },
#endif        
#ifdef EXTERNAL_FRAME_SYNC
        Package () { "gmsl-frame-sync-enable", EXTERNAL_FRAME_SYNC },
#else
        Package () { "gmsl-frame-sync-enable", 0 },
#endif
    },
    ToUUID("dbb8e3e6-5886-4ba6-8795-1319f52a966b"), // Hierarchical Data Extension
    Package ()
    {
        Package () { "mipi-img-port-0", "PRT0" }, // to ser
    },
})

Name (PRT0, Package()
{
    ToUUID("daffd814-6eba-4d8c-8a91-bc9bbf4aa301"),
    Package ()
    {
        Package () { "mipi-img-clock-lanes", 0 },
        Package () { "mipi-img-data-lanes", Package() { 1, 2, 3, 4 } },
        Package () { "mipi-img-link-frequencies", Package() { 600000000 } },

    },
})
