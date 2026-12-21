#!/usr/bin/env bash
# Fail the build when Kconfig silently drops or changes a line of the NetHunter
# defconfig section.
#
# A defconfig is a request, not the result. Hidden symbols (no prompt) ignore
# the value written for them, unmet dependencies drop lines, defaults override
# what was left out. So after `make <name>_defconfig` every setting this
# project adds is compared, line by line, against the generated .config.
#
# usage: check-defconfig.sh <defconfig> <built .config> [section marker]
#        check-defconfig.sh --selftest
set -euo pipefail

usage() {
  echo "usage: $0 <defconfig> <built .config> [section marker]" >&2
  echo "       $0 --selftest" >&2
  exit 2
}

# check <defconfig> <built .config> <marker>
# Reads the settings below the marker line and reports each one that is not
# in the generated config, verbatim.
check() {
  local defconfig="$1" built="$2" marker="$3"
  local start line sym got count=0 lost=0
  [ -f "$defconfig" ] || { echo "check-defconfig: $defconfig not found" >&2; return 2; }
  [ -f "$built" ] || { echo "check-defconfig: $built not found" >&2; return 2; }
  start="$(tr -d '\r' < "$defconfig" | grep -n -F -- "$marker" | head -n 1 | cut -d: -f1)"
  [ -n "$start" ] || { echo "check-defconfig: marker '$marker' not found in $defconfig" >&2; return 2; }

  while IFS= read -r line; do
    case "$line" in
      '') continue ;;
      '# CONFIG_'*) ;;   # "# CONFIG_X is not set" is a setting, check it like the rest
      '#'*) continue ;;  # any other line after a # is a comment
    esac
    count=$((count + 1))
    if grep -qxF -- "$line" "$built"; then
      echo "  ok    $line"
      continue
    fi
    lost=$((lost + 1))
    sym="${line#\# }"
    sym="${sym%%=*}"
    sym="${sym%% *}"
    got="$(grep -m 1 -E "^(# )?${sym}(=| is not set)" "$built" || true)"
    echo "  LOST  $line"
    echo "        generated .config has: ${got:-nothing, the symbol is absent}"
  done < <(tr -d '\r' < "$defconfig" | tail -n +"$((start + 1))")

  [ "$count" -gt 0 ] || { echo "check-defconfig: no settings below '$marker'" >&2; return 2; }
  if [ "$lost" -gt 0 ]; then
    echo "check-defconfig: $lost of $count settings below '$marker' did not survive Kconfig" >&2
    return 1
  fi
  echo "check-defconfig: all $count settings below '$marker' are in the generated config"
}

selftest() {
  local tmp def built
  tmp="$(mktemp -d)"
  def="$tmp/defconfig"
  built="$tmp/.config"
  {
    echo "CONFIG_BASE=y"
    echo "# ===== NetHunter additions (selftest) ====="
    echo 'CONFIG_LOCALVERSION="-Nethunter-whyred"'
    echo "# a comment, skipped"
    echo "# CONFIG_MODULE_FORCE_UNLOAD is not set"
    echo "CONFIG_FW_LOADER_USER_HELPER=y"
  } > "$def"
  {
    echo "CONFIG_BASE=y"
    echo 'CONFIG_LOCALVERSION="-Nethunter-whyred"'
    echo "CONFIG_MODULE_FORCE_UNLOAD=y"
    echo "CONFIG_FW_LOADER_USER_HELPER_FALLBACK=y"
  } > "$built"
  echo "selftest 1: a hidden symbol dropped a line and an option came back =y, must fail with both"
  if check "$def" "$built" "NetHunter additions"; then
    echo "selftest FAILED: lost settings were not reported"; rm -rf "$tmp"; exit 1
  fi
  {
    echo "CONFIG_BASE=y"
    echo 'CONFIG_LOCALVERSION="-Nethunter-whyred"'
    echo "# CONFIG_MODULE_FORCE_UNLOAD is not set"
    echo "CONFIG_FW_LOADER_USER_HELPER=y"
  } > "$built"
  echo "selftest 2: every setting present, must pass"
  if ! check "$def" "$built" "NetHunter additions"; then
    echo "selftest FAILED: a complete config was rejected"; rm -rf "$tmp"; exit 1
  fi
  echo "selftest 3: marker not in the defconfig, must error"
  if check "$def" "$built" "no such marker" 2>/dev/null; then
    echo "selftest FAILED: a missing marker was accepted"; rm -rf "$tmp"; exit 1
  fi
  rm -rf "$tmp"
  echo "selftest: ok"
}

case "${1:-}" in
  -h|--help) usage ;;
  --selftest) selftest; exit $? ;;
esac
[ $# -ge 2 ] && [ $# -le 3 ] || usage
check "$1" "$2" "${3:-NetHunter additions}"
