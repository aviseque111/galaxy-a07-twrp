# TWRP for Samsung Galaxy A07 4G (SM-A075F)

Build of [TeamWin Recovery Project](https://twrp.me) for the Samsung Galaxy A07
(`a07`, SM-A075F, MediaTek Helio G99 / MT6789), based on the TWRP 11 (Android 11)
minimal manifest and the community device tree by **physwizz**.

## Status

- Device tree: [physwizz/A075-TWRP-11-a07-dt](https://github.com/physwizz/A075-TWRP-11-a07-dt) at commit `7ba494a`
  (Apache-2.0, kernel GPL-2.0 source: [physwizz kernel repos](https://github.com/physwizz?tab=repositories))
- Kernel: stock A075FXXU1AYG6 boot kernel (`5.10.233-android12-9-31702120`),
  SHA-256 `61db59980f5a287195710052ea6b0aeadef16bb91914663f3d536a0406f0b9e3`
- Build base: `minimal-manifest-twrp/platform_manifest_twrp_aosp`, branch `twrp-11`
- Output: `recovery.img` packed as `A075-twrp.tar` for Odin (AP slot)

The kernel and DTB are the stock A075FXXU1AYG6 binaries from the device tree
prebuilts; the kernel hash is byte-identical to the live stock boot image. The
recovery ramdisk carries the stock vendor_boot module set plus `chipone.ko` and
`touch_common.ko` extracted from the live `/vendor_dlkm`, so display and touch
work in recovery.

## Build

Push to `main` or run the **Build TWRP for Galaxy A07** workflow manually
(Actions → Build TWRP for Galaxy A07 → Run workflow).

Artifacts:

- `A075-twrp.tar` — Odin package (contains `recovery.img`)
- `A075-twrp-recovery.img` — raw recovery image
- `recovery.img.md5` / `.sha256` — checksums

## Flash overview

Two routes use the same artifacts:

- **Route A — no-unlock experiment:** leave the bootloader locked and flash the
  flags-3 tar. If it fails, restore the stock vbmeta and recovery. The flags-2
  and recovery-only tars are not locked-bootloader boot paths.
- **Route B — supported route:** unlock the bootloader officially (wipes data,
  trips Knox), then flash the flags-3 tar; flags-2 and recovery-only are
  fallbacks only after unlock.

Flags 3 lives in the top-level vbmeta, so if the bootloader accepts it, the
verification/hashtree policy changes for the whole slot, including normal
Android boot. Restore the stock vbmeta before returning to normal use, and never
relock while flags 3 is installed.

1. **Route B:** enable **OEM unlocking** in Developer options, then unlock the
   bootloader in download mode. This wipes the phone and trips Knox.
   **Route A:** skip this step; keep the bootloader locked.
2. Flash **`A075-twrp-vbmeta-magisk.tar`** in Odin's **AP** slot with **Auto
   Reboot** disabled. It uses the stock Samsung vbmeta with AVB flags 3, the
   same recipe reported in the Magisk v26.3 A075 thread (community report, not
   independently verified here).
   - **Route B fallback:** `A075-twrp-vbmeta.tar` (flags 2), then the
     recovery-only `A075-twrp.tar`.
   - **Route A fallback:** restore `A075-stock-vbmeta.tar` then
     `A075-stock-recovery.tar`; do not flash flags 2 or recovery-only while
     locked.
3. Boot straight to recovery (do not let Android boot first).
4. Format Data (the stock data partition is encrypted), then run
   `multidisabler` twice from the TWRP terminal and reboot. Format Data has a
   known A07 bootloop risk; keep the stock vbmeta and recovery tars on the PC
   and confirm Download mode works before doing it.

See [FLASHING.md](FLASHING.md) for the full step-by-step guide, fallbacks and
troubleshooting.

## Verification

[VERIFICATION.md](VERIFICATION.md) documents the on-device chroot test of this
exact ramdisk on the stock kernel: TWRP reached its main menu over DRM, an
injected touch on `chipone-tddi` opened the Settings page, and the physical
panel was lit. The last text artifact (half-word, outline-only glyphs) was
traced to the ARGB8888 alpha byte: TWRP clears the background with alpha 0,
and the MTK plane composited it as transparency, while TWRP's screenshot path
dropped alpha and always looked clean. The final build scans out **XRGB8888**
(same memory layout, alpha ignored) and was confirmed clean on the panel using
the CI-built `libminuitwrp.so`. Bootloader/AVB acceptance, the real cold-boot
init handoff, decryption and MTP still require an Odin flash, so those remain
the only untested parts.

## Review dossier

[docs/A075-TWRP-FULL-DOSSIER.txt](docs/A075-TWRP-FULL-DOSSIER.txt) is a
self-contained plain-text dossier for independent review. It contains the boot
header and section layout, the full ramdisk name and SHA-256 manifests, every
kernel module with hash and load order, the fstab/init configuration, the AVB
and vbmeta structures, the source patches, the test record, the Route A /
Route B flashing analysis, and the response to the external audit. The three
small vbmeta images are embedded in full base64. SHA-256:
`67d523d7019a446694ad8f87f875be09a8bbd7721b0bb1e34cd3d1a50be5f686`.

## Warning

Route B (unlocking the bootloader) permanently trips Knox: Samsung Wallet/Pay,
Secure Folder and some banking apps stop working. Route A keeps the bootloader
locked, but installing a modified vbmeta may still be detected by Knox/Play
Integrity; the exact effect is not proven until the flash. Flashing the wrong
image can brick the device. Keep a copy of the correct stock firmware for your
exact binary version before flashing anything.

Do not update the phone to a newer firmware while planning this: the Galaxy A07
bootloader can only be unlocked on older binary versions, and One UI 8/Android 16+
removes OEM unlocking entirely.

## Credits

- physwizz — device tree, kernel, original A075 TWRP work
- TeamWin — TWRP
- SebaUbuntu — TWRP device tree generator
