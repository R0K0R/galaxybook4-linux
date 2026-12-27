#!/usr/bin/env bash
# Point Intel's ipu6-camera-hal at Samsung's tuning for an OV02C10 webcam.
# usage: apply.sh CONFIG_DIR TUNING_DIR [CSI_PORT]
#   CONFIG_DIR  the HAL's configuration, e.g. /etc/camera/ipu6epmtl (or a copy)
#   TUNING_DIR  extract.sh's out/webcam
#   CSI_PORT    where the sensor sits; 4 on the Galaxy Book4 Pro 360. See
#               `media-ctl -p`: "ov02c10 ..." -> "Intel IPU6 CSI2 <port>"
set -euo pipefail
[ $# -ge 2 ] || { sed -n '3,8s/^# \{0,1\}//p' "$0" >&2; exit 2; }
conf=$1 tuning=$2 port=${3:-4}
aiqb=$(find "$tuning" -name 'OV02C10_*.aiqb' | head -n 1)
[ -n "$aiqb" ] || { echo "no OV02C10_*.aiqb in $tuning" >&2; exit 1; }
module=$(basename "$aiqb" .aiqb)
sensor=$conf/sensors/ov02c10-uf.xml
[ -f "$sensor" ] || { echo "$sensor not found: is this ipu6-camera-hal's config?" >&2; exit 1; }
old=$(grep -oE 'OV02C10_[A-Za-z0-9]+_[A-Z]+' "$sensor" | head -n 1)

install -m 644 "$aiqb" "$conf/$module.aiqb"
install -m 644 "$tuning/graph_settings_$module.xml" "$conf/gcss/"
for f in "$sensor" "$conf/libcamhal_profile.xml"; do [ -f "$f.orig" ] || cp "$f" "$f.orig"; done
sed -i "s/$old/$module/g" "$sensor"
# The HAL lists this sensor once per possible port and may open the wrong one.
sed -i -z "s/<availableSensors value=\"[^\"]*\"/<availableSensors value=\"ov02c10-uf-$port\"/" "$conf/libcamhal_profile.xml"
echo "$old -> $module, CSI port $port (originals kept as *.orig)"
