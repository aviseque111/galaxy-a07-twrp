# Galaxy A07 (SM-A075F) TWRP — Flashing Guide

> **Two routes — choose one before flashing.**
>
> **Route A — no-unlock experiment (reversible):** leave the bootloader locked
> and flash `A075-twrp-vbmeta-magisk.tar` (flags 3). It relies on the MediaTek
> LK reading the verification-disabled bit before verifying the vbmeta
> signature. It is not guaranteed. If TWRP does not boot, restore
> `A075-stock-vbmeta.tar` then `A075-stock-recovery.tar`; do **not** try the
> flags-2 or recovery-only tar on a locked bootloader — neither is a
> locked-bootloader boot path.
>
> **Route B — supported route (irreversible unlock):** unlock the bootloader
> officially first (wipes data, trips Knox), then flash the same flags-3 tar.
> The rest of this guide describes Route B. For Route A, skip step 1 and stop
> at the first failure instead of falling back to flags 2.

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
| `A075-twrp-vbmeta-magisk.tar` | `recovery.img` + stock Samsung `vbmeta.img` with AVB flags 3 | **Recommended first flash** — exact Magisk v26.3 A075 recipe; verification and hashtree disabled, Samsung key retained |
| `A075-twrp-vbmeta.tar` | `recovery.img` + test-key `vbmeta.img` with AVB flags 2 | **Route B fallback (unlocked only)** — valid test-key signature, stock descriptors and chain keys, hashtree preserved |
| `A075-twrp.tar` | `recovery.img` only | **Route B last resort (unlocked only)** if both vbmeta tars are rejected |
| `A075-twrp-recovery.img` | raw TWRP recovery image | TWRP "Install Image" or `dd` fallback |
| `A075-stock-recovery.tar` | stock `recovery.img` | Emergency fallback |
| `A075-stock-recovery.img` | raw stock recovery image | Image-level restore or comparison |
| `A075-stock-vbmeta.tar` | stock `vbmeta.img` | Restore stock verification before relocking / troubleshooting |
| `A075-stock-vbmeta.img` | raw stock vbmeta image | Image-level restore or comparison |
| `vbmeta_magisk.img` | raw stock vbmeta with flags 3 | Only if you need to flash vbmeta separately |
| `vbmeta_disabled.img` | raw test-key vbmeta with flags 2 | Route B fallback vbmeta (unlocked only) |
| `SHA256SUMS.txt` | SHA-256 of every payload and doc | Verify the package before flashing |
| `FLASHING.md`, `VERIFICATION.md` | this guide and the validation record | Read before flashing |

All tars are Odin **AP**-slot packages. Keep the stock tars on the PC as well.

**Why two vbmeta variants?** The flags-3 tar is the exact recipe Magisk v26.3
uses on the A075: the stock Samsung vbmeta, with only the 32-bit flags field
changed from 0 to 3. Its signature is therefore invalid, but the bootloader
reads the verification-disabled bit before verifying and accepts it — this is
confirmed working on the A075. The flags-2 tar is validly signed with the AVB
test key and keeps the stock descriptors, but the A075 bootloader has not seen
that key. It is a fallback only on an **unlocked** bootloader, where
verification errors are allowed; it is not a locked-bootloader boot path. On
Route A (locked), the fallback is the stock vbmeta and stock recovery, not
flags 2.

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

The two Odin vbmeta tars are rebuilt locally from the same recovery image:

```
8e12f6f551753b949f9b64f4243718abfbffcbf3964c5f0da062782d714fb9ab  A075-twrp-vbmeta-magisk.tar   flags 3, recommended
a34eb905a558a3a80eca4e88713cb08443f364e4d7d5df5dfbe2bf8b55dd0d07  A075-twrp-vbmeta.tar          flags 2, Route B fallback (unlocked only)
20d489a9f8b9900ba2aa8312a2ddd0e868c73e6646327f4462094d1c7031ac1b  vbmeta_magisk.img
44a84c802949c5132f8a02ed003a471c60442d21bcaef92f67b9ab62af66ffb2  vbmeta_disabled.img
```

The complete final-folder list is in `SHA256SUMS.txt`.

---

## Before you start

- Windows PC with **Odin3 v3.14.1 or newer**, run as administrator.
- Samsung USB driver installed (or Odin already recognises the phone).
- Original USB-C cable; battery above 50%.
- **Back up everything.** Route B unlocks and wipes all user data, including
  files in `Download/`. Route A does not unlock, but still copy the tars to the
  PC first so a recovery is available if anything goes wrong.
- **Route B:** enable **Developer options > OEM unlocking**. The toggle must be
  visible and turned on before you power off.
- **Route A:** do not enable or unlock OEM unlocking; keep the bootloader
  locked.

Warnings:

- **Route B:** unlocking permanently trips **Knox** (Samsung Pay, Secure Folder,
  some banking/enterprise apps stop working). This cannot be undone. Route A
  may also be detected by Knox/Play Integrity once a modified vbmeta is
  installed; the exact effect is not proven until the flash.
- **Route B:** unlocking also wipes data and removes the current KernelSU root.
  TWRP does not need root; re-root after TWRP only if you still want it.
- Do not relock the bootloader while TWRP or the patched vbmeta is installed.
- Do not flash the TWRP image to the `boot` partition. It goes to `recovery`.
- While the flags-3 vbmeta is installed, verification and dm-verity are disabled
  by policy. The exact verified-boot color and Knox/Play Integrity effects are
  not proven until the flash. Restore `A075-stock-vbmeta.tar` before relocking
  or returning the phone to normal use.

---

## 1. Unlock the bootloader (Route B; skip entirely for Route A)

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
3. Click **AP**, select **`A075-twrp-vbmeta-magisk.tar`** (recommended). This
   flashes TWRP together with the stock Samsung vbmeta patched to AVB flags 3
   (verification and hashtree disabled). It is the exact vbmeta recipe Magisk
   v26.3 uses on the A075. The vbmeta signature is intentionally invalid after
   the one-byte flag change; that is expected.
4. Wait until Odin says `Added!!`, then click **Start**.
5. Wait for `PASS!`. If Odin rejects the `vbmeta` entry, or the phone refuses
   to boot TWRP:
   - **Route B (unlocked):** try `A075-twrp-vbmeta.tar` (flags 2, test-key
     signed), then `A075-twrp.tar` alone. If all three fail, stop and report
     the exact screen/Odin message.
   - **Route A (locked):** stop. Restore `A075-stock-vbmeta.tar` then
     `A075-stock-recovery.tar`. Do not flash flags 2 or the recovery-only tar
     on a locked bootloader; the test key is untrusted and the stock recovery
     descriptor still points at the stock image.

## 4. Boot straight into TWRP

1. Disconnect USB.
2. Force the phone off if it is still on: hold **Power + Volume Down** for
   about 7–10 seconds.
3. Immediately hold **Power + Volume Up** until the TWRP splash appears.
   Release Power when the splash appears, keep holding Volume Up if needed.
4. First boot can take 30–60 seconds. Do not let Android boot first — on some
   units that restores the stock recovery.

If TWRP does not appear and the phone boots Android instead, repeat step 3.
If the flags-3 tar does not boot:
- **Route B (unlocked):** flash `A075-twrp-vbmeta.tar` and repeat.
- **Route A (locked):** restore the stock vbmeta and stock recovery; do not
  flash flags 2 or the recovery-only tar on a locked bootloader.

If neither vbmeta tar boots on an unlocked bootloader, stop and report the exact
screen/Odin message instead of trying other images.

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
reboot. If you flashed either vbmeta tar and want stock verification back,
flash `A075-stock-vbmeta.tar` the same way **before** relocking the bootloader.
Restoring the stock vbmeta returns the stock verification policy. The exact
verified-boot color/state while flags 3 is installed is not proven until the
flash; do not assume it stays green, and do not relock while flags 3 is
installed.

---

## Troubleshooting

**Odin: `SECURE CHECK FAIL: recovery` / `only official released binaries`**
The bootloader is still locked, or OEM unlocking was not applied. For Route B,
unlock it first (step 1); unlocking wipes data. For Route A, stop here: the
locked bootloader rejected the package. Restore the stock vbmeta and stock
recovery; do not unlock unless you accept the Route B consequences.

**Odin fails on `vbmeta`**
Try the other vbmeta tar first. If both fail, use the recovery-only tar. If
that also fails, stop and report the exact Odin message before trying anything
else.

**TWRP does not boot after the flags-3 tar**
The flags-3 image is the community-proven A075 recipe, but this unit may
enforce an extra Samsung check.
- **Route B (unlocked):** flash `A075-twrp-vbmeta.tar` (flags 2) and repeat.
- **Route A (locked):** restore `A075-stock-vbmeta.tar` then
  `A075-stock-recovery.tar`; do not try flags 2 or the recovery-only tar on a
  locked bootloader.

Report the exact screen before trying anything else.

**TWRP boots but the screen is black / no display**
Build 10 renders XRGB8888 and the display fix was validated on the live panel.
If this build still shows a black screen, connect USB and run
`adb shell dmesg` from the PC; send the display/panel lines. A panel firmware
blob may need to be added.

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
