# Galaxy A07 (SM-A075F) TWRP — Flashing Guide

> **Read this first. Route B is the only supported route. Route A is an
> optional, unproven experiment.**
>
> | | Route A — no unlock | Route B — official unlock |
> |---|---|---|
> | Bootloader | stays locked | unlocked (irreversible) |
> | Data | not wiped by an unlock | wiped by the unlock |
> | Knox | may be detected; unproven | permanently tripped |
> | Support | experiment, not supported | only Samsung-supported route |
> | If it fails | restore stock vbmeta + recovery | flags-2, recovery-only, then stock |
>
> If you are not deliberately testing the LK flags-3 bypass, use **Route B**.
> Route A exists only to test whether the locked bootloader accepts the
> flags-3 stock-patched vbmeta. It is not a signature match and it is not
> guaranteed.

TWRP 11 built from source for **SM-A075F / A075FXXU1AYG6 / binary 1**, with the
complete stock vendor_boot module set (214 modules, including the stock
`chipone` + `touch_common` touch modules) packed into the recovery ramdisk.
`init` loads `modules.load.recovery` in dependency order at first stage;
`/load_modules.sh` runs later as a safety net and skips anything already loaded.

> **Whole-device scope:** the flags-3 change is in the **top-level vbmeta**, not
> in the recovery image. If the bootloader accepts it, the verification/
> hashtree policy applies to the whole slot, including normal Android boot. The
> exact verified-boot color, Knox and Play Integrity effects are not proven
> until the flash. Restore the stock vbmeta before returning to normal use, and
> never relock the bootloader while flags 3 is installed.

> **Do not update the phone to One UI 8/9 or any firmware with a binary number
> greater than 1.** This recovery is tied to the binary-1 bootloader. A newer
> binary can permanently block downgrade and make this TWRP unusable.

---

## Files

| File | Contents | When to use |
|---|---|---|
| `A075-twrp-vbmeta-magisk.tar` | `recovery.img` + stock Samsung `vbmeta.img` with AVB flags 3 | Route A experiment; Route B first flash. Not a default configuration. |
| `A075-twrp-vbmeta.tar` | `recovery.img` + test-key `vbmeta.img` with AVB flags 2 | **Route B fallback (unlocked only)** — valid test-key signature, stock descriptors and chain keys, hashtree preserved |
| `A075-twrp.tar` | `recovery.img` only | **Route B last resort (unlocked only)** if both vbmeta tars are rejected |
| `A075-twrp-recovery.img` | raw TWRP recovery image | TWRP "Install Image" or `dd` fallback |
| `A075-stock-recovery.tar` | stock `recovery.img` | Restore stock recovery |
| `A075-stock-recovery.img` | raw stock recovery image | Image-level restore or comparison |
| `A075-stock-vbmeta.tar` | stock `vbmeta.img` | Restore stock verification before relocking / troubleshooting |
| `A075-stock-vbmeta.img` | raw stock vbmeta image | Image-level restore or comparison |
| `vbmeta_magisk.img` | raw stock vbmeta with flags 3 | Only if you need to flash vbmeta separately |
| `vbmeta_disabled.img` | raw test-key vbmeta with flags 2 | Route B fallback vbmeta (unlocked only) |
| `SHA256SUMS.txt` | SHA-256 of every payload and doc | Verify the package before flashing |
| `FLASHING.md`, `VERIFICATION.md` | this guide and the validation record | Read before flashing |

All tars are Odin **AP**-slot packages. Keep the stock tars on the PC as well.

**Why two vbmeta variants?** The flags-3 tar is the stock Samsung vbmeta with
only the 32-bit flags field changed from 0 to 3. Its signature is therefore
invalid, but the bootloader may read the verification-disabled bit before
verifying and accept it. That is the experiment; it is external community
practice, not a proven result for this full TWRP image. The flags-2 tar is
validly signed with the AVB test key and keeps the stock descriptors, but the
A075 bootloader has not seen that key. It is a fallback only on an **unlocked**
bootloader, where verification errors are allowed; it is not a
locked-bootloader boot path. On Route A (locked), the fallback is the stock
vbmeta and stock recovery, not flags 2.

## What is proven and what is not

Proven without flashing:

- The TWRP ramdisk and `libminuitwrp.so` run on the exact stock kernel.
- The display fix (XRGB8888) was clean on the physical panel.
- Touch, the Advanced page, the Product Image entry and the vibration fix were
  exercised in the live chroot.
- The 214 stock modules have matching vermagic and a dependency-ordered load
  list; 0 load-order violations.
- The image, tar, vbmeta and stock restore files match their recorded hashes.

Not proven without flashing:

- Whether Samsung's private LK accepts the flags-3 vbmeta for this payload.
- Cold-boot first-stage init, module handoff and panel enable.
- Format Data producing a mountable `/data` (FBE decryption is unsupported).
- MTP, fastbootd and Download-mode entry from TWRP.

The chroot harness itself caused M4U faults and hardware-watchdog resets in
some earlier runs; the final build-10 run was clean, but userspace results are
indicative, not a cold-boot guarantee.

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
8e12f6f551753b949f9b64f4243718abfbffcbf3964c5f0da062782d714fb9ab  A075-twrp-vbmeta-magisk.tar   flags 3, Route A experiment / Route B first flash
a34eb905a558a3a80eca4e88713cb08443f364e4d7d5df5dfbe2bf8b55dd0d07  A075-twrp-vbmeta.tar          flags 2, Route B fallback (unlocked only)
20d489a9f8b9900ba2aa8312a2ddd0e868c73e6646327f4462094d1c7031ac1b  vbmeta_magisk.img
44a84c802949c5132f8a02ed003a471c60442d21bcaef92f67b9ab62af66ffb2  vbmeta_disabled.img
```

The complete final-folder list is in `SHA256SUMS.txt`.

---

## Before you start

Common:

- Windows PC with **Odin3 v3.14.1 or newer**, run as administrator.
- Samsung USB driver installed (or Odin already recognises the phone).
- Original USB-C cable; battery above 50%.
- **Back up everything.** Route B unlocks and wipes all user data, including
  files in `Download/`. Route A does not unlock, but still copy the tars to the
  PC first so a recovery is available if anything goes wrong.
- Keep the whole `A075-TWRP-FINAL` folder on the PC. The phone's copy can be
  wiped by an unlock or a data format.

Route B only:

- Enable **Developer options > OEM unlocking**. The toggle must be visible and
  turned on before you power off.
- Unlocking permanently trips **Knox** (Samsung Pay, Secure Folder, some
  banking/enterprise apps stop working). This cannot be undone.

Route A only:

- Do not enable or unlock OEM unlocking; keep the bootloader locked.
- Installing a modified vbmeta may still be detected by Knox/Play Integrity;
  the exact effect is not proven until the flash.

Warnings for both routes:

- Do not relock the bootloader while TWRP or the patched vbmeta is installed.
- Do not flash the TWRP image to the `boot` partition. It goes to `recovery`.
- While the flags-3 vbmeta is installed, verification and dm-verity are disabled
  by policy for the whole slot. The exact verified-boot color and Knox/Play
  Integrity effects are not proven until the flash. Restore
  `A075-stock-vbmeta.tar` before relocking or returning the phone to normal use.
- Do not update to One UI 8/9 or any firmware with a binary number greater than
  1. That can permanently block downgrade.

---

## Route A — no-unlock experiment

Use this only if you deliberately accept an unproven bootloader-policy test and
want to keep the bootloader locked. It is reversible only if Download mode and
the stock restore tars remain usable.

1. Confirm the bootloader is locked. In Download mode the phone should show
   `OEM LOCK: ON` (or the bootloader warning screen at every boot). Do not
   enable OEM unlocking.
2. Power off completely.
3. Hold **Volume Up + Volume Down**, then plug in USB.
4. At the warning screen, **short-press Volume Up** once to continue to
   Download mode. (Do not long-press here.)
5. Open Odin as administrator.
6. In **Options**, untick **Auto Reboot**. Leave **F. Reset Time** at its
   default.
7. Click **AP**, select **`A075-twrp-vbmeta-magisk.tar`**. This flashes TWRP
   together with the stock Samsung vbmeta patched to AVB flags 3.
8. Wait until Odin says `Added!!`, then click **Start**.
9. Wait for `PASS!`.
10. Follow **Boot straight into TWRP** below.

If Odin rejects the tar or TWRP does not boot:

1. Stop. Do not try the flags-2 tar or the recovery-only tar on a locked
   bootloader. The test key is untrusted and the stock recovery descriptor still
   points at the stock image.
2. Return to Download mode and flash `A075-stock-vbmeta.tar`, then
   `A075-stock-recovery.tar` (Auto Reboot off, same options).
3. Reboot and confirm Android boots normally. If Download mode is unavailable,
   stop and report the exact screen; do not blind-flash anything else.

---

## Route B — official unlock (supported)

This is the only Samsung-supported route. Unlocking wipes data and trips Knox.

1. Power the phone off.
2. Hold **Volume Up + Volume Down** and connect the USB cable to the PC.
   The bootloader warning screen appears.
3. **Long-press Volume Up** to enter Device Unlock mode, then confirm
   (the exact prompt varies; follow the on-screen instruction).
4. The phone wipes data and reboots. Set it up again, reconnect Wi-Fi, and
   confirm in Developer options that OEM unlocking is on/greyed-out.
5. Power off completely.
6. Hold **Volume Up + Volume Down**, then plug in USB.
7. At the warning screen, **short-press Volume Up** once to continue to
   Download mode.
8. Open Odin as administrator.
9. In **Options**, untick **Auto Reboot**. Leave **F. Reset Time** at its
   default.
10. Click **AP**, select **`A075-twrp-vbmeta-magisk.tar`** (flags 3).
11. Wait until Odin says `Added!!`, then click **Start**.
12. Wait for `PASS!`.
13. Follow **Boot straight into TWRP** below.

If Odin rejects the vbmeta entry, or TWRP does not boot on the unlocked
bootloader:

1. Try `A075-twrp-vbmeta.tar` (flags 2, test-key signed), then
   `A075-twrp.tar` (recovery only).
2. If all three fail, stop and report the exact screen/Odin message.
3. Restore `A075-stock-vbmeta.tar` and `A075-stock-recovery.tar` before
   relocking or returning to normal use.

---

## Boot straight into TWRP (both routes)

1. Disconnect USB.
2. Force the phone off if it is still on: hold **Power + Volume Down** for
   about 7–10 seconds.
3. Immediately hold **Power + Volume Up** until the TWRP splash appears.
   Release Power when the splash appears, keep holding Volume Up if needed.
4. First boot can take 30–60 seconds. Do not let Android boot first — on some
   units that restores the stock recovery.

If TWRP does not appear and the phone boots Android instead, repeat step 3.
On Route A, do not fall back to flags 2; restore the stock tars instead.

## First TWRP setup

1. If TWRP asks about keeping the system read-only, allow modifications.
2. From the main menu choose **Reboot > Recovery** once. This makes TWRP the
   active recovery and is important on Samsung MTK devices.

> **Before Format Data — known A07 bootloop risk.** Format Data is a known
> quirk on this device. Confirm the PC still has `A075-stock-vbmeta.tar` and
> `A075-stock-recovery.tar`, and that Download mode can be entered. If TWRP
> bootloops after Format Data, force off, enter Download mode, flash the stock
> vbmeta and stock recovery, and reboot. Data is already lost; the goal is to
> restore bootability. If Download mode is unavailable, stop and report the
> exact screen.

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

## Restore stock recovery and vbmeta

Flash `A075-stock-vbmeta.tar`, then `A075-stock-recovery.tar`, in Odin's AP
slot exactly like TWRP, with Auto Reboot off. Reboot. The stock vbmeta restores
the stock verification policy and matches the stock recovery. Do this before
relocking the bootloader.

The exact verified-boot color/state while flags 3 is installed is not proven
until the flash; do not assume it stays green, and do not relock while flags 3
is installed.

---

## Troubleshooting

**Odin: `SECURE CHECK FAIL: recovery` / `only official released binaries`**
The bootloader is still locked, or OEM unlocking was not applied. For Route B,
unlock it first; unlocking wipes data. For Route A, stop here: the locked
bootloader rejected the package. Restore the stock vbmeta and stock recovery;
do not unlock unless you accept the Route B consequences.

**Odin fails on `vbmeta`**
- **Route B (unlocked):** try the flags-2 tar first. If both fail, use the
  recovery-only tar. If that also fails, stop and report the exact message.
- **Route A (locked):** stop and restore the stock vbmeta/recovery. Do not
  flash flags-2 or recovery-only while locked.

**TWRP does not boot after the flags-3 tar**
The flags-3 image is an unproven A075 experiment, not a supported result.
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
Boot to Download mode and flash the stock vbmeta and stock recovery tars. Data
is already lost. If Download mode is unavailable, stop and report the exact
screen; do not blind-flash.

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
