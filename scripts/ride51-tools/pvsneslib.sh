# scripts/ride51-tools/pvsneslib.sh - PVSnesLib, the SNES's C library and its devkit (MIT
# and zlib licenses): 816-tcc (a C compiler for the 65816), WLA-DX's wla-65816, wla-spc700
# and wlalink, the graphics and sound converters, the library built for LoROM and HiROM,
# SlowROM and FastROM. Its authors publish builds whose Linux programs need a recent
# glibc and whose macOS programs need macOS 26 (Apple Silicon only): Linux and macOS are
# built here from the release's source (its compiler's and WLA-DX's at the commits the
# release names); Windows is its authors' build (the catalog's). The SHA-256 are of
# GitHub's tarballs as fetched on 2026-12-12.
#
# Patched (patches/): bin2txt dates what it writes by SOURCE_DATE_EPOCH, so that the library
# it is built from is the same on every build.
#
# The tool's root is the release's tree: devkitsnes/ (bin/, tools/, include/, snes_rules)
# and pvsneslib/ (include/, lib/, its licenses); PVSNESLIB_HOME, which the catalog sets, is
# that root.
TOOL=pvsneslib
VERSION=4.8.0
export SOURCE_DATE_EPOCH=1795670620   # 2026-11-26, the release
TCC_COMMIT=ed1146115cda40408edd5fc382c0b71ef2cf3b61
WLA_COMMIT=91c52b1f4ef3cc8ba3c0638f7536539579af6a9f
need build-base cmake bash
fetch "https://github.com/alekmaul/pvsneslib/archive/refs/tags/$VERSION.tar.gz" \
    1a60ad17c5dea9e49a2b4b00b6dd878eb22b5add91c3da4cd5ac5d9d98d41854 pvsneslib.tar.gz
fetch "https://github.com/alekmaul/tcc/archive/$TCC_COMMIT.tar.gz" \
    6e9e485b66434006335af12407ed72bda631c9538814c907eb7879a76ae5dfa7 tcc.tar.gz
fetch "https://github.com/vhelin/wla-dx/archive/$WLA_COMMIT.tar.gz" \
    bd76d477567471c5c3352bd9c09a3e0004c05b7d408028a338041683b9b11ff8 wla-dx.tar.gz
tar -xzf "$WORK/pvsneslib.tar.gz" -C "$WORK"
SRC="$WORK/pvsneslib-$VERSION"
tar -xzf "$WORK/tcc.tar.gz" -C "$SRC/compiler/tcc" --strip-components=1
tar -xzf "$WORK/wla-dx.tar.gz" -C "$SRC/compiler/wla-dx" --strip-components=1
patch_source "$SRC" pvsneslib-bin2txt-source-date.patch   # the library the same every time
compiler_wrappers "$WORK/bin"
export PATH="$WORK/bin:$PATH" PVSNESLIB_HOME="$SRC"
DATE="$(date -u -d "@$SOURCE_DATE_EPOCH" +%Y%m%d 2> /dev/null ||
        date -u -r "$SOURCE_DATE_EPOCH" +%Y%m%d)"
cd "$SRC"
# the programs: tcc's configure and WLA-DX's CMake take CC from the environment, the
# tools' makefiles from make's command line
export CC=cc-static CXX=cxx-static
make -s -C compiler CC=cc-static > "$WORK/build.log" 2>&1 || { tail -40 "$WORK/build.log"; exit 1; }
make -s -C compiler install
make -s -C tools CC=cc-static CXX=cxx-static DATESTRING="$DATE" >> "$WORK/build.log" 2>&1 ||
    { tail -40 "$WORK/build.log"; exit 1; }
make -s -C tools install
# the library, with the programs just built (the same objects on every host)
make -s -C pvsneslib >> "$WORK/build.log" 2>&1 || { tail -40 "$WORK/build.log"; exit 1; }
# the release's tree
cp -r devkitsnes "$STAGE/"
mkdir -p "$STAGE/pvsneslib"
cp -r pvsneslib/include pvsneslib/lib "$STAGE/pvsneslib/"
cp pvsneslib/pvsneslib_license.txt pvsneslib/pvsneslib_snesmod.txt \
    pvsneslib/pvsneslib_version.txt "$STAGE/pvsneslib/"
cp LICENSE "$STAGE/"
static_check "$STAGE"/devkitsnes/bin/* "$STAGE"/devkitsnes/tools/*
pack
