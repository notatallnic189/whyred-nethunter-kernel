#!/usr/bin/env python3
"""Inspect a whyred NetHunter kernel zip before flashing it. Nothing is
installed and nothing is written: the zip is read in memory.

Shows the kernel release baked into the kernel image, the NetHunter
options in the config embedded in that image, and for every module in
the zip its vermagic against that release and whether it carries a
signature. The same reading found the firmware user-helper missing from
the 2026-11-25 build, which the intermediate .config of that run did not
show on its own.

usage: inspect-zip.py <whyred-nethunter-kernel-*.zip> [--defconfig <file>]

  --defconfig FILE   also compare the settings below the "NetHunter additions"
                     marker of FILE with the embedded config, line by line,
                     the way tools/check-defconfig.sh does during the build

Exit status 1 when something is missing or does not match.
"""
import argparse
import re
import sys
import zipfile
import zlib

MARKER = "NetHunter additions"

# Printed for every zip: what this kernel is supposed to carry. Values come
# from the embedded config, so an older release shows its own (v1.2 has
# MODULE_FORCE_UNLOAD=y, later builds do not).
SHOWN = [
    "CONFIG_LOCALVERSION",
    "CONFIG_ANDROID_PARANOID_NETWORK",
    "CONFIG_FW_LOADER_USER_HELPER",
    "CONFIG_FW_LOADER_USER_HELPER_FALLBACK",
    "CONFIG_USB_CONFIGFS",
    "CONFIG_USB_CONFIGFS_F_HID",
    "CONFIG_USB_CONFIGFS_F_FS",
    "CONFIG_MODULES",
    "CONFIG_MODULE_UNLOAD",
    "CONFIG_MODULE_FORCE_UNLOAD",
    "CONFIG_MODULE_SIG_FORCE",
    "CONFIG_WIREGUARD",
    "CONFIG_MAC80211",
]

SIG_MAGIC = b"~Module signature appended~\n"

PASS, FAIL, INFO = "PASS", "FAIL", "INFO"
counts = {PASS: 0, FAIL: 0}


def say(kind, text):
    counts[kind] = counts.get(kind, 0) + 1
    print("[%s] %s" % (kind, text))


def parse_config(text):
    cfg = {}
    for line in text.splitlines():
        m = re.match(r"(CONFIG_[A-Z0-9_]+)=(.*)", line)
        if m:
            cfg[m.group(1)] = m.group(2)
            continue
        m = re.match(r"# (CONFIG_[A-Z0-9_]+) is not set", line)
        if m:
            cfg[m.group(1)] = "<not set>"
    return cfg


def gunzip_first_member(data):
    # wbits=31: gzip wrapper only; stops at the end of the first member, so
    # the dtbs appended after the kernel image are ignored
    return zlib.decompressobj(wbits=31).decompress(data)


def embedded_config_text(image):
    start = image.find(b"IKCFG_ST")
    end = image.find(b"IKCFG_ED", start)
    if start < 0 or end < 0:
        return None
    return zlib.decompress(image[start + 8:end], wbits=31).decode()


def main():
    ap = argparse.ArgumentParser(description="Inspect a whyred NetHunter kernel zip before flashing it.")
    ap.add_argument("zip", help="the AnyKernel3 zip")
    ap.add_argument("--defconfig", help="defconfig whose settings below the marker must be in the embedded config")
    args = ap.parse_args()

    try:
        archive = zipfile.ZipFile(args.zip)
    except (OSError, zipfile.BadZipFile) as e:
        say(FAIL, "cannot read %s as a zip: %s" % (args.zip, e))
        return 1
    with archive as z:
        names = z.namelist()
        images = [n for n in names if "/" not in n and n.startswith("Image")]
        modules = [n for n in names if n.endswith(".ko")]
        if not images:
            say(FAIL, "no kernel image at the top level of the zip")
            return 1
        image_name = images[0]
        raw = z.read(image_name)
        try:
            image = gunzip_first_member(raw)
        except zlib.error as e:
            say(FAIL, "%s is not a gzip image: %s" % (image_name, e))
            return 1

        m = re.search(rb"Linux version [^\x00\n]+", image)
        banner = m.group(0).decode(errors="replace") if m else ""
        release = banner.split()[2] if banner else ""
        say(INFO, "zip     : %s" % args.zip)
        say(INFO, "image   : %s, %d bytes" % (image_name, len(raw)))
        say(INFO, "kernel  : %s" % (release or "no Linux banner found in the image"))
        if "anykernel.sh" in names:
            for line in z.read("anykernel.sh").decode(errors="replace").splitlines():
                if re.match(r"(kernel\.string|device\.name\d+)=", line):
                    say(INFO, "ak3     : %s" % line.strip())

        cfg_text = embedded_config_text(image)
        if cfg_text is None:
            say(FAIL, "no config embedded in the image (CONFIG_IKCONFIG off)")
        else:
            cfg = parse_config(cfg_text)
            say(INFO, "config  : %d symbols embedded (IKCONFIG)" % len(cfg))
            for sym in SHOWN:
                say(INFO, "  %-40s %s" % (sym, cfg.get(sym, "<absent>")))

        ok_modules = True
        for name in modules:
            blob = z.read(name)
            say(INFO, "module  : %s, %d bytes" % (name, len(blob)))
            if not release:
                continue
            vm = re.search(rb"(?:^|\x00)vermagic=([^\x00]+)", blob)
            vermagic = vm.group(1).decode(errors="replace") if vm else ""
            if vermagic.split(" ")[0] == release:
                say(PASS, "%s vermagic matches the kernel in the zip" % name)
            else:
                ok_modules = False
                say(FAIL, "%s vermagic is '%s', the kernel in the zip is %s" % (name, vermagic or "missing", release))
            if blob.endswith(SIG_MAGIC):
                say(PASS, "%s carries a module signature (%d bytes)" % (name, int.from_bytes(blob[-32:-28], "big")))
            else:
                ok_modules = False
                say(FAIL, "%s is unsigned, a kernel with MODULE_SIG_FORCE rejects it" % name)
        if not modules:
            say(INFO, "modules : none in the zip")

    if args.defconfig:
        if cfg_text is None:
            say(FAIL, "cannot compare: no embedded config")
        else:
            try:
                with open(args.defconfig, encoding="utf-8", errors="replace") as f:
                    lines = f.read().replace("\r", "").splitlines()
            except OSError as e:
                say(FAIL, "cannot read the defconfig: %s" % e)
                return 1
            try:
                start = next(i for i, l in enumerate(lines) if MARKER in l)
            except StopIteration:
                say(FAIL, "marker '%s' not found in %s" % (MARKER, args.defconfig))
                return 1
            embedded = cfg_text.replace("\r", "").splitlines()
            checked = 0
            for line in lines[start + 1:]:
                if not line or (line.startswith("#") and not line.startswith("# CONFIG_")):
                    continue
                checked += 1
                if line in embedded:
                    say(PASS, "%s" % line)
                else:
                    sym = line[2:] if line.startswith("# ") else line
                    sym = re.match(r"CONFIG_[A-Z0-9_]+", sym).group(0)
                    got = next((l for l in embedded if l.startswith(sym + "=") or l == "# %s is not set" % sym), None)
                    say(FAIL, "%s   (embedded config has: %s)" % (line, got or "nothing, the symbol is absent"))
            if checked == 0:
                say(FAIL, "no settings below '%s' in %s" % (MARKER, args.defconfig))

    print("%d passed, %d failed" % (counts[PASS], counts[FAIL]))
    return 1 if counts[FAIL] else 0


if __name__ == "__main__":
    sys.exit(main())
