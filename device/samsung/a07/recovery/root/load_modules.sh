#!/system/bin/sh
# Load vendor kernel modules packed into the recovery ramdisk.
# TWRP's init normally loads /lib/modules/modules.load.recovery itself;
# this script is a fallback and also loads the touch modules which are
# not part of the stock recovery list.
MODDIR=/lib/modules
INSMOD=/system/bin/insmod
[ -d "$MODDIR" ] || exit 0
if [ -f "$MODDIR/modules.load.recovery" ]; then
    while read -r m; do
        [ -n "$m" ] || continue
        [ -f "$MODDIR/$m" ] || continue
        "$INSMOD" "$MODDIR/$m" >/dev/null 2>&1
    done < "$MODDIR/modules.load.recovery"
fi
# Touch panel (chipone) is only in vendor_dlkm, not in vendor_boot.
for m in touch_common.ko chipone.ko; do
    [ -f "$MODDIR/$m" ] || continue
    "$INSMOD" "$MODDIR/$m" >/dev/null 2>&1
done
exit 0
