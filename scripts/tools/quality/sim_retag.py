#!/usr/bin/env python3
"""Retag every Mach-O arm64 object inside a static archive from platform iOS (2)
to iOS Simulator (7) by rewriting LC_BUILD_VERSION in place. No sizes change,
so the archive symbol table stays valid.
usage: retag_sim.py in.a out.a
"""
import struct, sys, shutil
src, dst = sys.argv[1], sys.argv[2]
shutil.copyfile(src, dst)
LC_BUILD_VERSION = 0x32
LC_VERSION_MIN_IPHONEOS = 0x25
patched = skipped = oldstyle = 0
with open(dst, 'r+b') as f:
    assert f.read(8) == b'!<arch>\n'
    while True:
        pos = f.tell()
        hdr = f.read(60)
        if len(hdr) < 60:
            break
        name = hdr[:16].decode().strip()
        size = int(hdr[48:58].decode().strip())
        assert hdr[58:60] == b'`\n', (pos, hdr)
        body = pos + 60
        off = body
        if name.startswith('#1/'):
            off += int(name[3:])
        f.seek(off)
        mh = f.read(32)
        if len(mh) == 32 and struct.unpack('<I', mh[:4])[0] == 0xfeedfacf:
            ncmds, sizeofcmds = struct.unpack('<II', mh[16:24])
            cmds_off = off + 32
            cur = cmds_off
            done = False
            for _ in range(ncmds):
                f.seek(cur)
                cmd, cmdsize = struct.unpack('<II', f.read(8))
                if cmd == LC_BUILD_VERSION:
                    platform, = struct.unpack('<I', f.read(4))
                    if platform == 2:
                        f.seek(cur + 8)
                        f.write(struct.pack('<I', 7))
                        patched += 1
                    done = True
                elif cmd == LC_VERSION_MIN_IPHONEOS:
                    oldstyle += 1
                cur += cmdsize
            if not done:
                skipped += 1
        else:
            skipped += 1
        f.seek(body + size + (size & 1))
print(f'patched={patched} skipped(no LC_BUILD_VERSION / not Mach-O)={skipped} old-style LC_VERSION_MIN={oldstyle}')
