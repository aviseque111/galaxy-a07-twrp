# Galaxy A07 (SM-A075F) TWRP — Flashing Guide

TWRP 11 built from source for **SM-A075F / A075FXXU1AYG6 / binary 1**, with the
complete stock vendor_boot module set (214 modules, including the stock
`chipone` + `touch_common` touch modules) packed into the recovery ramdisk.
`init` loads `modules.load.recovery` in dependency order at first stage;
`/load_modules.sh` runs later as a safety net and skips anything already loaded.

> **Do not update the phone to One UI 8/9 or any firmware with a binary number
> greater than 1.** This recovery is tied to the binary-1 bootloader. A newer
> binary can permanently block downgrade and make this TWRP unusable.

---

## Files

| File | Contents | When to use |
|---|---|---|
| `A075-twrp-vbmeta.tar` | `recovery.img` + verification-disabled `vbmeta.img` | **Recommended first flash** — Samsung needs verification disabled to boot a test-key-signed recovery |
| `A075-twrp.tar` | `recovery.img` only | Use if Odin rejects the vbmeta entry, or if verification is already disabled |
| `A075-twrp-recovery.img` | raw TWRP recovery image | TWRP "Install Image" or `dd` fallback |
| `A075-stock-recovery.tar` | stock `recovery.img` | Emergency fallback |
| `A075-stock-recovery.img` | raw stock recovery image | Image-level restore or comparison |
| `A075-stock-vbmeta.tar` | stock `vbmeta.img` | Restore stock verification before relocking / troubleshooting |
| `A075-stock-vbmeta.img` | raw stock vbmeta image | Image-level restore or comparison |
| `vbmeta_disabled.img` | raw verification-disabled vbmeta (AVB flags 2) | Only if you need to flash vbmeta separately |
| `SHA256SUMS.txt` | SHA-256 of every payload and doc | Verify the package before flashing |
| `FLASHING.md`, `VERIFICATION.md` | this guide and the validation record | Read before flashing |

All tars are Odin **AP**-slot packages. Keep the stock tars on the PC as well.

The current build scans out as **XRGB8888** instead of ARGB8888. This is the
display fix validated on the live panel: the old ARGB buffer had alpha 0 in
glyph interiors, which the MTK plane composited as transparency (outline-only,
half-word text). XRGB ignores the alpha byte, so the image is identical to the
clean TWRP screenshots. Only the recovery image changed; the stock kernels,
dtb and vbmeta layout are the same.

Build 10 also restores seven stock modules that earlier ramdisks lacked,
ships the full 214-module load list in dependency order, and fixes two fstab
defects: a malformed `/# sdcard` entry and the `/product_image` flags. The
kernel, DTB and recovery DTBO are still byte-identical to the stock recovery
image.

### Checksums (SHA-256)

`SHA256SUMS.txt` is the authoritative list for every payload and document in
this folder. Verify it before flashing:

```
sha256sum -c SHA256SUMS.txt        # Linux
certutil -hashfile <file> SHA256   # Windows, per file
```

The CI-built payloads are:

```
f52db9da55f8afc1aa4a8110c1651bc23d975e1db4a04f7728da976850667f41  A075-twrp-recovery.img
2a160adc17c2288222bd1fe09ce2188a074a7866bd611460b623116979b7ac4a  A075-twrp.tar
```

`A075-twrp-vbmeta.tar` is rebuilt locally from the same recovery image plus
`vbmeta_disabled.img`; its hash, and the stock fallback hashes, are recorded in
`SHA256SUMS.txt`.

---

## Before you start

- Windows PC with **Odin3 v3.14.1 or newer**, run as administrator.
- Samsung USB driver installed (or Odin already recognises the phone).
- Original USB-C cable; battery above 50%.
- **Back up everything.** Unlocking the bootloader wipes all user data,
  including files in `Download/`. Copy the tars to the PC *first*.
- Enable **Developer options > OEM unlocking**. The toggle must be visible and
  turned on before you power off.

Warnings:

- Unlocking permanently trips **Knox** (Samsung Pay, Secure Folder, some
  banking/enterprise apps stop working). This cannot be undone.
- Unlocking also wipes data and removes the current KernelSU root. TWRP does
  not need root; re-root after TWRP only if you still want it.
- Do not relock the bootloader while TWRP or the patched vbmeta is installed.
- Do not flash the TWRP image to the `boot` partition. It goes to `recovery`.

---

## 1. Unlock the bootloader (skip if already unlocked)

1. Power the phone off.
2. Hold **Volume Up + Volume Down** and connect the USB cable to the PC.
   The bootloader warning screen appears.
3. **Long-press Volume Up** to enter Device Unlock mode, then confirm
   (the exact prompt varies; follow the on-screen instruction).
4. The phone wipes data and reboots. Set it up again, reconnect Wi-Fi, and
   confirm in Developer options that OEM unlocking is on/greyed-out.

To check: in Download mode the phone should say `OEM LOCK: OFF` (or the
bootloader warning is shown at every boot).

## 2. Enter Download mode

1. Power off completely.
2. Hold **Volume Up + Volume Down**, then plug in USB.
3. At the warning screen, **short-press Volume Up** once to continue to
   Download mode. (Do not long-press here.)

## 3. Flash TWRP with Odin

1. Open Odin as administrator.
2. In **Options**, untick **Auto Reboot** (so the phone stays in Download mode
   after flashing). Leave **F. Reset Time** ticked.
3. Click **AP**, select **`A075-twrp-vbmeta.tar`** (recommended). This flashes
   TWRP together with a verification-disabled vbmeta. Samsung needs that to
   boot a recovery signed with the AVB test key.
4. Wait until Odin says `Added!!`, then click **Start**.
5. Wait for `PASS!`. If Odin rejects the `vbmeta` entry, flash
   `A075-twrp.tar` instead. If it fails for another reason, see Troubleshooting.

## 4. Boot straight into TWRP

1. Disconnect USB.
2. Force the phone off if it is still on: hold **Power + Volume Down** for
   about 7–10 seconds.
3. Immediately hold **Power + Volume Up** until the TWRP splash appears.
   Release Power when the splash appears, keep holding Volume Up if needed.
4. First boot can take 30–60 seconds. Do not let Android boot first — on some
   units that restores the stock recovery.

If TWRP does not appear and the phone boots Android instead, repeat step 3.
If you flashed the recovery-only tar and it still will not boot, flash
`A075-twrp-vbmeta.tar` and repeat. If the vbmeta tar also will not boot, stop
and report the exact screen/Odin message instead of trying other images.

## 5. First TWRP setup

1. If TWRP asks about keeping the system read-only, allow modifications.
2. From the main menu choose **Reboot > Recovery** once. This makes TWRP the
   active recovery and is important on Samsung MTK devices.
3. **Wipe > Format Data**, type `yes`, confirm. This removes the stock
   encryption so `/data` is usable.
4. **Advanced > Terminal**, type:

   ```
   multidisabler
   multidisabler
   ```

   Run it twice as instructed by the device-tree author.
5. **Reboot > Recovery** again.
6. Test the display and touch. Open **Mount**, tap around, and check that
   `/data` shows a real size (not 0 MB).

> Formatting data may leave some A07 units in a bootloop (a known note from
> the device-tree author). If that happens, boot TWRP again and restore the
> stock recovery tar, or install a GSI before formatting.

## 6. Restore stock recovery (fallback)

Flash `A075-stock-recovery.tar` in Odin's AP slot exactly like TWRP, then
reboot. If you flashed the vbmeta tar and want stock verification back, flash
`A075-stock-vbmeta.tar` the same way **before** relocking the bootloader.

---

## Troubleshooting

**Odin: `SECURE CHECK FAIL: recovery` / `only official released binaries`**
The bootloader is still locked, or OEM unlocking was not applied. Unlock it
first (step 1). Unlocking wipes data.

**Odin fails on `vbmeta`**
Use the recovery-only tar. If that also fails, stop and report the exact Odin
message before trying anything else.

**TWRP boots but the screen is black / no display**
The `lcd_nl9916x_txd_csot_mipi_hd_video` panel driver is included and the
cmdline selects it. Connect USB and run `adb shell dmesg` from the PC; send the
display/panel lines. A panel firmware blob may need to be added.

**TWRP boots but touch does not work**
The full stock module set, including `chipone.ko` and `touch_common.ko`, is in
`/lib/modules`. First-stage `init` loads `/lib/modules/modules.load.recovery`
(dependency order); `/load_modules.sh` runs later and skips modules that are
already loaded. From `adb shell`:

```
dmesg | grep -i -E 'chipone|touch'
lsmod | grep -E 'chipone|touch'
cat /tmp/load_modules.log
```

Send the output so the module order/dependencies can be fixed.

**`/data` shows 0 MB**
Run **Wipe > Format Data** (not just Wipe > Data), then reboot recovery.

**Phone bootloops after Format Data**
Boot TWRP and flash the stock recovery tar, or install a GSI before formatting
data. This is a known A07 quirk, not necessarily a TWRP bug.

**Need to get back to Android after testing**
Reboot > System. If Android was encrypted and data was formatted, it will
factory-reset on first boot.

---

## Rebuilding

The build runs from `.github/workflows/build.yml` on every push to `main`.
The device tree lives in `device/samsung/a07/`; the touch modules and the
stock vendor_boot module set are under
`device/samsung/a07/recovery/root/lib/modules/`.

The only device-specific runtime pieces added on top of the physwizz baseline
are:

- `recovery/root/lib/modules/*.ko` — the complete stock vendor_boot module set
  (214 modules) plus `touch_common.ko` and `chipone.ko` (vermagic
  `5.10.233-android12-9-31702120`).
- `recovery/root/lib/modules/modules.load.recovery`, `modules.dep`,
  `modules.alias` and `modules.softdep` — the stock module metadata with the
  recovery load list sorted so dependencies come first.
- `recovery/root/load_modules.sh` + the `on fs` hook in
  `init.recovery.mt6789.rc` — a safety net that loads any module first-stage
  `init` did not load and logs failures to `/tmp/load_modules.log`.
