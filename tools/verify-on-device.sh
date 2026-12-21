#!/usr/bin/env sh
# Post-flash verification for the whyred NetHunter kernel. Read-only.
#
# On the host, phone on USB (debugging on, su granted to shell):
#     tools/verify-on-device.sh [--markdown] [--expect <uname -r>] [--serial <id>]
# On the device, in a root shell:
#     sh verify-on-device.sh [--markdown] [--expect <uname -r>]
#
# Checks the kernel string, the NetHunter options in the running config
# (/proc/config.gz), WireGuard, the USB device controller, and the signed
# 88XXau.ko of the ak3-helper module against the running kernel. Loads
# nothing and writes nothing on the device. Exit status 1 when a check
# fails. --markdown wraps the whole report in a code fence for an issue.
#
# The expected options mirror the "NetHunter additions" section of
# patches/configs/whyred-nethunter_defconfig; keep the two in step.

set -u

EXPECT_PREFIX="4.4.302-Nethunter-whyred"
HELPER=/data/adb/modules/ak3-helper
REMOTE=/data/local/tmp/nh-verify.sh

MARKDOWN=0
EXPECT=""
SERIAL="${ANDROID_SERIAL:-}"
NL='
'
OUT=""
PASS=0 FAIL=0 WARN=0

usage() {
  cat <<EOF
usage: $(basename "$0") [--markdown] [--expect <uname -r>] [--serial <adb id>]

  --markdown   output in a code fence, ready to paste into an issue
  --expect R   also require the kernel release to be exactly R
  --serial S   adb serial, when more than one device is connected
EOF
}

badarg() {
  echo "$(basename "$0"): $1" >&2
  usage >&2
  exit 2
}

while [ $# -gt 0 ]; do
  case "$1" in
    --markdown) MARKDOWN=1 ;;
    --expect)
      [ $# -ge 2 ] || badarg "--expect needs a kernel release"
      case "$2" in ''|*[!A-Za-z0-9._+~-]*) badarg "--expect takes a kernel release such as 4.4.302-Nethunter-whyred-g0123456789ab" ;; esac
      EXPECT="$2"; shift ;;
    --serial)
      [ $# -ge 2 ] || badarg "--serial needs a device id"
      case "$2" in ''|*[!A-Za-z0-9._:-]*) badarg "--serial takes a device id" ;; esac
      SERIAL="$2"; shift ;;
    -h|--help) usage; exit 0 ;;
    *) badarg "unknown option $1" ;;
  esac
  shift
done

# ---- host side: hand this script to the device and run it there ----------
if [ ! -x /system/bin/getprop ]; then
  command -v adb >/dev/null 2>&1 || { echo "$(basename "$0"): adb not found in PATH" >&2; exit 2; }
  self="$0"
  case "$self" in /*|[A-Za-z]:[\\/]*|"") ;; *) self="$PWD/$self" ;; esac
  ADB="adb"
  [ -n "$SERIAL" ] && ADB="adb -s $SERIAL"
  opts=""
  [ "$MARKDOWN" = 1 ] && opts="$opts --markdown"
  [ -n "$EXPECT" ] && opts="$opts --expect $EXPECT"
  # CRs would break mksh on the device, and a Windows checkout has them
  tr -d '\r' < "$self" | $ADB shell "cat > $REMOTE" || {
    echo "$(basename "$0"): could not reach the device ($( [ -n "$SERIAL" ] && echo "$SERIAL" || echo "no serial given"))" >&2
    exit 2
  }
  $ADB shell "su -c 'sh $REMOTE$opts'"
  rc=$?
  $ADB shell "rm -f $REMOTE" >/dev/null 2>&1
  exit $rc
fi

# ---- device side ----------------------------------------------------------
emit() {
  line="[$1] $2"
  if [ "$MARKDOWN" = 1 ]; then OUT="$OUT$line$NL"; else printf '%s\n' "$line"; fi
}
ok()   { PASS=$((PASS + 1)); emit PASS "$1"; }
bad()  { FAIL=$((FAIL + 1)); emit FAIL "$1"; }
warn() { WARN=$((WARN + 1)); emit WARN "$1"; }
info() { emit INFO "$1"; }

# cfg_line <SYMBOL>: the line of the running config for that symbol, or nothing.
# Read through a pipe every time: the whole config does not fit in one
# argument ("Argument list too long") and this script writes no temp file.
cfg_line() {
  zcat /proc/config.gz 2>/dev/null | grep -m 1 -E "^(# )?CONFIG_$1(=| is not set)"
}

# cfg_is <SYMBOL> <y|n|value> <why>: PASS when the symbol has that value
cfg_is() {
  line="$(cfg_line "$1")"
  case "$2" in
    y) want="CONFIG_$1=y" ;;
    n) want="# CONFIG_$1 is not set" ;;
    *) want="CONFIG_$1=$2" ;;
  esac
  if [ "$line" = "$want" ]; then ok "$want: $3"
  elif [ "$2" = n ] && [ -z "$line" ]; then ok "CONFIG_$1 off: $3"
  else bad "want $want, the running kernel has ${line:-no such line}: $3"; fi
}

[ "$(id -u)" = 0 ] || { echo "verify-on-device: needs root, run it through su" >&2; exit 2; }

REL="$(uname -r)"
emit INFO "device : $(getprop ro.product.manufacturer) $(getprop ro.product.model) ($(getprop ro.product.device)), Android $(getprop ro.build.version.release), $(getprop ro.build.display.id)"
emit INFO "kernel : $REL"
emit INFO "root   : uid=0, Magisk $(magisk -v 2>/dev/null || echo 'not found'), SELinux $(getenforce 2>/dev/null)"

case "$REL" in
  "$EXPECT_PREFIX"*) ok "kernel string starts with $EXPECT_PREFIX" ;;
  *) bad "kernel string is $REL, expected $EXPECT_PREFIX*" ;;
esac
if [ -n "$EXPECT" ]; then
  if [ "$REL" = "$EXPECT" ]; then ok "kernel release is exactly $EXPECT"
  else bad "kernel release is $REL, expected $EXPECT"; fi
fi

CFG_OK=0
if zcat /proc/config.gz 2>/dev/null | grep -q '^CONFIG_'; then CFG_OK=1; ok "/proc/config.gz readable (CONFIG_IKCONFIG_PROC)"
else bad "/proc/config.gz not available, the config checks below are skipped"; fi
if [ "$CFG_OK" = 1 ]; then
  cfg_is LOCALVERSION '"-Nethunter-whyred"' "identifiable through uname"
  cfg_is ANDROID_PARANOID_NETWORK n "chroot and proot tools can bind sockets without AID_INET"
  cfg_is FW_LOADER_USER_HELPER y "firmware loading for external WiFi adapters"
  cfg_is FW_LOADER_USER_HELPER_FALLBACK y "the only switch for the user helper in this tree"
  cfg_is USB_CONFIGFS y "configfs USB gadget"
  cfg_is USB_CONFIGFS_F_HID y "HID gadget for DuckHunter and BadUSB"
  cfg_is USB_F_HID y "HID function"
  cfg_is USB_CONFIGFS_F_FS y "functionfs for the NetHunter USB gadget"
  cfg_is MODULES y "out-of-tree modules"
  cfg_is MODULE_UNLOAD y "rmmod"
  cfg_is MODULE_SIG_FORCE y "unsigned modules are rejected"
  cfg_is WIREGUARD y "WireGuard built into the kernel"
  cfg_is CFG80211 y "configuration API the external driver registers with"
  case "$(cfg_line MODULE_FORCE_UNLOAD)" in
    CONFIG_MODULE_FORCE_UNLOAD=y) info "CONFIG_MODULE_FORCE_UNLOAD=y: on in v1.2 and earlier, off from the 2026-11 pins" ;;
    *) info "CONFIG_MODULE_FORCE_UNLOAD off" ;;
  esac
  case "$(cfg_line MAC80211)" in
    CONFIG_MAC80211=*) info "CONFIG_MAC80211 on" ;;
    *) info "CONFIG_MAC80211 off: only external drivers with their own stack work (88XXau)" ;;
  esac
  emit INFO "declared trade-offs: $(cfg_line CFG80211_CERTIFICATION_ONUS), $(cfg_line CFG80211_INTERNAL_REGDB)"
fi

udc="$(ls /sys/class/udc 2>/dev/null | head -n 1)"
if [ -n "$udc" ]; then ok "USB device controller $udc present, a gadget can be bound"
else bad "no USB device controller under /sys/class/udc"; fi
if [ -e /dev/hidg0 ]; then info "/dev/hidg0 exists: a HID gadget is configured right now"
else info "no /dev/hidg0 right now: the NetHunter app creates the HID gadget on demand"; fi

wg="$(cat /sys/module/wireguard/version 2>/dev/null)"
if [ -n "$wg" ]; then ok "WireGuard $wg registered"
elif dmesg 2>/dev/null | grep -q "WireGuard .* loaded"; then ok "WireGuard loaded at boot (dmesg)"
elif [ "$CFG_OK" = 1 ]; then bad "CONFIG_WIREGUARD=y but WireGuard is not registered"
else warn "WireGuard not registered"; fi

if [ -d "$HELPER" ]; then
  ok "ak3-helper module installed under /data/adb/modules"
  if [ "$(cat "$HELPER/version" 2>/dev/null)" = "$(cat /proc/version)" ]; then
    ok "helper module was installed for the running kernel"
  else
    bad "helper module was installed for another kernel; it removes itself on the next boot"
  fi
  ko="$HELPER/system/lib/modules/88XXau.ko"
  if [ -f "$ko" ]; then
    ok "88XXau.ko present (RTL8812AU, 8821AU and 8814AU adapters)"
    signed=0
    if tail -c 4096 "$ko" | grep -a -q "Module signature appended" 2>/dev/null; then signed=1
    elif [ -n "$(tail -c 4096 "$ko" | strings 2>/dev/null | grep -m 1 'Module signature appended')" ]; then signed=1
    fi
    if [ "$signed" = 1 ]; then ok "88XXau.ko carries a module signature"
    else bad "88XXau.ko is unsigned, this kernel rejects it (CONFIG_MODULE_SIG_FORCE)"; fi
    vm="$(modinfo "$ko" 2>/dev/null | sed -n 's/^vermagic:[[:space:]]*//p' | head -n 1 | cut -d' ' -f1)"
    [ -n "$vm" ] || vm="$(strings "$ko" 2>/dev/null | grep -m 1 '^vermagic=' | cut -d= -f2 | cut -d' ' -f1)"
    if [ -z "$vm" ]; then info "vermagic of 88XXau.ko not readable here (no modinfo, no strings)"
    elif [ "$vm" = "$REL" ]; then ok "vermagic of 88XXau.ko matches the running kernel"
    else bad "vermagic of 88XXau.ko is $vm, the running kernel is $REL"; fi
  else
    bad "88XXau.ko missing under $HELPER/system/lib/modules"
  fi
  if grep -q '^88XXau ' /proc/modules; then info "88XXau is loaded"
  else info "88XXau not loaded: normal until an adapter is plugged in"; fi
else
  warn "ak3-helper module not installed: flash the zip again with Magisk present (README, Troubleshooting)"
fi

if pm list packages 2>/dev/null | grep -q '^package:com.offsec.nethunter$'; then
  info "NetHunter app $(dumpsys package com.offsec.nethunter 2>/dev/null | sed -n 's/.*versionName=//p' | head -n 1) installed"
else
  info "NetHunter app not installed (docs/nethunter-app-chroot-guide.md)"
fi
if [ -d /data/local/nhsystem/kali-arm64 ]; then info "Kali chroot present under /data/local/nhsystem/kali-arm64"
else info "no Kali chroot under /data/local/nhsystem/kali-arm64"; fi

extra=""
for i in /sys/class/net/*; do
  n="${i##*/}"
  case "$n" in lo|dummy0|bond0|bonding_masters|rmnet_*|r_rmnet_*|wlan0|wlan1|p2p0|ip_vti0|ip6_vti0|sit0|ip6tnl0) continue ;; esac
  extra="$extra $n"
done
[ -n "$extra" ] && info "other interface(s) present:$extra (an external adapter?)"

summary="$PASS passed, $FAIL failed, $WARN warnings"
if [ "$MARKDOWN" = 1 ]; then
  printf '```text\n%s\n```\n' "$OUT$summary"
else
  printf '%s\n' "$summary"
fi
[ "$FAIL" -eq 0 ]
