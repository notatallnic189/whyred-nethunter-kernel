# whyred NetHunter Kernel

![whyred NetHunter Kernel](docs/banner.png)

[![Build](https://github.com/notatallnic189/whyred-nethunter-kernel/actions/workflows/build-kernel.yml/badge.svg)](https://github.com/notatallnic189/whyred-nethunter-kernel/actions/workflows/build-kernel.yml)
[![Release](https://img.shields.io/github/v/release/notatallnic189/whyred-nethunter-kernel)](https://github.com/notatallnic189/whyred-nethunter-kernel/releases)
[![Downloads](https://img.shields.io/github/downloads/notatallnic189/whyred-nethunter-kernel/total?label=downloads)](https://github.com/notatallnic189/whyred-nethunter-kernel/releases)
[![Last commit](https://img.shields.io/github/last-commit/notatallnic189/whyred-nethunter-kernel?label=last%20commit)](https://github.com/notatallnic189/whyred-nethunter-kernel/commits/main)
[![License](https://img.shields.io/badge/license-MIT-blue)](LICENSE)
![Device](https://img.shields.io/badge/device-Redmi%20Note%205%20Pro%20%28whyred%29-red)
[![Telegram](https://img.shields.io/badge/Telegram-t.me%2Fwhyrednethunter-26A5E4?logo=telegram)](https://t.me/whyrednethunter)
[![XDA](https://img.shields.io/badge/XDA-support%20thread-orange?logo=xdadevelopers)](https://xdaforums.com/t/kernel-whyred-nethunter-kernel-for-los-18-1-hid-gadget-rtl8812au-injection-ci-built.4800231/)

Custom kernel for the **Xiaomi Redmi Note 5 Pro (whyred, SDM636)** that turns a
LineageOS 18.1-class ROM into a Kali NetHunter capable platform. Built by
GitHub Actions, shipped as a flashable AnyKernel3 zip, zero paid tools.

**Latest release: [v1.2](https://github.com/notatallnic189/whyred-nethunter-kernel/releases/tag/v1.2), installer that explains itself, clean version strings, leaner zip. Verified end to end on a real device twice: kernel, NetHunter app and Kali chroot (see below)**

**Community:** [XDA support thread](https://xdaforums.com/t/kernel-whyred-nethunter-kernel-for-los-18-1-hid-gadget-rtl8812au-injection-ci-built.4800231/) | [Telegram channel t.me/whyrednethunter](https://t.me/whyrednethunter) (release announcements, flash help) | [landing page](https://notatallnic189.github.io/whyred-nethunter-kernel/)

**In a hurry:** back up `boot` in TWRP, flash the [latest zip](https://github.com/notatallnic189/whyred-nethunter-kernel/releases/latest), then run `tools/verify-on-device.sh` with the phone on USB and read the PASS lines. Rooted first means one flash; kernel first means root, then flash the same zip again. Step by step, with rollback and the FAQ: [Flash it](#flash-it-lineageos-181-verified-flow).

Listed as the whyred kernel for LineageOS 18.1 in the [official Kali NetHunter kernel list](https://gitlab.com/kalilinux/nethunter/build-scripts/kali-nethunter-kernels/-/blob/main/devices.yml).

Base: `LineageOS/android_kernel_xiaomi_sdm660` @ `lineage-18.1` (Linux 4.4.302)

Project landing page: <https://notatallnic189.github.io/whyred-nethunter-kernel/>

## Verified on real hardware

Two full verification passes on a physical whyred, both flashed from the
official release zips, not from a local build and not on paper:

- Pass 1 (2026-09-11), v1.1.1 zip (sha256
  `4ecfa4152cb2c2ec57d2cb7a449cde1206f4a181ccec8735a76ac384a3915329`):
  flash, root, systemless modules, WireGuard loaded, live string
  `4.4.302-Nethunter-whyred-g2e69f2ae550d-dirty` (the `-dirty` suffix was
  expected on v1.1.x builds).
- Pass 2 (2026-09-12), v1.2 zip (sha256
  `e384b892b8d851734345aabbff8ed580a0264c408361322998aa256098c1376e`):
  same chain with the fixed installer and, on top of it, the full NetHunter
  userland: app + Kali chroot + terminal, all live on the device.

Common to both passes:

- ROM: official LineageOS 18.1, build `lineage_whyred-userdebug 11 RQ3A.211001.001 0853d55ab8`
- TWRP flash: `Magisk detected! Patching kernel so reflashing Magisk is not necessary...` + `Creating kernel helper systemless module...`
- Root: Magisk 30.7, `uid=0` with context `u:r:magisk:s0`, SELinux `Enforcing`
- Systemless helper: `/data/adb/modules/ak3-helper` carries the signed `88XXau.ko` (v1.2 zips ship only this module, WireGuard is built in)
- WireGuard: built into the kernel, `wireguard: WireGuard 1.0.20210606 loaded` shows in `dmesg` at boot

Pass 2 adds the userland proof:

- Kernel live: `4.4.302-Nethunter-whyred-g964fc73178ae`, no `-dirty`, read
  straight from the NetHunter app
- NetHunter app: Root Status `30.7:MAGISKSU`, NetHunter Terminal detected
- Kali chroot: `/data/local/nhsystem/kali-arm64` installed and `Running!`
- Chroot terminal: `root@kali` prompt, `uid=0`, `uname -r` = the clean
  string above, `PRETTY_NAME="Kali GNU/Linux Rolling"`

| TWRP flash v1.2 zip | Kernel string in the app | Chroot Manager |
|---|---|---|
| ![TWRP flash of the v1.2 zip, Magisk detected](docs/img/device/07-twrp-v12-flash.png) | ![NetHunter app system info with the clean v1.2 kernel string](docs/img/device/08-nethunter-app-system-info.png) | ![Kali Chroot Manager running](docs/img/device/09-kali-chroot-manager-running.png) |

| Kali chroot terminal: root, uname, Rolling |
|---|
| ![root@kali terminal with id, uname -r and PRETTY_NAME](docs/img/device/10-kali-terminal-root-uname.png) |

| About phone | Model + Android 11 | Build number |
|---|---|---|
| ![About phone, device name](docs/img/device/01-about-phone-device-name.png) | ![Model Redmi Note 5, Android 11](docs/img/device/02-about-phone-model-android11.png) | ![lineage_whyred build number](docs/img/device/03-about-phone-build-number.png) |

| TWRP install log | Magisk module | TWRP log (alt) |
|---|---|---|
| ![TWRP Magisk detected install log](docs/img/device/05-twrp-magisk-detected.png) | ![AK3 Helper Module in Magisk](docs/img/device/04-magisk-ak3-helper-module.png) | ![TWRP install successful alt shot](docs/img/device/06-twrp-install-success-alt.png) |

Found a bug with this process? The v1.1.0 zip aborted on the first real flash
(`Unable to determine partition`), it was fixed the same day and re-released
as v1.1.1. The device that caught it is the device in the photos.

## What's in the kernel (vs stock LOS defconfig)

| Option | Why NetHunter needs it |
|---|---|
| `CONFIG_USB_CONFIGFS_F_HID=y` | HID gadget for DuckHunter / keystroke injection via OTG |
| `CONFIG_USB_CONFIGFS_F_FS=y` | functionfs for NetHunter USB gadget plumbing |
| `CONFIG_FW_LOADER_USER_HELPER=y` | firmware loading for external WiFi adapters |
| `# CONFIG_ANDROID_PARANOID_NETWORK` not set | chroot/proot tools can bind sockets without AID_INET |
| `CONFIG_MODULES=y` + `CONFIG_MODULE_UNLOAD=y` | out-of-tree module support |
| `CONFIG_WIREGUARD=y` | WireGuard VPN in-kernel, loads at boot (verified via dmesg) |
| `CONFIG_LOCALVERSION="-Nethunter-whyred"` | identifiable via `uname -a` |

## Kernel trade-offs

Some of the config below weakens things on purpose. Better to say which
ones and why than to let a reviewer discover them one by one:

- `CFG80211_CERTIFICATION_ONUS` and `CFG80211_INTERNAL_REGDB` are on:
  the kernel stops deferring to the CRDA regulatory database for channel
  availability. Monitor mode on an external adapter is the point of this
  kernel, and it does not work when the radio is locked to the "world"
  domain. The cost is that the radio can be tuned to channels your region
  does not allow: lab use, your responsibility.
- `ANDROID_PARANOID_NETWORK` is off: chroot tools get sockets without
  AID_INET group binding. That weakens a stock-Android sandbox boundary,
  and it is exactly what NetHunter needs.
- `IKCONFIG_PROC` stays on, so `zcat /proc/config.gz` on the phone shows
  the running config: too useful while tinkering to drop, at the cost of
  a small information surface. `KALLSYMS_ALL` is inherited from the LOS
  base and stays for the same reason.
- `FW_LOADER_USER_HELPER` is on, and on this tree it cannot be on alone:
  it is a hidden symbol that only `FW_LOADER_USER_HELPER_FALLBACK` selects,
  so the fallback path ships with it. A bare `CONFIG_FW_LOADER_USER_HELPER=y`
  line is dropped by Kconfig; `tools/check-defconfig.sh` fails the build
  when a line of the NetHunter defconfig section goes missing that way.
- Inherited debug options (`MAGIC_SYSRQ`, `SCSI_LOGGING`, `MMC_TEST` and
  friends) come from the LOS base defconfig and were left untouched.

None of this is hidden: it is all readable on the device by anyone who
knows where to look.

## External WiFi adapter: rtl8812au monitor mode + injection

`88XXau.ko` (aircrack-ng rtl8812au v5.6.4.2, signed with the kernel build key,
vermagic locked to this kernel) is bundled in the AnyKernel3 zip and installed
systemlessly via an ak3-helper Magisk module. Supports RTL8812AU/8821AU/8814AU
class adapters: monitor mode and packet injection via OTG.

Where this stands: the systemless install of the driver is verified on a real
device (the Magisk photo above). The monitor mode + injection test on an
actual adapter is still pending, because no RTL8812AU-class adapter was on
hand at release time. That is the one NetHunter feature not yet exercised
end to end; everything else in this README was. If you have such an
adapter, the test is written up and waiting in
[#10](https://github.com/notatallnic189/whyred-nethunter-kernel/issues/10).

## WireGuard VPN, built in

The defconfig sets `CONFIG_WIREGUARD=y`: WireGuard 1.0.20210606 is compiled
into the kernel image and loads by itself at boot, before Android even
finishes starting. Verified on device with `dmesg`. Bring your own config and
run `wg-quick up` from the NetHunter chroot or point the Android WireGuard
app at it. No module loading needed.

The v1.0.0 to v1.1.1 zips also carried a signed out-of-tree `wireguard.ko` next
to `88XXau.ko` as a belt and suspenders fallback for ROM trees where the option is
not set. Since the built-in one loads first, starting from v1.2 CI skips packaging
the redundant module when `CONFIG_WIREGUARD=y` is detected in the build config,
so v1.2+ zips ship only `88XXau.ko`.

## Why this instead of the 2020 Team-420 kernel

Team-420 proved NetHunter on whyred was possible, full respect. This project
continues the idea with a modern, pinned pipeline:

| | Team-420 (2020) | this kernel |
|---|---|---|
| Builds | one off manual releases | every push on GitHub Actions, zips as artifacts |
| Source | frozen | patches and config in the open, rebuildable anywhere |
| Modules | unsigned, permissive expectations | signed with the kernel build key, `MODULE_SIG_FORCE` stays on |
| VPN | not available | WireGuard built into the kernel (verified), signed fallback module |
| LOS base | old trees | `lineage-18.1` at a pinned commit, rebaseable |
| Proof | forum screenshots | end to end verification on real hardware, photos in this README |
| Rollback | manual | AnyKernel3, just restore `boot` from your nandroid |

## Screenshots

Listed upstream in the official Kali NetHunter kernels page
(nethunter.kali.org/kernels.html):

![whyred row on the official Kali NetHunter kernels page](docs/img/kali-whyred-row.png)

Every zip is built on GitHub Actions and attached to the release with its
sha256 file:

| [releases](https://github.com/notatallnic189/whyred-nethunter-kernel/releases) | [CI runs](https://github.com/notatallnic189/whyred-nethunter-kernel/actions) |
|---|---|
| ![release assets](docs/img/release-v110.png) | ![green CI runs](docs/img/ci-actions.png) |

Device side proof shots live in the [Verified on real hardware](#verified-on-real-hardware) section above.

## Flash it (LineageOS 18.1, verified flow)

Download: [v1.2 zip](https://github.com/notatallnic189/whyred-nethunter-kernel/releases/download/v1.2/whyred-nethunter-kernel-20260911.zip) +
[sha256](https://github.com/notatallnic189/whyred-nethunter-kernel/releases/download/v1.2/whyred-nethunter-kernel-20260911.zip.sha256).
v1.2 sha256: `e384b892b8d851734345aabbff8ed580a0264c408361322998aa256098c1376e`.
Always verify the hash before flashing. The hash says the zip is the one
that was published; to see what is in it, `python3 tools/inspect-zip.py <zip>`
reads the kernel release baked into the image, the NetHunter options in its
embedded config and whether the module is signed and matches that kernel,
without installing anything.

**Order A, kernel first (this is what the photos above show):**

1. Boot TWRP, take a full nandroid backup (boot + system + data).
2. Flash the zip. The kernel is written and live after reboot, but the
   modules are SKIPPED at this point: Magisk is not in the boot image yet,
   and AnyKernel3 installs systemless modules only when it can see Magisk
   or KernelSU. This is the famous `Skipped!`, see
   [Troubleshooting](#troubleshooting).
3. Boot to system, install the Magisk app, root the CURRENT boot image:
   `dd if=/dev/block/bootdevice/by-name/boot of=/sdcard/nh-boot.img`,
   patch that img in the Magisk app, `fastboot flash boot magisk_patched.img`.
4. Reboot TWRP and flash the SAME zip again. Now you get
   `Magisk detected! ... Creating kernel helper systemless module...` and
   `88XXau.ko` lands in `/data/adb/modules/ak3-helper`
   (systemless, your system partition stays untouched). Since v1.2 the
   zip carries only `88XXau.ko`: WireGuard is built into the kernel and
   the redundant module is skipped by the build.

**Order B, root first (single flash):**

1. Root the stock LOS boot with Magisk first (patch + flash boot).
2. Flash the zip once: Magisk is detected, kernel written, modules
   installed, all in the same pass. No reflash needed.

**Verify after boot:**

One command from the PC, phone on USB (debugging on, su granted to the
shell): `tools/verify-on-device.sh`. It reads the kernel string, the
NetHunter options in the running config, WireGuard, the USB device
controller and the signature and vermagic of the installed `88XXau.ko`.
It loads nothing and writes nothing on the phone. Output of a device on
v1.2, abridged:

```text
[PASS] kernel string starts with 4.4.302-Nethunter-whyred
[PASS] CONFIG_USB_CONFIGFS_F_HID=y: HID gadget for DuckHunter and BadUSB
[PASS] CONFIG_USB_CONFIGFS_F_FS=y: functionfs for the NetHunter USB gadget
[PASS] CONFIG_FW_LOADER_USER_HELPER=y: firmware loading for external WiFi adapters
[PASS] CONFIG_MODULE_SIG_FORCE=y: unsigned modules are rejected
[PASS] WireGuard 1.0.20210606 registered
[PASS] 88XXau.ko carries a module signature
[PASS] vermagic of 88XXau.ko matches the running kernel
22 passed, 0 failed, 0 warnings
```

`--markdown` wraps the report for an issue, `--expect <uname -r>` also
requires an exact kernel release. The same checks by hand:

- `adb shell uname -a` shows `4.4.302-Nethunter-whyred-...`
- `su -c ls /data/adb/modules/ak3-helper/system/lib/modules` shows `88XXau.ko` (the helper module; WireGuard is built-in since v1.2 builds skip the redundant `.ko`)
- NetHunter app > Chroot Manager shows `Running!` for `/data/local/nhsystem/kali-arm64` (photo in the Verified section)
- `su -c dmesg | grep wireguard` shows the built-in WireGuard loading
- With an adapter plugged via OTG: `ip link` shows the new interface,
  monitor mode via `airmon-ng` from the NetHunter chroot

Magisk users do NOT need to reflash Magisk after this kernel: AnyKernel3
detects the Magisk ramdisk and patches the kernel so root survives the flash
(this exact message is in the TWRP photo above).

Then install the NetHunter app + Kali chroot on top of this kernel with the
dedicated guide: [docs/nethunter-app-chroot-guide.md](docs/nethunter-app-chroot-guide.md).

## Troubleshooting

**`Magisk/KernelSU installation not found. Skipped!` and the modules are missing**

Expected behavior, not a bug, and it hits almost everyone because the most
common order is ROM, then kernel, then Magisk. AnyKernel3 installs the
systemless helper only when Magisk or KernelSU is present in the boot image
at flash time. Kernel first, root later means the modules were skipped once.
Fix: flash the same zip again now that Magisk is in. Nothing else to redo,
your kernel and root are untouched by the second pass. From v1.2 the
installer prints an explicit warning explaining this instead of a bare
`Skipped!`.

**Why does `uname -a` show `-dirty` at the end?**

From v1.0.0 to v1.1.1 the CI applied the NetHunter defconfig and patches
on top of the LineageOS tree without committing them, and
`scripts/setlocalversion` marked that state with `-dirty`. It was expected
and harmless: it actually proved you were running the CI overlay build and
not the stock LOS kernel. Since v1.2 the CI commits the overlay during the
build with a fixed date, so the version string comes out clean and
reproducible: `4.4.302-Nethunter-whyred-g964fc73178ae`, no `-dirty`
(verified on device, see the Verified section).

**How do I confirm I am really on this kernel?**

Fastest three checks: `uname -a` (full kernel string), the AK3 Helper Module
entry in the Magisk app (shows the same string, see photo above), and
`cat /proc/version`. If `uname` does not start with
`4.4.302-Nethunter-whyred` you are still on another kernel.

## Rollback

Restore the `boot` partition from your TWRP nandroid (or fastboot flash the
stock/LOS boot.img you backed up). The ak3-helper module removes itself when
the kernel changes.

## Build it yourself

GitHub Actions builds every push: grab the zip from the Actions artifacts or
from the Releases page. Prefer local? Run `./build.sh` on any x86_64 Linux box
with git, zip, python3 and the usual build tools installed. Every dependency the script
pulls (kernel tree, both toolchains, driver, WireGuard, AnyKernel3) is pinned
to an exact commit, so the same repo state always builds the same sources, and
reruns reuse the local clones instead of re-downloading them. The overlay
commit uses a fixed date, so version strings come out clean too. Two checks
run on their own: `tools/check-defconfig.sh` right after the defconfig step
fails the build when Kconfig drops one of the NetHunter settings, and the
last step reads the packaged zip back (`tools/inspect-zip.py`), the config
embedded in the kernel and the module next to it. Found a
security problem? [SECURITY.md](SECURITY.md) says where to report it.

## FAQ

**Does the internal WiFi support monitor mode or injection?**
No. The WCN3980 cannot do either on any ROM or kernel, it is a firmware and
driver limitation. Wireless attacks need an external RTL8812AU class adapter
over OTG.

**Does it work on MIUI or Android 13/14 ROMs?**
It targets LOS 18.1-class ROMs with the 4.4 kernel. 4.19 based A13/A14 ROMs
need a different kernel tree, do NOT flash this on those.

**Is root required?**
Yes, Magisk (or KernelSU). Root is what carries the systemless modules. With
Magisk already in, flashing this kernel does not displace it.

**DuckHunter supported?**
Yes. The HID gadget exposes `/dev/hidg0` for keystroke injection.

**NetHunter app and chroot on a custom kernel?**
Yes, and you must NOT flash any NetHunter zip that contains a kernel. The
safe, verified procedure is in
[docs/nethunter-app-chroot-guide.md](docs/nethunter-app-chroot-guide.md).

## Roadmap

In order, and without dates:

- **v1.3**: the pinned-source rebuild of 2026-11-25, with the firmware
  user-helper regression fixed and this verification script in the repo.
  Ships after a device pass on the release zip, like every release
  ([#9](https://github.com/notatallnic189/whyred-nethunter-kernel/issues/9)).
- **A real adapter on monitor mode and injection**: the one claim in this
  README without a hardware pass behind it
  ([#10](https://github.com/notatallnic189/whyred-nethunter-kernel/issues/10)).
- **More external adapters**: `rtl8188eus`, `rtl8821cu` and `rtl8188gu` as
  additional signed modules in the zip. `CONFIG_MAC80211` is off in this
  kernel, so mac80211-based drivers would need it as a module first
  ([#11](https://github.com/notatallnic189/whyred-nethunter-kernel/issues/11)).

## Known limitations (whyred hardware)

- Internal WCN3980 WiFi cannot do monitor mode or injection (driver/firmware
  limitation), external adapter required for wireless attacks.
- Monitor mode + injection on a real external adapter not yet exercised end
  to end (driver installed and verified systemless, adapter test pending).
- Kernel base is the LOS 18.1 (Android 11) era; do NOT flash this on 4.19-based
  ROMs (A13+/dynamic-partition builds).

## Changelog

**v1.2 (2026-09-11)**
- Installer explains the module skip: when no Magisk/KernelSU is in the
  boot image, it now prints that the modules will NOT be installed, that
  this is expected kernel-first, and to root then reflash the same zip,
  instead of AK3's bare `Skipped!`.
- Clean version strings: the CI commits its overlay with fixed dates, so
  the kernel reports `4.4.302-Nethunter-whyred-g964fc73178ae`
  with no `-dirty` suffix (also fixed in the helper module version).
- Leaner zip: `wireguard.ko` is not built nor packed when the kernel
  already has WireGuard built-in (`CONFIG_WIREGUARD=y`); only the signed
  `88XXau.ko` ships.
- CI-validated on the tagged commit (zip sha256 `e384b892b8d8...`).
- Verified on the device: flashed with Magisk present, clean string confirmed by `uname` and by the NetHunter app, NetHunter app + Kali chroot installed and running (photos in the Verified section).

**v1.1.1 (2026-09-10)**
- Fix: `Unable to determine partition. Aborting...` on real hardware. BLOCK
  was assigned after `tools/ak3-core.sh` was sourced, so `setup_ak` ran
  before the boot device was known. Found by the first real flash, fixed
  same day (`0a37c4481fb4`), verified end to end on device (see the
  Verified section).

**v1.1.0 (2026-09-09)**
- New: signed WireGuard module (`wireguard.ko`, wireguard-linux-compat) bundled
  in the AnyKernel3 zip and installed systemlessly next to `88XXau.ko`.

**v1.0.0 (2026-09-01)**
- Initial release: NetHunter defconfig (HID gadget, functionfs, user-helper
  firmware loading, no paranoid networking), signed rtl8812au module,
  AnyKernel3 packaging, CI builds on every push.

## Responsible use

For learning and lab work on equipment you own or are authorized to test. Do
not use it against systems you do not have permission to touch.

## Credits

- LineageOS and the sdm660 kernel maintainers
- theradcolor and Team-420, who proved NetHunter on whyred was possible
- osm0sis for AnyKernel3
- aircrack-ng for the rtl8812au driver
- the Kali NetHunter team

## License

Repo tooling: MIT (see LICENSE). Kernel sources, AnyKernel3 and the rtl8812au
driver keep their own licenses (GPLv2 family).

---

If this kernel rescued a whyred from your drawer, a star helps other owners
find it.
