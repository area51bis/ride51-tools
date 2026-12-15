# scripts/ride51-tools/gbdk.sh - GBDK-2020, the Game Boy's C compiler and libraries (SDCC:
# GPL 2 with the library exception; its own tools: their licences in licenses/). Its authors
# publish builds for Windows and macOS (the catalog's), and for Linux one that needs a recent
# glibc and libraries a computer may lack: Linux's is built here, statically.
#
# GBDK runs SDCC built with its authors' patches (their repository gbdk-2020-sdcc, the tag
# of the release), from SDCC's Subversion at the revision they name: the tree is exported
# here (fetch_svn), pinned by the SHA-256 of its tarball as made on 2026-12-15, and the
# patches applied as their workflow applies them (-p0 from the tree's parent, in order). SDCC
# is configured as theirs (the SM83, Z80 and 6502 ports; no simulator, documents or device
# libraries), without translations, zstd or isl (sdbinutils and sdcpp take gettext's, zstd's
# and isl's libraries where they find them: the authors' macOS x64 build needs Homebrew's); then GBDK's own tools
# and its libraries are built with it (make: lcc, bankpack, png2asset, ..., gbdk-lib), as its
# release is. Built here for Linux and macOS x64 (the authors' arm64 build needs only the
# system).
#
# The tool's root is GBDK's tree as released: bin/ (lcc and SDCC's programs), libexec/sdcc
# (cc1), include/, lib/ (the ports' and platforms' libraries), licenses/, the manuals.
TOOL=gbdk
VERSION=4.6.0
SDCC_REVISION=16705
export SOURCE_DATE_EPOCH=1795339845   # 2026-11-22, the release
need build-base bison flex texinfo zlib-dev zlib-static
use_boost
fetch "https://github.com/gbdk-2020/gbdk-2020/archive/refs/tags/$VERSION.tar.gz" \
    beae5fea11320aed0f3ee2c6ee795e0879ef4dbc3dc90aa5393376c7a81be551 gbdk.tar.gz
fetch "https://github.com/gbdk-2020/gbdk-2020-sdcc/archive/refs/tags/sdcc-patched-gbdk-$VERSION.tar.gz" \
    ca66b7e26f0d3675d9709ec39ee6ffce5b4fb5ffd78e9f5a07967713bebf8ca7 patches.tar.gz
fetch_svn "https://svn.code.sf.net/p/sdcc/code/trunk/sdcc" "$SDCC_REVISION" \
    860f3f122de83456c9b9c131c15df565cec7eaf7fb32c48698c3ce42c0a55809 sdcc.tar
mkdir -p "$WORK/sdcc-tree"
tar -xf "$WORK/sdcc.tar" -C "$WORK/sdcc-tree" && mv "$WORK/sdcc-tree/svn" "$WORK/sdcc-tree/sdcc"
tar -xzf "$WORK/patches.tar.gz" -C "$WORK"
need patch
for p in $(ls "$WORK/gbdk-2020-sdcc-sdcc-patched-gbdk-$VERSION/Patches/"*.patch | sort -V); do
    patch -d "$WORK/sdcc-tree" -p0 -f --no-backup-if-mismatch < "$p"
done
compiler_wrappers "$WORK/static-bin"
export PATH="$WORK/static-bin:$PATH"
cd "$WORK/sdcc-tree/sdcc"
./configure --quiet --disable-shared CC=cc-static CXX=cxx-static \
    --enable-sm83-port --enable-z80-port --enable-mos6502-port --enable-mos65c02-port \
    --disable-f8-port --disable-f8l-port --disable-ez80-port --disable-r800-port \
    --disable-mcs51-port --disable-z180-port --disable-r2k-port --disable-r2ka-port \
    --disable-r3ka-port --disable-r4k-port --disable-r5k-port --disable-r6k-port \
    --disable-tlcs90-port --disable-ez80_z80-port --disable-z80n-port --disable-ds390-port \
    --disable-ds400-port --disable-pic14-port --disable-pic16-port --disable-hc08-port \
    --disable-s08-port --disable-stm8-port --disable-pdk13-port --disable-pdk14-port \
    --disable-pdk15-port --disable-ucsim --disable-doc --disable-device-lib \
    --disable-nls --without-zstd --without-isl \
    > "$WORK/sdcc.log" 2>&1 || { tail -40 "$WORK/sdcc.log"; exit 1; }
make -j"$(nproc)" >> "$WORK/sdcc.log" 2>&1 || { tail -40 "$WORK/sdcc.log"; exit 1; }
# SDCC's programs as GBDK's release takes them (SDCCDIR/bin, SDCCDIR/libexec), as the
# authors' workflow lays them out
SDCCDIR="$WORK/sdcc-out"
mkdir -p "$SDCCDIR/bin" "$SDCCDIR/libexec/sdcc"
cp bin/* "$SDCCDIR/bin/" 2> /dev/null || true
cp src/sdcc support/sdbinutils/binutils/sdar support/sdbinutils/binutils/sdranlib \
    support/sdbinutils/binutils/sdobjcopy support/sdbinutils/binutils/sdnm "$SDCCDIR/bin/"
cp support/cpp/gcc/cpp "$SDCCDIR/bin/sdcpp"
cp support/cpp/gcc/cc1 "$SDCCDIR/libexec/sdcc/"
rm -f "$SDCCDIR"/bin/*.in "$SDCCDIR/bin/Makefile" "$SDCCDIR/bin/README"
# GBDK: its tools linked statically (their makefiles' gcc), its libraries by that SDCC
tar -xzf "$WORK/gbdk.tar.gz" -C "$WORK"
cd "$WORK/gbdk-2020-$VERSION"
for pair in gcc:cc-static g++:cxx-static; do
    ln -sf "$WORK/static-bin/${pair#*:}" "$WORK/static-bin/${pair%%:*}"
done
make SDCCDIR="$SDCCDIR" > "$WORK/gbdk.log" 2>&1 || { tail -40 "$WORK/gbdk.log"; exit 1; }
cp -r build/gbdk/. "$STAGE/"
static_check "$STAGE"/bin/* "$STAGE"/libexec/sdcc/*
# a program built as the IDE builds one, from the tree as it is
mkdir -p "$WORK/try"
printf '#include <gb/gb.h>\nvoid main(void) { SHOW_BKG; while (1) wait_vbl_done(); }\n' \
    > "$WORK/try/h.c"
(cd "$WORK/try" && "$STAGE/bin/lcc" -debug -o h.gb h.c)
test -s "$WORK/try/h.gb" && test -s "$WORK/try/h.cdb"
pack
