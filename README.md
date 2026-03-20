al\_nand out-of-tree driver
==========================

`al_nand` is the NAND flash controller driver for Amazon Annapurna Labs' Alpine
SoC. Alpine SoCs are used in a few consumer products, including some QNAP NAS
appliances. This driver source code was extracted from a Linux kernel source
drop from QNAP.

This fork maintains compatibility with modern kernels.

Tested hardware
---------------

* **QNAP TS-431P** (Alpine AL-212, 128MB NAND, Micron MT29F1G08ABADAH4)
* Kernel **6.12.77 LTS** (Debian Bookworm rootfs)

Changes from upstream
---------------------

### Kernel compatibility (>= 6.12)

* Renamed `onfi->async_timing_mode` to `onfi->sdr_timing_modes` (field renamed
  in kernel 6.12 ONFI params structure)
* Changed `al_nand_remove` return type from `int` to `void` (platform driver
  API change in kernel 6.12)

### Known issues

* **ECC mismatch**: Linux al\_nand uses 4-bit/2048-byte ECC, U-Boot uses
  4-bit/512-byte ECC. Data written by Linux is unreadable by U-Boot and vice
  versa. Always flash NAND from U-Boot via TFTP, not from Linux.

NAND flash layout (QNAP TS-431P)
---------------------------------

| Offset     | Size  | Partition      |
|------------|-------|----------------|
| 0x000000   | 12 MB | boot1\_kernel  |
| 0xC00000   | 128 KB| DTB            |
| 0xE00000   | 2 MB  | uInitrd        |

Building
--------

```bash
make -C /path/to/linux M=$(pwd)/src modules \
    ARCH=arm \
    CROSS_COMPILE=arm-linux-gnueabihf-
```

Testing
-------

A hardware test suite is included in `test/`:

```bash
bash test/run_tests.sh    # functional checks on target NAS
```
