# scripts/ride51-tools/mikmod.sh - libmikmod 3.3.13, the module player
# library (MOD, S3M, XM, IT and more; LGPL 2 or later), for DJGPP and Open
# Watcom: its own DOS port (Sound Blaster, Gravis Ultrasound, Windows Sound
# System; dos/Makefile.dj and dos/Makefile.wat), for any 386, with one fix
# of ours for Open Watcom (patches/mikmod-watcom-irq-stack.patch: the mixing
# its interrupt handlers start runs on a stack of the program's own, as
# DJGPP's build does; on DOS/4GW's own it stopped with a stack fault).
#
# Four libraries, each optimized and as a debugging build with DWARF (the
# debugger steps into its lines, which its DWARF names
# /ride51-tools/mikmod/src/..., where it is built here: read by the IDE as
# the tool's src/):
#   - DJGPP: libmikmod.a and libmikmodd.a (Makefile.dj, -march=i386);
#   - Open Watcom, for DOS/4GW and PMODE/W: mikmod.lib and mikmodd.lib
#     (Makefile.wat's objects and flags, for a 386 with or without its 387:
#     -3s -fp3 -fpi for its -5s -fp5 -fpi87; no stack checks, -s, which its
#     -oeatxh gives and its interrupt handlers need, the debugging build too;
#     the IDE builds a program that uses it with the stack's convention too).
#
# Needs RIDE51's DJGPP archive built first (build.sh djgpp), taken from
# OUT and checked against the catalog's digest.
#
# The tool's root: include/mikmod.h, lib/, src/ (its source, as the
# library's DWARF names it) and the licence.
TOOL=mikmod
VERSION=3.3.13
REVISION=1   # 3.3.13 was DJGPP's alone (and its DWARF named its sources without src/)
KIND=dos     # DOS code: one archive for every host
export SOURCE_DATE_EPOCH=1735689600   # 2025-01-01, libmikmod 3.3.13
need build-base make
use "$DJGPP_ARCHIVE" "$DJGPP_SHA256" /djgpp
use_watcom
fetch "https://sourceforge.net/projects/mikmod/files/libmikmod/3.3.13/libmikmod-3.3.13.tar.gz/download" \
    9fc1799f7ea6a95c7c5882de98be85fc7d20ba0a4a6fcacae11c8c6b382bb207 mikmod.tgz
tar -xzf "$WORK/mikmod.tgz" -C "$WORK"
SRC=/ride51-tools/mikmod/src
mkdir -p /ride51-tools/mikmod
mv "$WORK/libmikmod-3.3.13" "$SRC"
patch_source "$SRC" mikmod-watcom-irq-stack.patch
export PATH="/djgpp/bin:$PATH"
CC="i586-pc-msdosdjgpp-gcc -march=i386"
mkdir -p "$STAGE/include" "$STAGE/lib"
cd "$SRC/dos"
for debug in 0 1; do
    make -f Makefile.dj clean > /dev/null
    make -f Makefile.dj CROSS=i586-pc-msdosdjgpp CC="$CC" DEBUG=$debug -j"$(nproc)" \
        > "$WORK/build.log" 2>&1 ||
        { cp "$WORK/build.log" "$OUT/mikmod-build.log"; tail -60 "$WORK/build.log"; exit 1; }
    rearchive "$SRC/dos/libmikmod.a" "$STAGE/lib/libmikmod$([ $debug = 1 ] && echo d).a"
done
make -f Makefile.dj clean > /dev/null
# Open Watcom: Makefile.wat's objects (it is wmake's), each found in the folders it names
OBJECTS=$(sed -n '/^OBJ=/,/virtch_common/p' Makefile.wat | tr -d '&\\' | sed 's/^OBJ=//')
watcom_lib() {   # NAME FLAGS...
    name=$1
    shift
    mkdir -p "$WORK/$name"
    for o in $OBJECTS; do
        o=${o%.obj}
        for dir in drivers drivers/dos loaders depackers mmio playercode posix; do
            if [ -f "$SRC/$dir/$o.c" ]; then
                wcc386 -zq -zld -fr=nul -bt=dos -mf -3s -s -fp3 -fpi -w4 -ei -zp8 -wcd=303 \
                    -DMIKMOD_BUILD -DHAVE_CONFIG_H -DMIKMOD_STATIC=1 -I. -I../drivers/dos \
                    -I../include "$@" -fo="$WORK/$name/$o.obj" "$SRC/$dir/$o.c" \
                    >> "$WORK/build.log" 2>&1 ||
                    { cp "$WORK/build.log" "$OUT/mikmod-build.log"; exit 1; }
                break
            fi
        done
        echo "+$o.obj" >> "$WORK/$name/objects.lbc"
    done
    wlib_create "$STAGE/lib/$name.lib" "$WORK/$name"
}
watcom_lib mikmod -oeatxh
watcom_lib mikmodd -d2 -hd -od
cp "$SRC/include/mikmod.h" "$STAGE/include/"
mkdir -p "$STAGE/src"
(cd "$SRC" && cp -R dos drivers loaders depackers mmio playercode posix include "$STAGE/src/")
rm -f "$STAGE"/src/dos/*.a "$STAGE"/src/dos/out/*.o
cp "$SRC/COPYING.LIB" "$STAGE/COPYING.LIB"
cp "$SRC/README" "$STAGE/README"
pack
