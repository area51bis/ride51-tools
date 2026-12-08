# scripts/ride51-tools/djgpp.sh - DJGPP, the 32-bit DOS port of GCC, as a
# cross compiler (GCC and binutils: GPL; DJGPP's C library: its own
# licence, copying.dj). Its builds for Linux (andrewwutw/build-djgpp) are
# linked against glibc and packed as .tar.bz2; this recipe runs the same
# project's script, version 3.4 (GCC 12.2.0, binutils 2.30, DJGPP 2.05),
# with every program linked statically on Linux, and on macOS only against
# the system's libraries (as macOS has no static libc), with the changes the
# script needs there (below).
#
# Every source is fetched here, pinned by the SHA-256 it had on
# 2026-11-25, into the place the script looks first, so the script
# downloads nothing itself.
#
# The tool's root is the script's prefix: bin/i586-pc-msdosdjgpp-gcc and
# the rest of the programs, i586-pc-msdosdjgpp/ (the C library, its
# headers, stubify), lib/ and libexec/ (GCC's own parts).
TOOL=djgpp
VERSION=12.2.0
export SOURCE_DATE_EPOCH=1686537815   # 2023-06-12, build-djgpp 3.4
# GNU tar, sed, gawk and the rest: the script's unpacking needs their options
need build-base bash bison flex texinfo unzip zlib-dev zlib-static patch m4 perl curl \
    tar sed gawk grep diffutils findutils coreutils xz bzip2
fetch "https://github.com/andrewwutw/build-djgpp/archive/refs/tags/v3.4.tar.gz" \
    91caa982f42761d56eae90de5f05ac97b68a24ca8603f5ce42936c19e155da66 build-djgpp.tgz
tar -xzf "$WORK/build-djgpp.tgz" -C "$WORK"
SCRIPT="$WORK/build-djgpp-3.4"
mkdir -p "$SCRIPT/download"
DJ=https://www.mirrorservice.org/sites/ftp.delorie.com/pub/djgpp
GNU=https://www.mirrorservice.org/sites/ftp.gnu.org/gnu
source_file() {   # URL SHA256: into the script's download directory
    fetch "$1" "$2" "$(basename "$1")"
    mv "$WORK/$(basename "$1")" "$SCRIPT/download/"
}
source_file "$DJ/deleted/v2gnu/bnu230s.zip" \
    0d2150c85becc263f9fea6176deb0599427db6a10526920b6f49867257e95d7d
source_file "$DJ/current/v2/djcrx205.zip" \
    22274ed8d5ee57cf7ccf161f5e1684fd1c0192068724a7d34e1bde168041ca60
source_file "$DJ/current/v2/djlsr205.zip" \
    80690b6e44ff8bc6c6081fca1f4faeba1591c4490b76ef0ec8b35847baa5deea
source_file "$DJ/current/v2/djdev205.zip" \
    4557dfb6c161d326680ae5fa71f0098ac49425a1b11b90a020b83162eb705dda
source_file "$DJ/rpms/djcross-gcc-12.2.0/djcross-gcc-12.2.0.tar.bz2" \
    50bfb091e36fdcb090a20d098a04a123204ceea251aaf379f198ad9ad8bf0593
source_file "$GNU/gcc/gcc-12.2.0/gcc-12.2.0.tar.xz" \
    e549cf9cf3594a00e27b6589d4322d70e0720cdd213f39beb4181e06926230ff
source_file "$GNU/gmp/gmp-6.2.1.tar.xz" \
    fd4829912cddd12f84181c3451cc752be224643e87fac497b69edddadc49b4f2
source_file "$GNU/mpfr/mpfr-4.1.0.tar.xz" \
    0c98a3f1732ff6ca4ea690552079da9c597872d30e96ec28414ee23c95558a7f
source_file "$GNU/mpc/mpc-1.2.1.tar.gz" \
    17503d2c395dfcf106b622dc142683c1199431d095367c6aacba6eec30340459
source_file "$GNU/autoconf/autoconf-2.69.tar.xz" \
    64ebcec9f8ac5b2487125a86a7760d2591ac9e1d3dbd59489633f9de62a57684
source_file "$GNU/automake/automake-1.15.1.tar.xz" \
    af6ba39142220687c500f79b4aa2f181d9b24e4f8d8ec497cea4ba26c64bedaf
# the host's compilers as compiler_wrappers makes them, by the names the script uses
# (gcc, g++); the test plugins binutils builds as shared objects are left as they are
compiler_wrappers "$WORK/static-bin"
ln -s cc-static "$WORK/static-bin/gcc"
ln -s cxx-static "$WORK/static-bin/g++"
cd "$SCRIPT"
# DXE tools (dxegen, dxe3gen: DJGPP's dynamic modules) are left out: their
# build runs a helper it cannot find under musl, and no program here uses them
sed -i 's/^if \[ "\$CC" == "gcc" \]; then$/if false; then/' script/12.2.0
grep -q '^if false; then$' script/12.2.0
# on macOS, binutils' own zlib takes the SDK for a Mac before OS X (it defines fdopen
# away): the system's is used; and GCC, once unpacked, gets
# patches/gcc12-cxx-headers-first.patch (current SDKs' C++ library); GMP (GCC's, for
# its constants) without its assembly, whose x86-64 code Apple's linker refuses
case "$HOST" in
    macos-*)
        sed -i 's/configure --enable-fat /configure --disable-assembly /' script/12.2.0
        grep -q 'configure --disable-assembly ' script/12.2.0
        # nor Homebrew's isl and zstd (/usr/local, searched on Intel), which Linux's lacks
        sed -i 's/^\( *\)--disable-plugin \\$/&\n\1--without-isl --without-zstd \\/' script/12.2.0
        grep -q -- '--without-isl --without-zstd' script/12.2.0
        sed -i 's/^           --disable-nls \\$/&\n           --with-system-zlib \\/' script/12.2.0
        grep -q '^           --with-system-zlib \\$' script/12.2.0
        sed -i "/^PATH=.* sh unpack-gcc.sh /a (cd \$BUILDDIR/gnu/gcc-12.* \&\& patch -p1 < $RECIPES/patches/gcc12-cxx-headers-first.patch) || exit 1" \
            script/12.2.0
        grep -q 'gcc12-cxx-headers-first.patch' script/12.2.0 ;;
esac
PATH="$WORK/static-bin:$PATH" DJGPP_PREFIX="$STAGE" ENABLE_LANGUAGES=c,c++ \
    MAKEFLAGS=-j"$(nproc)" ./build-djgpp.sh 12.2.0 > "$WORK/build.log" 2>&1 ||
    { cp "$WORK/build.log" "$OUT/djgpp-build.log"
      # GCC's configure says why a check failed in its config.log
      cat build/djcross-gcc-12.2.0/djcross/config.log >> "$OUT/djgpp-build.log" 2> /dev/null
      tail -60 "$WORK/build.log"; exit 1; }
rm -rf "$STAGE/share" "$STAGE/include"
find "$STAGE" -name '*.la' -delete
static_check $(find "$STAGE" -type f -perm -u+x)
# the licences: GCC's and binutils' GPL and LGPL, DJGPP's own
cp build/djcross-gcc-12.2.0/gnu/gcc-12.20/COPYING "$STAGE/COPYING"
cp build/djcross-gcc-12.2.0/gnu/gcc-12.20/COPYING.LIB "$STAGE/COPYING.LIB"
cp build/djcross-gcc-12.2.0/gnu/gcc-12.20/COPYING.RUNTIME "$STAGE/COPYING.RUNTIME"
unzip -p download/djcrx205.zip copying.dj > "$STAGE/copying.dj"
pack
