# On-device verification (no flashing)

This project was tested on the live SM-A075F (A075FXXU1AYG6, binary 1) by
running the real TWRP ramdisk payload in a chroot on the stock kernel. Nothing
was written to flash, and the bootloader remained locked.

## Test setup

- Host: rooted stock Android, kernel `5.10.233-android12-9-31702120`
  (`#1 SMP PREEMPT Tue Jul 15 13:53:53 UTC 2025`), the exact kernel shipped in
  this recovery image.
- Payload: the unpacked ramdisk from `A075-twrp-recovery.img` (`/system/bin/recovery`,
  `/system/lib64/libminuitwrp.so`, `/twres`, `/system/bin/linker64`, ...).
- Isolation: private mount namespace; tmpfs on `$ROOT/dev` with dev-capable
  mount options (the host `/data` is `nodev`); nodes for `dri/card0`,
  `input/event*`, `graphics/fb0`, `ashmem`, `kmsg`, tty/ptmx, null/zero/random;
  bind-mounted `/dev/__properties__`, `/proc` and `/sys`; **empty
  `/dev/block`**; `/data`, `/cache` and `/metadata` redacted from the namespace.
- Security: `setpriv` dropped `CAP_MKNOD`, `CAP_SYS_BOOT`, `CAP_SYS_MODULE`
  and `CAP_SYS_RAWIO` (kept `CAP_SYS_ADMIN`/`CAP_SYS_CHROOT` for DRM and
  chroot). SELinux was set permissive for the run, as recovery expects.
- Display: `surfaceflinger` and `vendor.hwcomposer-2-3` were stopped so the
  test could take `/dev/dri/card0` exclusively; both were restarted afterward.

## Results

TWRP started as pid 20427 at 21:31:52 and reached the main menu:

```
Starting TWRP 3.7.0_11-1_physwizz-8bd48201 on Sat Dec 12 21:31:52 2026
 (pid 20427)
...
Starting the UI...
setting DRM_FORMAT_BGRA8888 and GGL_PIXEL_FORMAT_BGRA_8888
setting DRM_FORMAT_ARGB8888 and GGL_PIXEL_FORMAT_RGBA_8888
Using drm graphics.
I:TWFunc::Set_Brightness: Setting brightness control to 255
I:Loading package: splash (/twres/splash.xml)
...
I:Scaling theme width 0.666667x and height 0.833333x, offsets x: 0 y: 0 w: 0 h: 0
I:Loading resources...
...
I:Set page: 'main'
I:Set page: 'clear_vars'
I:Set page: 'main2'
```

A synthetic multitouch tap (ABS_MT_SLOT/TRACKING_ID/POSITION_X/POSITION_Y,
BTN_TOUCH, SYN_REPORT) was injected on `/dev/input/event7` (`chipone-tddi`,
ABS_MT_POSITION_X 0..719, ABS_MT_POSITION_Y 0..1599) at screen position
528,1000 — the Settings button of the 1080x1920 theme. One second later the
log showed:

```
I:Set page: 'settings'
```

The process stayed alive for the full 20 s observation window and was killed
by the harness. No crash, no segfault, no DRM/input error in dmesg.

## Render proof and chroot display limit (22:50 run)

TWRP's own screenshot action (power+volume-down, the normal TWRP key chord)
saved a 720x1600 PNG of the main menu: `docs/twrp-main-menu.png`
(SHA-256 `e158e234d74ac63c8955f6c9fd8a1ef77a59cb4f7265a69287779bdaeb33a65a`).
The UI is correctly rendered: theme, buttons, version, battery and CPU
readouts are clean; there is no distorted text in the draw buffer.

While that screenshot was taken, the live DRM state showed:

- `recovery` as the only DRM client and DRM master;
- two 720x1600 ARGB8888 framebuffers (pitch 2880) owned by `recovery`, with
  the active one at framebuffer refcount 2;
- `card0-DSI-1` `connected` / `enabled` / `On`;
- backlight 255.

The physical panel still stayed black. It came back only when Android's
composer restarted. Stopping and restarting `surfaceflinger` /
`vendor.hwcomposer-2-3` also caused an Android userspace restart (the
"Powered by Android" boot animation). The kernel did **not** reboot: the boot
ID stayed `68a6a22c-8f2b-45f9-951f-1265a776acc9` and uptime continued.

This is a limitation of the chroot handoff, not of TWRP's renderer. The
composer had already powered down or reprogrammed the panel/OVL, and a
minimal recovery DRM client does not replay the full MTK panel power-on
sequence. A real recovery boots with a clean display state before Android's
composer exists.

A separate check created two dumb buffers on the live card0 and mapped them
while Android kept running. Their `MAP_DUMB` offsets were `0x100000000` and
`0x100465000`, and the mappings did not alias. TWRP's two surfaces are
therefore distinct; the black panel is not a double-buffer aliasing bug.

In the 60 s run the key chord was injected at t=15 and TWRP saved the PNG one
second later, so the input path was live. The synthetic taps sent later in
that same run (t=35 and t=50) did not open Settings, and a second screenshot
chord at t=45 did not fire either. Touch delivery in the chroot after the
first screenshot is not reproducible; the 21:31 run above remains the touch
proof.

## CRTC re-init attempt: negative result and watchdog reset (23:26 run)

A further attempt tried to bring the panel back by disabling every CRTC from a
small helper before TWRP started. The helper disabled crtc 67, 99 and 107
successfully (`disable = 0`). TWRP then took DRM master as before: plane-0
stayed on crtc-0 with a 720x1600 ARGB8888 framebuffer at pitch 2880
(framebuffer 109, later 108), `card0-DSI-1` stayed On and backlight stayed
255.

The panel stayed black. The power+volume-down chord at t=40 reloaded
the main page but saved no screenshot, and the synthetic Settings tap did not
register (`TOUCH_TEST=no_settings_page`).

About five minutes after cleanup, at 23:33, the phone hard-rebooted. The
previous boot's `/proc/last_kmsg` (copied to the on-device `test-logs3` log
set as `last_kmsg.txt`) ends at uptime 4616.9 s in an aee_hangdet/kwdt task
dump; that boot had itself started after an earlier watchdog reset
(`exp_type 0x2`, `wdt_status 0x2`).
There is no kernel oops or BUG from recovery or its DRM client in either
boot. The run's dmesg does show an M4U/IOMMU translation fault on
`L1_OVL_2L_RDMA0` at 23:27:58, while the Android composer is being restarted
during cleanup; the same fault class appeared in the 22:50 run without a
hang. The exact trigger of the final watchdog is not recorded, but the
sequence is: composer restart, M4U fault, system hang, hardware watchdog
reset.

Disabling the CRTCs therefore did not restore the panel, and the chroot
display-takeover path can wedge the system. No further display-takeover runs
are planned without a specific fix to the panel enable sequence. A real
recovery boots with the bootloader/kernel panel power-on sequence and with no
Android composer to tear the OVL down first; that path can only be tested by
flashing.

## Repeat after a clean boot (00:11 run): UI proof, panel still blank

After the watchdog reset a clean boot was used for one more chroot run at the
user's request. TWRP started at 00:11:25, reached `main2`, the synthetic tap
opened `settings`, and the power+volume-down chord saved a 720x1600 screenshot
of the Settings page (SHA-256
`65e378cb10cd776eeffe5b6211331dfd4e311cc2d3ec9526fe7dec33f505a9a2`). The panel
stayed black; the phone gave TWRP's haptic feedback on touch while the UI was
live.

The previous boot's kernel log explains the gap: there is no `lcm_enable` or
`lcm_prepare` during the TWRP run. The only LCM power lines are
`lcm_disable`/`lcm_unprepare` at shutdown. TWRP's `drmModeSetCrtc` therefore
did not execute the MTK panel enable sequence, even though `card0-DSI-1`
reported connected/enabled/On and backlight 255. This is the panel-handoff
failure, not a renderer failure.

A watchdog cleanly rebooted the phone at 00:15:23; temporary root was lost and
regained. Android recovered; no partition was written. The TWRP image's
kernel, DTB and recovery_dtbo are byte-identical to the stock recovery image;
the cmdline differs only by `buildvariant=eng`. The image's display hardware
description is stock. The open question is TWRP's cold-boot panel enable, not
the kernel/DTB.

Until the panel enable is proven, this image is not ready to flash on a device
the user depends on. The next test is to force the DSI connector's DPMS off/on
after TWRP starts through a duplicated DRM master fd and look for
`lcm_enable`; the logs are in `test-logs4`.

## What this proves

- The recovery binary and `libminuitwrp.so` from this build execute on the
  exact live kernel; the shipped modules match the live vermagic
  `5.10.233-android12-9-31702120 SMP preempt mod_unload modversions aarch64`.
- DRM/KMS output on MT6789 works: card0 opens, a DRM mode is set, the
  framebuffer is rendered, the theme scales to the 1080x1920 panel.
- Backlight control works (`/sys/class/leds/lcd-backlight`, 0..255).
- The `chipone-tddi` touch panel delivers multitouch events to TWRP and TWRP's
  input handling turns them into page transitions.

## What this cannot prove

- Bootloader/AVB acceptance of a test-key-signed recovery image. That needs an
  actual Odin flash. Two packages cover it: `A075-twrp-vbmeta-magisk.tar`
  (stock Samsung vbmeta, flags 3, the same recipe reported in the Magisk v26.3
  A075 thread) and the fallback `A075-twrp-vbmeta.tar` (test-key vbmeta,
  flags 2, unlocked bootloader only).
- The real cold-boot handoff: ramdisk `init`, `ueventd` coldboot, module
  loading from `init.recovery.mt6789.rc`, partition scan and decryption.
- MTP, USB mass storage, fastbootd and actual backup/restore I/O.

A first run failed in the test harness only because the hand-built `/dev` did
not include `/dev/ashmem`; the kernel has `CONFIG_ASHMEM=y` and the real
ramdisk's `ueventd.rc` creates that node at boot. The rerun with the node
added passed.

The 21:31 and 22:50 runs restored the Android display stack
(`surfaceflinger` and `vendor.hwcomposer-2-3` running, SELinux enforcing)
with no reboot. The 23:26 run did not: the phone hard-rebooted on the
watchdog about five minutes after cleanup. Nothing was written to flash in
any run.

## 01:10 panel enable and the remaining text artifact (Dec 13)

A later run at 01:10 finally lit the panel. TWRP reached the main menu and
accepted touch, and the power+volume-down chord saved clean 720x1600
screenshots:

- `Screenshot_2026-12-12-13-10-24.png` (main menu)
- `Screenshot_2026-12-12-13-10-30.png` (time zone / settings)

The panel required a full sequence, now implemented in `dpms_shim.c`:
connector DPMS OFF/ON, a legacy `drmModeSetCrtc(fb=0)` disable followed by a
`SetCrtc(fb)` enable, a final DPMS ON, and a real backlight `0 -> 255`
transition. The CPU screenshots are clean, but the physical panel showed
distorted text.

### What was ruled out

- Raw scanout of the clean screenshot through nine configurations
  (ARGB8888/ABGR8888/XRGB8888/XBGR8888/RGB565, pitch 2880/2944, width
  720/736) was readable in **all nine** at 60 Hz. Config 0 (ARGB8888,
  720x1600, pitch 2880, the exact TWRP format) was also readable at 90 Hz.
- Forcing TWRP's mode to 60 Hz through the shim did not remove the
  distortion; the shim log confirms the rewrite (`vt=2904`, 60 Hz).
- Replacing `drmModePageFlip` with `drmModeSetCrtc` removed the speaker
  buzzing and kept TWRP visible, but the text stayed distorted.
- Four earlier sample types (A-D) and the E-series overlay rectangles did
  not match. The user then described the artifact as a mixture of H3/H4/H5:
  half of a word loses its fill and keeps only a faint outline, the same
  happens on the other axis, and the clean word is faintly visible
  underneath -- but much more severe than those reference samples.

### Current hypothesis: the alpha byte

TWRP renders into `DRM_FORMAT_ARGB8888` (`GGL_PIXEL_FORMAT_RGBA_8888`).
`gr_clear()` fills black with alpha 0, and the TTF text path does not
guarantee alpha 255 in glyph interiors. The CPU screenshot path
(`gr_save_screenshot`) drops alpha, so it always looks clean. If the MTK
primary plane composites the framebuffer with straight alpha, glyph
interiors become transparent, antialiased rims remain faintly visible, and
anything underneath (a stale plane or the previous frame) ghosts through.
That is exactly the H3/H4/H5 combination.

Two non-flashing tests are prepared:

- `dpms_shim_xrgb.so` rewrites `DRM_FORMAT_ARGB8888` to
  `DRM_FORMAT_XRGB8888` in both `drmModeAddFB2` and the
  `DRM_IOCTL_MODE_ADDFB2` request, so the plane ignores the alpha byte.
  The memory layout and colours are unchanged. XRGB8888 was already one of
  the clean 60 Hz scanout configurations.
- `a07_alpha_shot.py` freezes the recovery process, reads both
  `/dev/dri/card0` dumb-buffer mappings from `/proc/<pid>/mem` **with alpha
  intact**, and writes RGB, alpha, straight-alpha and premultiplied
  previews plus statistics for bright and dark pixels. This distinguishes
  alpha corruption from stale/cache-corrupted RGB in one capture.

At the time of writing the phone was on Android with the bootloader still
locked, no partitions written, and temporary root lost after the watchdog
reboot. The next run needs root re-enabled, then:

```
sh /data/user/0/ai.antigem/files/usr/tmp/a07_show_twrp_dpms.sh
```

The harness now deploys the XRGB shim and captures the two buffers at
t=5 s. A readable panel with clean RGB in the capture confirms the alpha
cause; a still-distorted panel with clean RGB and alpha 0 in text interiors
confirms it from the other side.


## Resolution: the ARGB alpha byte (Dec 13, 07:54 and 07:59)

The alpha hypothesis was correct. Two runs proved it:

- **07:54** — the chroot used the previous `libminuitwrp.so` plus
  `dpms_shim_xrgb.so`, which rewrites `DRM_FORMAT_ARGB8888` to
  `DRM_FORMAT_XRGB8888` in `drmModeAddFB2`/`ADDFB2`. The user confirmed the
  panel text distortion was **completely gone**.
- **07:59** — the chroot was switched to the exact CI-built
  `libminuitwrp.so` from run `49028363792` (SHA-256
  `d3e1881f5e6670116de0d857d4aaff6620a545a42401a97b69d3cd8982ae9be7`,
  containing `setting DRM_FORMAT_XRGB8888`) and to a plain panel-enable shim
  that does **not** rewrite the format. The panel was again clean. This
  proves the flashable image, not just the shim workaround.

The mechanism is now certain: TWRP's `RECOVERY_BGRA` path allocates
`DRM_FORMAT_ARGB8888`, `gr_clear()` leaves the black background at alpha 0,
and the MTK primary plane composites the buffer as straight alpha. Glyph
interiors became transparent, their antialiased rims stayed faintly white,
and the previous contents showed through. `gr_save_screenshot()` writes
`PNG_COLOR_TYPE_RGB` and discards alpha, which is why every screenshot was
clean while the panel was not. XRGB8888 keeps the identical memory layout and
colours but makes the plane ignore the alpha byte. The CI build also adds an
`msync` before the flip; on these device mappings `msync` returns `EINVAL`
(VM_IO/VM_PFNMAP) and is not part of the fix.

### Capture limitation

`a07_alpha_shot.py` could not read the dumb buffers through
`/proc/<pid>/mem`: both mappings are device mappings, and the read fails with
`EIO`. A future capture must dump the buffer from inside the recovery process
(e.g. from the preload shim at flip time), not from `/proc`. The visual result
made that unnecessary for this fix.

### Haptics note

The 07:59 harness still injected a synthetic tap at (528,1000), which landed
on **Reboot**, and then sent the power/volume-down screenshot chord. TWRP
vibrates for every button press and page action, so the page changes produced
a burst of haptics. It is only the vibration motor, not a hardware fault, and
the motor was off after the reboot (`duration=0`, `activate=0`). The harness
now uses `dpms_shim_safe.so`, which no-ops TWRP's `vibrate()` symbol, and no
longer injects any touch or key events.

## Build 10 final audit and live-panel check (Dec 13)

CI run `49072180299` (head `3038888`) produced artifact `A075-twrp-10`. Before
packaging, the artifact was unpacked and checked:

- boot header v2, product name `SRPYC25B001`, kernel load `0x40000000`,
  ramdisk load `0x66f00000`, tags and DTB load `0x47c80000`;
- kernel, DTB and recovery DTBO byte-identical to the stock recovery image;
- 214 modules in `/lib/modules`, 214 unique entries in `modules.load.recovery`,
  214 entries in `modules.dep`, dependency order valid, and every listed module
  present;
- `modules.alias` and `modules.softdep` byte-identical to stock, and the seven
  previously missing modules (`mediatek-cpufreq-hw`, `mtk-dvfsrc-devfreq`,
  `mtk-dvfsrc-helper`, `mtk-swpm-perf-arm-pmu`, `mtk_slbc`, `tzdev`,
  `vcp_status`) byte-identical to stock;
- malformed `/# sdcard` entry gone; `/product_image` now has
  `backup=0;flashimg=1;display="Product Image"`; `recovery.fstab` and
  `twrp.flags` are identical;
- `load_modules.sh` skips modules already in `/proc/modules`, maps `-` to `_`,
  and logs failures to `/tmp/load_modules.log`; `init.recovery.mt6789.rc`
  calls it on `fs`;
- no `mtk_plpath_utils` call remains in the init chain. The separate
  `mtk-plpath-utils.rc` still ships but nothing imports it; it is inert and its
  target binary is absent.

A physical-panel chroot run of the build-10 ramdisk (surfaceflinger and
hwcomposer stopped, clean reboot after 90 s) reached the main menu and opened
Advanced. The screenshot is clean and readable:

- `Screenshot_2026-12-13-00-11-07.png`, 720x1600, SHA-256
  `ddc4a0a8b18ff70ab09f3098ed238c55d73516befec133713464bc69651749d7`.

The run's log shows `/product_image` with `Display_Name: Product Image` and no
`E:Unknown File System: 'sdcard'`. The remaining mount/apex/MTP errors are the
known empty-`/dev/block` harness limitation. Android rebooted cleanly
afterward, the bootloader stayed locked, and no partition was written.

Two Odin tars are provided.

`A075-twrp-vbmeta-magisk.tar` is the flags-3 package. It is the experiment on
Route A (locked bootloader) and the first flash on Route B (official unlock,
the only supported route). It contains this recovery image plus the stock
Samsung vbmeta with only the 32-bit AVB flags field changed from `0` to `3`
(`HASHTREE_DISABLED | VERIFICATION_DISABLED`). The Samsung public key and all
stock descriptors are retained; the signature is intentionally invalid because
the header changed. This is the same vbmeta recipe reported in the XDA A075
Magisk 26.3 thread, but that is a community report: it is not independently
verified here and no package hash is available. `vbmeta_magisk.img` is the raw
image.

Because vbmeta is the top-level trust anchor, flags 3 changes the verification
policy for the whole slot, not just recovery. If the bootloader accepts it,
normal Android boot also runs with verification/hashtree disabled. The exact
verified-boot color, Knox and Play Integrity effects are not proven until the
flash. Restore the stock vbmeta before returning to normal use, and never
relock while flags 3 is installed.

`A075-twrp-vbmeta.tar` is the fallback on an **unlocked** bootloader only. It
contains the same recovery image plus a stock-descriptor vbmeta re-signed with
the AVB test key and flags 2 (verification disabled, hashtree preserved). Its
chain descriptors still point at the stock `prism`/`optics` keys. It is validly
signed, but with a key the A075 bootloader has not seen; on a locked bootloader
it is not a boot path.

### Why the flags-3 image is expected to pass AVB

The A07 LK is a MediaTek LK with libavb. The public MTK `avb_user_verification`
code reads the top-level vbmeta header **without verifying its signature** and
reports verification as disabled when the `VERIFICATION_DISABLED` flag (value
2) is set. The A07
LK binary contains the corresponding `[AVB] Fail To Get Verification Disabled
Bit` path. In `load_vfy_boot()`, when `boot_authentication()` returns 0 the
bootloader passes `AVB_SLOT_VERIFY_FLAGS_ALLOW_VERIFICATION_ERROR` to
`avb_slot_verify()` and then forces the result to OK, so signature, descriptor
and rollback-index errors are not fatal.

The A075 community evidence points the same way, but it is not a test of this
payload: the Magisk 26.3 A075 package posted on XDA is reported to be a patched
`boot.img` plus a stock `vbmeta.img` with flags 3 and an invalid signature. No
hash or independent test log is available for that package. The same recipe is
used here for recovery. By contrast, the physwizz A075 TWRP release contains
only `recovery.img`, no vbmeta, so it leaves the stock flags 0; the missing
vbmeta alone is enough to explain the reported failure and is not evidence that
a correctly packaged TWRP cannot boot.

What cannot be proven off-device is whether Samsung's private LK adds a check
that the public MTK flow does not have. The Magisk report suggests the flags-3
path works for a Magisk-patched stock boot image, but it does not exercise this
80 MiB TWRP recovery payload, so the remaining risk is not quantified. Only a
flash can settle it for this exact image.

The recovery image's AVB footer carries rollback index 1, while stock carries
0. This is not a one-way door on the bypass path: `avb_slot_verify()` only
reads rollback indexes, and LK calls `record_avb_version()` only when
`boot_authentication()` is nonzero. With verification disabled the counter is
therefore not advanced. If the bypass does not trigger, the test-key recovery
fails regardless, so the rollback index is not the deciding factor.

### Final artifacts

The CI-built payloads from run `49072180299` are:

```
f52db9da55f8afc1aa4a8110c1651bc23d975e1db4a04f7728da976850667f41  A075-twrp-recovery.img
2a160adc17c2288222bd1fe09ce2188a074a7866bd611460b623116979b7ac4a  A075-twrp.tar
```

Both vbmeta tars are rebuilt locally from the same recovery image:

```
8e12f6f551753b949f9b64f4243718abfbffcbf3964c5f0da062782d714fb9ab  A075-twrp-vbmeta-magisk.tar   flags 3, Route A experiment / Route B first flash
a34eb905a558a3a80eca4e88713cb08443f364e4d7d5df5dfbe2bf8b55dd0d07  A075-twrp-vbmeta.tar          flags 2, fallback
20d489a9f8b9900ba2aa8312a2ddd0e868c73e6646327f4462094d1c7031ac1b  vbmeta_magisk.img
44a84c802949c5132f8a02ed003a471c60442d21bcaef92f67b9ab62af66ffb2  vbmeta_disabled.img
```

The complete final-folder hash list is in `SHA256SUMS.txt`.

AVB acceptance, the cold-boot init handoff and module loading, decryption,
MTP, fastbootd and Download mode still need the Odin flash. The bootloader
remained locked and no partition was written during any test.
