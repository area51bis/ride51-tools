# scripts/ride51-tools/jgmod.sh - JGMOD 0.99, Guan Foo Wah's MOD, S3M, XM,
# IT and UMX player for Allegro 4 (its "guestware" licence: free to use,
# change and give away). Only its source is published (archived by
# ArtificialRaccoon/JGMOD); this recipe builds it on RIDE51's Allegro with
# RIDE51's DJGPP and with Open Watcom, for any 386, with one fix of ours
# (patches/jgmod-calloc-zero.patch: its empty samples are a byte, since
# Open Watcom's calloc of nothing gives NULL).
#
# Four libraries, each optimized and with DWARF for the debugger (no
# optimization), which names its source /ride51-tools/jgmod/... (where it is
# built here), read by the IDE as where the tool is installed:
#   - DJGPP: libjgmod.a and libjgmodd.a;
#   - Open Watcom: jgmod.lib and jgmodd.lib (-3s -s, as Allegro's).
#
# Needs RIDE51's DJGPP and Allegro archives built first (build.sh djgpp
# allegro), taken from OUT and checked against the catalog's digests.
#
# The tool's root: include/jgmod.h, lib/, src/ and the licence (its
# readme).
TOOL=jgmod
VERSION=0.99
REVISION=1   # 0.99 was DJGPP's alone
KIND=dos     # DOS code: one archive for every host
export SOURCE_DATE_EPOCH=1041292800   # 2002-12-31, JGMOD 0.99
ALLEGRO_ARCHIVE=allegro-4.2.2-1-dos.tar.xz
ALLEGRO_SHA256=9dc8d68cf932d17c3c29016823a3af5bd9f23eb445e886c63223a5f23f8bcdd6
need build-base
use "$DJGPP_ARCHIVE" "$DJGPP_SHA256" /djgpp
use "$ALLEGRO_ARCHIVE" "$ALLEGRO_SHA256" /allegro
use_watcom
fetch "https://github.com/ArtificialRaccoon/JGMOD/archive/4e70342c8ef2a96741853c1b40f546701f1f2b67.tar.gz" \
    0c59c7e4d010026b6c08d62c8e5a922f1e2acc31fe8c94c7e7c5f28d00aa3f47 jgmod.tgz
tar -xzf "$WORK/jgmod.tgz" -C "$WORK"
SRC=/ride51-tools/jgmod
mkdir -p /ride51-tools
mv "$WORK/JGMOD-4e70342c8ef2a96741853c1b40f546701f1f2b67" "$SRC"
patch_source "$SRC" jgmod-calloc-zero.patch
export PATH="/djgpp/bin:$PATH"
cd "$SRC/src"
# its makefile copies with DOS's commands: the objects of makefile.lst compiled here
OBJECTS="file_io load_mod load_s3m load_xm load_it load_jgm save_jgm mod player player2 player3 player4"
djgpp_lib() {   # NAME FLAGS...
    name=$1
    shift
    mkdir -p "$WORK/$name"
    for o in $OBJECTS; do
        i586-pc-msdosdjgpp-gcc -march=i386 -fgnu89-inline -Wall -Wno-unused \
            -I/allegro/include "$@" -c "$SRC/src/$o.c" -o "$WORK/$name/$o.o"
    done
    (cd "$WORK/$name" && i586-pc-msdosdjgpp-ar Drcs "$STAGE/lib/lib$name.a" \
        $(for o in $OBJECTS; do echo "$o.o"; done))
}
watcom_lib() {   # NAME FLAGS...
    name=$1
    shift
    mkdir -p "$WORK/w$name"
    for o in $OBJECTS; do
        wcc386 -zq -zld -fr=nul -bt=dos -3s -s -w1 -I/allegro/include "$@" \
            -fo="$WORK/w$name/$o.obj" "$SRC/src/$o.c"
        echo "+$o.obj" >> "$WORK/w$name/objects.lbc"
    done
    wlib_create "$STAGE/lib/$name.lib" "$WORK/w$name"
}
mkdir -p "$STAGE/include" "$STAGE/lib" "$STAGE/src"
djgpp_lib jgmod -O2 -ffast-math -fomit-frame-pointer
djgpp_lib jgmodd -g -O0
watcom_lib jgmod -ox
watcom_lib jgmodd -d2 -hd -od
cp jgmod.h "$STAGE/include/"
cp ./*.c ./*.h "$STAGE/src/"
cp "$SRC/readme.txt" "$STAGE/readme.txt"
cp "$SRC/README.md" "$STAGE/README.md"
pack
