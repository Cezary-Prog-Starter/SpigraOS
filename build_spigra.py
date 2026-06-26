#!/usr/bin/env python3
"""
build_spigra.py  -  SpigraOS v3.0 Builder
==========================================
Assembles boot.asm + kernel.asm with NASM,
builds bootable ISO and disk images (pure Python, no mkisofs needed).

Usage:
  python build_spigra.py          -> builds SpigraOS.iso
  python build_spigra.py --run    -> builds and launches in QEMU
  python build_spigra.py --clean  -> deletes build/ folder
"""

import argparse
import os
import shutil
import struct
import subprocess
import sys

BUILD_DIR      = "build"
ISO_NAME       = "SpigraOS.iso"
BOOT_ASM       = "boot.asm"
KERNEL_ASM     = "kernel.asm"
BOOT_BIN       = os.path.join(BUILD_DIR, "boot.bin")
KERNEL_BIN     = os.path.join(BUILD_DIR, "kernel.bin")
DISK_IMG       = os.path.join(BUILD_DIR, "disk.img")

BOOT_SECTORS   = 1
KERNEL_SECTORS = 2016   # ~1 MB — plenty for future growth
SECTOR_SIZE    = 512
DISK_SECTORS   = BOOT_SECTORS + KERNEL_SECTORS

# ── Helpers ───────────────────────────────────────────────

try:
    from colorama import Fore, Style, init as cinit
    cinit(autoreset=True)
    def ok(m):  print(Fore.GREEN  + "[OK]  " + Style.RESET_ALL + m)
    def err(m): print(Fore.RED    + "[ERR] " + Style.RESET_ALL + m)
    def inf(m): print(Fore.CYAN   + "[--]  " + Style.RESET_ALL + m)
    def hdr(m): print(Fore.YELLOW + "\n=== " + m + " ===" + Style.RESET_ALL)
except ImportError:
    def ok(m):  print("[OK]  " + m)
    def err(m): print("[ERR] " + m)
    def inf(m): print("[--]  " + m)
    def hdr(m): print("\n=== " + m + " ===")

def die(msg):
    err(msg)
    sys.exit(1)

def run(cmd, desc):
    inf(desc)
    r = subprocess.run(cmd, capture_output=True, text=True)
    if r.returncode != 0:
        err(desc + " FAILED")
        if r.stdout: print(r.stdout)
        if r.stderr: print(r.stderr)
        sys.exit(1)
    ok(desc)

# ── ISO builder (pure Python, El Torito) ──────────────────
ISO_SECTOR = 2048

def pad(data, sector_size=ISO_SECTOR):
    r = len(data) % sector_size
    if r: data += b'\x00' * (sector_size - r)
    return data

def both16(n):
    return struct.pack('<H', n) + struct.pack('>H', n)

def both32(n):
    return struct.pack('<I', n) + struct.pack('>I', n)

def iso_date(s='0000000000000000'):
    return b'0000000000000000\x00'

def short_date():
    return b'\x00' * 7

def padstr(s, n, pad=b' '):
    b = s.encode('ascii')
    return b[:n].ljust(n, pad)

def dir_record(name, extent, size, flags=0x02):
    name_b = b'\x00' if name == '.' else b'\x01' if name == '..' else name.encode('ascii')
    name_len = len(name_b)
    rec_len = 33 + name_len
    if rec_len % 2: rec_len += 1
    r  = struct.pack('B', rec_len)
    r += struct.pack('B', 0)
    r += both32(extent)
    r += both32(size)
    r += short_date()
    r += struct.pack('B', flags)
    r += struct.pack('B', 0)
    r += struct.pack('B', 0)
    r += both16(1)
    r += struct.pack('B', name_len)
    r += name_b
    if rec_len > 33 + name_len:
        r += b'\x00'
    return r

def build_iso(disk_img_path, out_path):
    """
    ISO layout:
      LBA 0-15  : system area
      LBA 16    : PVD
      LBA 17    : El Torito Boot Record VD
      LBA 18    : VD Set Terminator
      LBA 19    : El Torito Boot Catalog
      LBA 20    : Boot sector (512 bytes, padded to 2048)
      LBA 21+   : Kernel binary (padded to 2048-byte boundary)
      LBA N     : Root directory
    The boot sector and kernel are stored as SEPARATE ISO sectors so
    the bootloader can read the kernel with aligned INT 13h LBA reads.
    """
    inf("Building ISO (El Torito, aligned sectors)...")
    with open(disk_img_path, 'rb') as f:
        disk_img = f.read()

    # Split disk image into boot sector + kernel
    boot_sector = disk_img[:512]
    kernel_data = disk_img[512:]

    SEC_PVD        = 16
    SEC_ELTORITO   = 17
    SEC_VDST       = 18
    SEC_CATALOG    = 19
    SEC_BOOT_SEC   = 20   # boot sector at this ISO LBA
    SEC_KERNEL     = 21   # kernel starts here

    kernel_iso_sectors = (len(kernel_data) + ISO_SECTOR - 1) // ISO_SECTOR
    SEC_ROOT_DIR = SEC_KERNEL + kernel_iso_sectors
    total_sectors = SEC_ROOT_DIR + 1

    # Root directory
    dot    = dir_record('.', SEC_ROOT_DIR, ISO_SECTOR, flags=0x02)
    dotdot = dir_record('..', SEC_ROOT_DIR, ISO_SECTOR, flags=0x02)
    root_dir_data = pad(dot + dotdot)

    # PVD
    pvd = bytearray(ISO_SECTOR)
    pvd[0]=0x01; pvd[1:6]=b'CD001'; pvd[6]=0x01
    pvd[8:40]=padstr('SPIGRAOS',32); pvd[40:72]=padstr('SPIGRAOS',32)
    struct.pack_into('<I',pvd,80,total_sectors)
    struct.pack_into('>I',pvd,84,total_sectors)
    pvd[120:122]=struct.pack('<H',1); pvd[122:124]=struct.pack('>H',1)
    pvd[124:126]=struct.pack('<H',1); pvd[126:128]=struct.pack('>H',1)
    pvd[128:130]=struct.pack('<H',ISO_SECTOR); pvd[130:132]=struct.pack('>H',ISO_SECTOR)
    struct.pack_into('<I',pvd,132,10); struct.pack_into('>I',pvd,136,10)
    root_rec = dir_record('.', SEC_ROOT_DIR, ISO_SECTOR, flags=0x02)
    pvd[156:156+34]=root_rec[:34]; pvd[879]=0x01

    # El Torito Boot Record VD
    elvd = bytearray(ISO_SECTOR)
    elvd[0]=0x00; elvd[1:6]=b'CD001'; elvd[6]=0x01
    eti = b'EL TORITO SPECIFICATION'
    elvd[7:7+len(eti)]=eti
    struct.pack_into('<I',elvd,71,SEC_CATALOG)

    # VD Set Terminator
    vdst = bytearray(ISO_SECTOR)
    vdst[0]=0xFF; vdst[1:6]=b'CD001'; vdst[6]=0x01

    # Boot Catalog
    catalog = bytearray(ISO_SECTOR)
    val = bytearray(32)
    val[0]=0x01; val[1]=0x00; val[30]=0x55; val[31]=0xAA
    s=0
    for i in range(0,32,2): s+=struct.unpack_from('<H',val,i)[0]
    chk=(0x10000-s)&0xFFFF
    struct.pack_into('<H',val,28,chk)
    catalog[0:32]=val
    ent=bytearray(32)
    ent[0]=0x88; ent[1]=0x00  # bootable, no emulation
    struct.pack_into('<H',ent,2,0x0000)  # load segment = default (0x07C0)
    ent[4]=0x00; ent[5]=0x00
    struct.pack_into('<H',ent,6,1)       # load 1×512 bytes (just the boot sector)
    struct.pack_into('<I',ent,8,SEC_BOOT_SEC)
    catalog[32:64]=ent

    # Assemble
    iso = bytearray()
    iso += b'\x00' * (16 * ISO_SECTOR)
    iso += bytes(pvd)
    iso += bytes(elvd)
    iso += bytes(vdst)
    iso += bytes(catalog)
    iso += pad(boot_sector)           # LBA 20: just the 512-byte boot sector
    iso += pad(kernel_data)           # LBA 21+: kernel
    iso += bytes(root_dir_data)

    total = len(iso) // ISO_SECTOR
    struct.pack_into('<I',iso,SEC_PVD*ISO_SECTOR+80,total)
    struct.pack_into('>I',iso,SEC_PVD*ISO_SECTOR+84,total)

    with open(out_path,'wb') as f:
        f.write(iso)
    ok(f"ISO written: {out_path}  ({len(iso)//1024} KB, {total} sectors)")
    ok(f"  Boot sector at LBA {SEC_BOOT_SEC}, kernel at LBA {SEC_KERNEL}")


# ── Build steps ───────────────────────────────────────────

def step_prepare():
    hdr("Preparing")
    if shutil.which("nasm") is None:
        die("NASM not found on PATH. Install it from https://nasm.us")
    ok("NASM found")
    os.makedirs(BUILD_DIR, exist_ok=True)

def step_assemble(src_file, out, name):
    hdr(f"Assembling {name}")
    run(["nasm", "-f", "bin", src_file, "-o", out], f"nasm {src_file}")
    size = os.path.getsize(out)
    ok(f"{name} OK ({size} bytes)")


def step_build_disk():
    hdr("Building disk image")
    with open(BOOT_BIN, 'rb') as f:
        boot = f.read()
    with open(KERNEL_BIN, 'rb') as f:
        kernel = f.read()
    kernel = kernel.ljust(KERNEL_SECTORS * SECTOR_SIZE, b'\x00')
    disk = boot + kernel
    # Pad to exact size
    disk = disk[:DISK_SECTORS * SECTOR_SIZE].ljust(DISK_SECTORS * SECTOR_SIZE, b'\x00')
    with open(DISK_IMG, 'wb') as f:
        f.write(disk)
    ok(f"disk.img: {len(disk)} bytes ({DISK_SECTORS} sectors)")

def step_build_iso():
    hdr("Building ISO")
    build_iso(DISK_IMG, ISO_NAME)

def step_run_qemu():
    hdr("Launching QEMU")
    qemu_win = r"C:\Program Files\qemu\qemu-system-i386.exe"
    if shutil.which("qemu-system-i386"):
        q = "qemu-system-i386"
    elif os.path.exists(qemu_win):
        q = qemu_win
    else:
        err("qemu-system-i386 not found. Install QEMU to use --run.")
        return
    inf(f"Booting: {ISO_NAME}")
    subprocess.run([
        q,
        "-cdrom", ISO_NAME,
        "-m", "64",
        "-vga", "std",
        "-boot", "d",
    ])

def step_clean():
    hdr("Cleaning")
    if os.path.isdir(BUILD_DIR):
        shutil.rmtree(BUILD_DIR)
        ok(f"Removed {BUILD_DIR}/")
    for f in [ISO_NAME]:
        if os.path.isfile(f):
            os.remove(f)
            ok(f"Removed {f}")

# ── Main ──────────────────────────────────────────────────

def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--run", action="store_true", help="Run OS in QEMU")
    ap.add_argument("--clean", action="store_true", help="Clean build files")
    args = ap.parse_args()

    if args.clean:
        step_clean()
        return

    for src in [BOOT_ASM, KERNEL_ASM]:
        if not os.path.isfile(src):
            die(f"Missing source file: {src}")

    step_prepare()
    step_assemble(BOOT_ASM, BOOT_BIN, "bootloader")
    step_assemble(KERNEL_ASM, KERNEL_BIN, "kernel")
    step_build_disk()
    step_build_iso()

    if args.run:
        step_run_qemu()

if __name__ == "__main__":
    main()
