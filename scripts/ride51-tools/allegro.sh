# scripts/ride51-tools/allegro.sh - Allegro 4.2.2, the game programming
# library, for DJGPP and Open Watcom (giftware licence). Its authors
# publish only its source; this recipe builds allegro-4.2.2-xc (msikma's
# fork of 4.2.2 for cross compiling with a modern DJGPP, as the DOS games
# made today use it) with RIDE51's own DJGPP and with the Open Watcom the
# catalog offers, so the library is made by the compilers and the C
# libraries that link the programs.
#
# Four libraries, for any 386 or later (dos51's 386 DX and 486 DX, real
# 386s), each optimized and as Allegro's debugging build (its asserts, its
# traces in allegro.log, and DWARF, so the debugger steps into Allegro's
# own lines):
#   - DJGPP: liballeg.a and liballd.a (-march=i386);
#   - Open Watcom, for DOS/4GW and PMODE/W: alleg.lib and alld.lib (-3s:
#     Allegro's Watcom port takes arguments on the stack, without stack
#     checks, -s; the IDE builds a program that uses it so). Allegro's
#     makefile.wat runs DOS's commands, so they are built here as it would:
#     the C with wcc386, the assembler sources preprocessed and assembled by
#     DJGPP's GCC into COFF objects (which wlib takes, as makefile.wat does
#     with Watcom 11), the offsets of the structures they use (asmdef.inc)
#     from asmdef.c built by Open Watcom for Linux and run here (the same
#     compiler, the same layout).
# The headers are the same for both: alplatf.h, which fix.sh writes for one
# compiler, chooses by the compiler.
#
# Needs RIDE51's DJGPP archive built first (scripts/ride51-tools/build.sh
# djgpp): it is taken from OUT, checked against the SHA-256 the catalog
# pins for it (common.sh's use).
#
# The tool's root: include/ (allegro.h, allegro/), lib/ (the four
# libraries), src/ (the source the debugger shows when it steps into a
# debugging build: its DWARF names it /ride51-tools/allegro/..., which the
# IDE reads as where the tool is installed) and the licence.
TOOL=allegro
VERSION=4.2.2
REVISION=1   # 4.2.2 was DJGPP's alone
KIND=dos   # DOS code: one archive for every host
export SOURCE_DATE_EPOCH=1184457600   # 2007-07-15, Allegro 4.2.2
need build-base make sed
use "$DJGPP_ARCHIVE" "$DJGPP_SHA256" /djgpp
fetch "https://github.com/msikma/allegro-4.2.2-xc/archive/12ba94213768b7653eb1d667a0cbea02e04f62fe.tar.gz" \
    f32bebccd6f7acab7511a9996ccd7dd77d0a7df1ec14a71ea9a03ab45e530997 allegro.tgz
tar -xzf "$WORK/allegro.tgz" -C "$WORK"
SRC="$WORK/allegro-4.2.2-xc-12ba94213768b7653eb1d667a0cbea02e04f62fe"
cd "$SRC"
export CROSSCOMPILE=1 DJDIR=/djgpp/i586-pc-msdosdjgpp XPREFIX=i586-pc-msdosdjgpp-
export PATH="/djgpp/bin:$PATH"
CC="i586-pc-msdosdjgpp-gcc -fdebug-prefix-map=$SRC=/ride51-tools/allegro"
make lib CC="$CC" TARGET_ARCH_EXCL=i386 -j"$(nproc)" > "$WORK/build.log" 2>&1 &&
    make lib CC="$CC" TARGET_ARCH_EXCL=i386 DEBUGMODE=1 -j"$(nproc)" >> "$WORK/build.log" 2>&1 ||
    { cp "$WORK/build.log" "$OUT/allegro-build.log"; tail -60 "$WORK/build.log"; exit 1; }
mkdir -p "$STAGE/include" "$STAGE/lib"
cp -R include/allegro.h include/allegro "$STAGE/include/"
cat > "$STAGE/include/allegro/platform/alplatf.h" <<'END'
/* RIDE51's: one tree of headers for DJGPP's and Open Watcom's libraries */
#ifdef __WATCOMC__
#define ALLEGRO_WATCOM
#else
#define ALLEGRO_DJGPP
#endif
END
mkdir -p "$STAGE/src"
cp src/*.c "$STAGE/src/"
cp -R src/dos src/misc src/i386 src/c "$STAGE/src/"
for lib in alleg alld; do
    rearchive "$SRC/lib/djgpp/lib$lib.a" "$STAGE/lib/lib$lib.a"
done

# Open Watcom's, from the source as it was, in /ride51-tools/allegro: where its DWARF names it
use_watcom
WSRC=/ride51-tools/allegro
mkdir -p /ride51-tools "$WORK/w"
tar -xzf "$WORK/allegro.tgz" -C "$WORK/w"
mv "$WORK/w/allegro-4.2.2-xc-12ba94213768b7653eb1d667a0cbea02e04f62fe" "$WSRC"
cd "$WSRC"
sh fix.sh watcom --quick > /dev/null
mkdir -p obj/watcom
printf '#define ALLEGRO_MMX\n#define ALLEGRO_SSE\n' > obj/watcom/asmcapa.h   # DJGPP's as has both
wcl386 -zq -bt=linux -l=linux -3s -s -I. -Iinclude -fo=obj/watcom/asmdef.o \
    -fe=obj/watcom/asmdef src/i386/asmdef.c > /dev/null
obj/watcom/asmdef obj/watcom/asmdef.inc > /dev/null
printf 'include makefile.lst\nall:\n\t@echo $(ALLEGRO_SRC_FILES) $(ALLEGRO_SRC_I386_FILES) $(ALLEGRO_SRC_DOS_FILES)\n' \
    > "$WORK/files.mk"
FILES="$(make -s -f "$WORK/files.mk") src/dos/wat.c"
watcom_lib() {   # NAME "C FLAGS" "ASSEMBLER DEFINES": every source into lib/NAME.lib
    name=$1
    out="$WORK/watcom/$name"
    mkdir -p "$out"
    : > "$out/objects.lbc"
    for f in $FILES; do
        o="$out/$(basename "${f%.*}").obj"
        case $f in
        *.c) wcc386 -zq -zld -fr=nul -bt=dos -3s -s -w1 -dALLEGRO_SRC -I. -Iinclude $2 \
                 -fo="$o" "$WSRC/$f" >> "$WORK/build.log" 2>&1 ;;
        *.s) i586-pc-msdosdjgpp-gcc -E -P -x assembler-with-cpp -I. -Iinclude -D__SW_3S \
                 -D__SW_S $3 "$f" -o "$out/s.S" &&
             i586-pc-msdosdjgpp-as -o "$o" "$out/s.S" ;;
        esac || { cp "$WORK/build.log" "$OUT/allegro-build.log"; tail -60 "$WORK/build.log"; exit 1; }
        echo "+$(basename "$o")" >> "$out/objects.lbc"
    done
    wlib_create "$STAGE/lib/$name.lib" "$out"
}
watcom_lib alleg -ox ""
watcom_lib alld "-d2 -hd -dDEBUGMODE=1" -DDEBUGMODE=1
cd "$SRC"
sed -n '/^   Allegro is gift-ware/,$p' docs/src/license._tx > "$STAGE/LICENSE.txt"
cp readme.md "$STAGE/readme.md"
pack
