# scripts/ride51-tools/z88dk.sh - z88dk, the Z80 C compilers and tools
# (Clarified Artistic License). Its authors publish Windows and macOS
# builds and, for the rest, the source with its libraries already built;
# the SHA-256 is the one GitHub shows for the source. Its macOS build needs
# a newer macOS than 10.13 (the C++ library), so macOS's is built here too.
#
# Only the programs are built (build.sh -l): the libraries come built in
# the source. Every program needs only the system (on Linux linked
# statically: the compilers wrapped, compiler_wrappers; on macOS GMP built
# here and linked in) except z88dk-zx81bas, a ZX81 tool whose Makefile names its compiler,
# which is left out.
#
# zsdcc, z88dk's second C compiler, is SDCC with z88dk's patch: the source
# does not hold SDCC, which z88dk's Makefile takes from SDCC's Subversion
# or from z88dk's own tarball of it, patched, served only over HTTP. That
# tarball is used, pinned by the SHA-256 it had on 2026-11-23, when it
# was checked: SDCC 4.6.0, the patch in z88dk's source undoes cleanly, and
# the files it touches are then those of SDCC's r16639.
#
# The tool's root is laid out as z88dk's own tree (as its Windows build):
# bin/, lib/ (lib/config: ZCCCFG), include/, libsrc/, src/m4 and
# src/appmake/data (the snapshots appmake makes a .sna from: -subtype=sna).
#
# zcc runs m4 for the new library's start code (-clib=new, sdcc_iy,
# sdcc_ix), as a program it finds in PATH: the authors' Windows build has
# bin/m4.exe, and a Linux computer often has no m4 (a Mac's comes with
# Xcode's tools). GNU m4 (GPLv3, its source pinned below, its COPYING as
# COPYING.m4) is built into bin/, and the programs are tried with it (on
# Linux once the container's m4 is removed).
#
# One archive name for the version: z88dk-2.5-1, the name releases up to
# 0.12.0 download, was a mistake (z88dk-2.5 was never downloaded by one).
TOOL=z88dk
VERSION=2.5
M4_VERSION=1.4.19
SDCC_REVISION=16639
export SOURCE_DATE_EPOCH=1794355200   # 2026-11-11, the release
need build-base m4 bison flex perl perl-template-toolkit \
    perl-app-cpanminus re2c xz-dev xz-static zlib-dev zlib-static pkgconf
use_boost
use_gmp
use_libxml2
cpanm -q --notest Template::Plugin::YAML Modern::Perl Path::Tiny Object::Tiny::RW \
    Regexp::Common Text::Table Data::Dump List::Uniq File::Slurp
fetch "https://github.com/z88dk/z88dk/releases/download/v$VERSION/z88dk-src-$VERSION.tgz" \
    2f82eb4f71d27528f3b1902046bac2f77e7326b4a2d836febe284d32a4ec31f9 z88dk.tgz
fetch "http://nightly.z88dk.org/zsdcc/zsdcc_r${SDCC_REVISION}_src.tar.gz" \
    1edf26ae132004c654343812c9d7d794b1aef8c506653d67fbd2789545c9a1f9 zsdcc.tgz http,https
fetch "https://ftp.gnu.org/gnu/m4/m4-$M4_VERSION.tar.xz" \
    63aede5c6d33b6d9b13511cd0be2cac046f2e70fd0a07aa9573a04a82783af96 m4.tar.xz
tar -xzf "$WORK/z88dk.tgz" -C "$WORK"
cd "$WORK/z88dk"
if ! grep -q "^SDCC_VERSION[[:space:]]*= $SDCC_REVISION\$" Makefile; then
    echo "z88dk $VERSION does not build SDCC r$SDCC_REVISION" >&2
    exit 1
fi
# z88dk-zx81bas is left out (see above): not built at all
sed -i 's| bin/z88dk-zx81bas$(EXESUFFIX)||' Makefile
grep -qF ' bin/z88dk-zx81bas$(EXESUFFIX) ' Makefile && exit 1
# where the Makefile looks for the tarball before fetching it itself
cp "$WORK/zsdcc.tgz" "zsdcc_r${SDCC_REVISION}_src.tar.gz"
use_libcxx   # z80asm's C++17
compiler_wrappers "$WORK/static-bin"
# the version the programs report (the Makefile asks git otherwise)
export git_rev="v$VERSION" git_count=0
PATH="$WORK/static-bin:$PATH" MAKE_CONCURRENCY=-j"$(nproc)" CC=cc-static CXX=cxx-static \
    LDFLAGS="$STATIC" BUILD_SDCC=1 BUILD_SDCC_HTTP=1 \
    ./build.sh -l > "$WORK/build.log" 2>&1 || { tail -40 "$WORK/build.log"; exit 1; }
test -x bin/z88dk-zsdcc
# m4, which zcc runs (see above)
tar -xJf "$WORK/m4.tar.xz" -C "$WORK"
(cd "$WORK/m4-$M4_VERSION" && ./configure --quiet --disable-nls CC="$WORK/static-bin/cc-static" \
    && make -j"$(nproc)") > "$WORK/m4.log" 2>&1 || { tail -40 "$WORK/m4.log"; exit 1; }
cp "$WORK/m4-$M4_VERSION/src/m4" bin/m4
case "$HOST" in
    linux-*)
        apk del --quiet --rdepends m4   # with flex and bison, which need it; the tries below use bin/m4 or fail
        command -v m4 > /dev/null && exit 1 ;;
esac
static_check bin/*
# a program built for the Spectrum with each compiler and library, from
# the tree as it is
mkdir -p "$WORK/try"
printf '#include <stdio.h>\nint main(void) { printf("HOLA\\n"); return 0; }\n' > "$WORK/try/h.c"
zcc_try() {   # zcc_try NAME EXTENSION OPTION...: NAME.EXTENSION, or the recipe stops
    name="$1"
    ext="$2"
    shift 2
    (cd "$WORK/try" && PATH="$WORK/z88dk/bin:$PATH" ZCCCFG="$WORK/z88dk/lib/config" \
        zcc +zx -vn "$@" -o "$name" -create-app h.c)
    test -s "$WORK/try/$name.$ext"
}
zcc_try h tap
zcc_try hn tap -clib=new
zcc_try hs tap -compiler=sdcc
zcc_try hi tap -clib=sdcc_iy
zcc_try hsna sna -subtype=sna
cp -r bin lib include libsrc LICENSE "$STAGE/"
cp "$WORK/m4-$M4_VERSION/COPYING" "$STAGE/COPYING.m4"
mkdir -p "$STAGE/src/appmake"
cp -r src/m4 "$STAGE/src/"
cp -r src/appmake/data "$STAGE/src/appmake/"
pack
