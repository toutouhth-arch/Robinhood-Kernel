# Robinhood Kernel

Custom kernel for **POCO X7 Pro / Redmi Turbo 4 (`rodin`)**.

By **@dv_Achraf** (Telegram).

| | |
|---|---|
| Version | **v1.4** |
| Linux | **6.6.118** (HyperOS 4) · **6.6.89** (HyperOS 3) |
| Root | KernelSU-Next |
| ROMs | HyperOS 4 (Android 17) · HyperOS 3 (Android 16) |

## Features

- Based on the stock HyperOS kernel of each ROM
- ColorOS ports support
- Power profile: less heat, better battery
- Baseband-guard: protects critical partitions from root apps
- KernelSU-Next built in, with SuSFS support
- Flash with Kernel Flasher or recovery
- One zip per ROM: HyperOS 4 and HyperOS 3

## Robinhood Control

Bypass charging module for KernelSU / Magisk:

- Manual on/off
- Auto in games
- Charge limit (default 80%)
- Low battery guard
- System profiles: Battery / Balanced / Gaming
- Swappiness, TCP BBR and ZRAM algorithm settings
- WebUI in KernelSU Manager

## Robinhood Performance

Performance mode module for KernelSU / Magisk:

- Off / Auto in games / On
- Adjustable CPU minimum speed (the maximum is not changed)
- Heat guard
- WebUI in KernelSU Manager

## Download

See **Releases**.

## Flash

1. Bootloader unlocked. **Keep your stock `boot.img`** (same ROM version) on a PC.
2. Flash the zip **for your ROM** with **Kernel Flasher** or a custom recovery.
3. If it does not boot: `fastboot flash boot boot.img`.

Only for rodin.

## License

GPL-2.0, same as the Linux kernel.
