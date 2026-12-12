# TWRP for Samsung Galaxy A07 4G (SM-A075F)

Build of [TeamWin Recovery Project](https://twrp.me) for the Samsung Galaxy A07
(`a07`, SM-A075F, MediaTek Helio G99 / MT6789), based on the TWRP 11 (Android 11)
minimal manifest and the community device tree by **physwizz**.

## Status

- Device tree: [physwizz/A075-TWRP-11-a07-dt](https://github.com/physwizz/A075-TWRP-11-a07-dt) at commit `7ba494a`
  (Apache-2.0, kernel GPL-2.0 source: [physwizz kernel repos](https://github.com/physwizz?tab=repositories))
- Prebuilt kernel: `5.10.233-android12-9`, built by physwizz for TWRP
- Build base: `minimal-manifest-twrp/platform_manifest_twrp_aosp`, branch `twrp-11`
- Output: `recovery.img` packed as `A075-twrp.tar` for Odin (AP slot)

The device tree is the same one used for the public A075 TWRP test build released
in September 2025; the kernel hash matches that release.

## Build

Push to `main` or run the **Build TWRP for Galaxy A07** workflow manually
(Actions → Build TWRP for Galaxy A07 → Run workflow).

Artifacts:

- `A075-twrp.tar` — Odin package (contains `recovery.img`)
- `A075-twrp-recovery.img` — raw recovery image
- `recovery.img.md5` / `.sha256` — checksums

## Flash overview

1. Enable **OEM unlocking** in Developer options, then unlock the bootloader in
   download mode. This wipes the phone and trips Knox.
2. Flash `A075-twrp.tar` in Odin's **AP** slot with **Auto Reboot** disabled.
3. Boot straight to recovery (do not let Android boot first).
4. Format Data (the stock data partition is encrypted), then reboot.

## Warning

Unlocking the bootloader permanently trips Knox: Samsung Wallet/Pay, Secure
Folder and some banking apps stop working. Flashing the wrong image can brick
the device. Keep a copy of the correct stock firmware for your exact binary
version before flashing anything.

Do not update the phone to a newer firmware while planning this: the Galaxy A07
bootloader can only be unlocked on older binary versions, and One UI 8/Android 16+
removes OEM unlocking entirely.

## Credits

- physwizz — device tree, kernel, original A075 TWRP work
- TeamWin — TWRP
- SebaUbuntu — TWRP device tree generator
