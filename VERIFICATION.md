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
  actual Odin flash; `A075-twrp-vbmeta.tar` disables verification to cover it.
- The real cold-boot handoff: ramdisk `init`, `ueventd` coldboot, module
  loading from `init.recovery.mt6789.rc`, partition scan and decryption.
- MTP, USB mass storage, fastbootd and actual backup/restore I/O.

A first run failed in the test harness only because the hand-built `/dev` did
not include `/dev/ashmem`; the kernel has `CONFIG_ASHMEM=y` and the real
ramdisk's `ueventd.rc` creates that node at boot. The rerun with the node
added passed.

After each run the Android display stack was restored (`surfaceflinger` and
`vendor.hwcomposer-2-3` running, SELinux enforcing) with no reboot and no
change to flash.
