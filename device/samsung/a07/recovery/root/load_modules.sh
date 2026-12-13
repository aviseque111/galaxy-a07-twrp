#!/system/bin/sh
# Load vendor kernel modules packed into the recovery ramdisk.
# modules.load.recovery is dependency ordered: for example mediatek-drm
# needs mtk_slbc, and mtk-mmc-sec needs rpmb-mtk/tzdev.  TWRP's init may
# already have loaded the list through libmodprobe; in that case the
# /proc/modules check below skips the module and insmod is not run again.
MODDIR=/lib/modules
INSMOD=/system/bin/insmod
LOG=/tmp/load_modules.log
: > "$LOG" 2>/dev/null || LOG=/dev/null

[ -d "$MODDIR" ] || exit 0

if [ -f "$MODDIR/modules.load.recovery" ]; then
    while read -r m; do
        [ -n "$m" ] || continue
        [ -f "$MODDIR/$m" ] || { echo "missing $m" >> "$LOG"; continue; }
        # /proc/modules replaces '-' with '_' in module names.
        name=$(echo "${m%.ko}" | tr -- '-' '_')
        grep -q "^$name " /proc/modules && continue
        "$INSMOD" "$MODDIR/$m" >/dev/null 2>&1 || echo "failed $m" >> "$LOG"
    done < "$MODDIR/modules.load.recovery"
fi

exit 0
