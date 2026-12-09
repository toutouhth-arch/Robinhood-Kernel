# Robinhood Kernel

Custom GKI kernel for **POCO X7 Pro / Redmi Turbo 4 (`rodin`)**, MediaTek Dimensity 8400-Ultra (MT6899).

By **@dv_Achraf** (Telegram).

| | |
|---|---|
| Version | **v1.2** |
| Base | Android GKI `android15-6.6-2025-06_r30` (**Linux 6.6.89**, same as stock HyperOS 3) |
| Root | KernelSU-Next (optional) |
| Tested on | HyperOS 3 (Android 16), OS 3.0.304.0 |
| Flash | AnyKernel3 zip, boot-only (vendor modules stay stock) |

## Status (v1.2)

Tested on a real POCO X7 Pro: boots, and everything tested works: Xiaomi camera
(photo, video, all lenses), Telegram camera, Bluetooth, Wi-Fi, mobile data,
calls, touch, charging.

## Features

- **Stock-matched base:** built on the same GKI release as the stock kernel
  (6.6.89). Newer LTS releases (6.6.164) made the MediaTek camera driver crash
  in `vmap()` when the Xiaomi camera app opened full-resolution buffers.
- **ColorOS compatibility:** creates `/proc/oplusVersion` (`prjName`, `pcbVersion`, `RFType`, ...) on rodin, so ColorOS ports can identify the device. Uses the official OPlus `projectinfo` driver plus a Robinhood fallback, because Xiaomi devices have no OPlus `oplus_project` device-tree node. The project number comes from the Xiaomi bootloader (`hwid.project=`) or from the `oplus_project` build option.
- **Power profile** (optional, on by default), for less heat and longer battery:
  - Lazy RCU: RCU callbacks are batched while the phone is idle, so CPUs wake up less
  - Power-efficient workqueues: kernel background work runs on CPUs that are already awake instead of waking idle big cores
  - TCP BBR as default congestion control: fewer retransmits, shorter radio-on time
  - Dirty page writeback every 15 s instead of 5 s: fewer storage wakeups
- **KernelSU-Next** built in (optional).
- **Baseband-guard** (v1.3+, optional, on by default): a kernel security
  module that blocks root apps and scripts from writing to critical
  partitions (modem, bootloader, nvram, ...), to prevent hard bricks.
  `boot`, `init_boot`, `vendor_boot`, `dtbo`, `vbmeta`, `recovery` stay
  writable, so kernels can still be flashed with Kernel Flasher. System
  updates, fastboot and recovery are not affected.
- **KMI check in every build:** the kernel is checked against all 596 stock
  rodin modules (vendor_dlkm, vendor_ramdisk, system_dlkm). Result:
  `KMI_CHECK.txt` in each build.
- **Flashable on rodin:** AnyKernel3 with arm64 `magiskboot`/`busybox` (from
  Magisk). The stock AnyKernel3 tools are 32-bit and cannot run on rodin's
  64-bit-only Cortex-A725 cores.
- Kernel name `-Robinhood` in `uname` / About phone.

## Robinhood Control (bypass charging module)

A KernelSU / Magisk module, separate from the kernel (`module/`). It uses the
stock Xiaomi charger pause (`/sys/class/power_supply/battery/smart_chg`): the
phone runs from the cable while the battery does not charge. Charger
protections stay active.

- **Manual:** the module's Action button in KernelSU Manager turns it on/off
- **Auto (games):** on while a selected game is open and the charger is connected
- **Auto (charge limit):** charge up to N% (default 80), then run from the cable
- **Low battery guard:** at 20% or less it always charges normally (until 25%)
- **WebUI** in KernelSU Manager: switches, sliders, game list, live battery status

In heavy games the charger may not cover all the power, so the battery can
still drop a little.

## Download

See **Releases**. Flash `Robinhood-v1.2-rodin-kernelsu-next-*.zip`.

## Flash

1. Bootloader unlocked. **Keep your stock `boot.img`** (same ROM version) on a PC.
2. Flash the zip with **Kernel Flasher** (root needed) or a custom recovery.
3. If it does not boot: `fastboot flash boot boot.img` (stock) brings it back.

Only for rodin. The zip checks the device name before flashing.

## Build (GitHub Actions)

1. Open **Actions** → **Build Robinhood Kernel (rodin)** → **Run workflow**.
2. Options:
   - `kernel_name`: suffix shown in About phone (default `-Robinhood-v1.2`)
   - `root`: `kernelsu-next` or `none`
   - `oplus_compat`: ColorOS compatibility on/off
   - `oplus_project`: `0` = read from the Xiaomi bootloader, or the donor device's OPlus project number
   - `power_profile`: power tweaks on/off
   - `baseband_guard`: partition write protection on/off
   - `gki_ref`: GKI release (default 6.6.89; keep it matching the stock kernel)
   - `release_tag`: publish a GitHub Release (needs `release-notes/<tag>.md`)
   - `image_run_id`: repack only (see below)
3. Download the artifact: AnyKernel3 zip + `Image` + `KMI_CHECK.txt` + `SHA256SUMS.txt`.

### Repack only (fast)

If only the flashing zip changed and the kernel did not, set `image_run_id`
to the run ID of an earlier build (the number at the end of its Actions URL).
It reuses that build's `Image` and only rebuilds the AnyKernel3 zip, in about
2 minutes.

## Repository layout

```
drivers/robinhood/          Robinhood drivers (copied into common/drivers/)
include/soc/oplus/boot/     OPlus headers (copied into common/include/)
scripts/apply.sh            Applies Robinhood changes to a GKI workspace
scripts/kmi_check.py        Checks the kernel against stock rodin modules
scripts/kmi_ignore.txt      Vendor-provided symbols the check ignores
anykernel/anykernel.sh      AnyKernel3 config (device check: rodin)
module/                     Robinhood Control module (bypass charging)
release-notes/              Text of each GitHub Release
.github/workflows/build.yml GitHub Actions build
```

## Credits

- **Google / AOSP**: Android Common Kernel (GKI)
- **OPlus (OPPO / OnePlus)**: `oplus_project.c`, `oplus_project.h`, `oplus_project_data_ocdt.h`, from [OnePlusOSS/android_kernel_modules_and_devicetree_oneplus_mt6991](https://github.com/OnePlusOSS/android_kernel_modules_and_devicetree_oneplus_mt6991) (GPL-2.0). Robinhood changes are marked `Robinhood:` in the source.
- **KernelSU-Next** team
- **osm0sis**: AnyKernel3
- **topjohnwu**: Magisk (arm64 `magiskboot` and `busybox` used in the flashing zip)
- **crDroid**: prebuilt stock rodin modules used by the KMI check
- **vc-teahouse**: Baseband-guard (GPL-2.0)

## License

GPL-2.0, same as the Linux kernel.
