# scripts/ride51-tools/m68k-elf.sh - GCC and binutils as a cross compiler for the 68000
# (m68k-elf: GPL, GCC's runtime library under its exception): the Mega Drive's C compiler,
# assembler and linker (D-149), the versions SGDK 2.11 ships for Windows (GCC 13.2.0;
# binutils 2.41). C only, without a C library (SGDK's own is its library; an assembly
# program needs none): GCC's runtime, libgcc, for the 68000 alone (no multilibs).
#
# The SHA-256 are of GNU's archives as fetched on 2026-12-14 (binutils' matching the
# SHA-512 sourceware publishes); GMP, MPFR and MPC are built inside GCC's tree.
#
# The tool's root is the prefix: bin/m68k-elf-gcc and the rest of the programs,
# m68k-elf/ (binutils' linker scripts), lib/ and libexec/ (GCC's own parts).
#
# Beside Linux's, Windows's with MinGW-w64 (a Canadian cross: its programs built here, the
# 68000's libgcc the same as Linux's, copied); macOS on the computer.
TOOL=m68k-elf
VERSION=13.2.0
export SOURCE_DATE_EPOCH=1690531200   # 2023-07-27, GCC 13.2's release
need build-base bison flex texinfo m4 perl xz zlib-dev zlib-static mingw-w64-gcc
GNU=https://www.mirrorservice.org/sites/ftp.gnu.org/gnu
fetch "$GNU/binutils/binutils-2.41.tar.xz" \
    ae9a5789e23459e59606e6714723f2d3ffc31c03174191ef0d015bdf06007450 binutils.tar.xz
fetch "$GNU/gcc/gcc-13.2.0/gcc-13.2.0.tar.xz" \
    e275e76442a6067341a27f04c5c6b83d8613144004c0413528863dc6b5c743da gcc.tar.xz
fetch "$GNU/gmp/gmp-6.2.1.tar.xz" \
    fd4829912cddd12f84181c3451cc752be224643e87fac497b69edddadc49b4f2 gmp.tar.xz
fetch "$GNU/mpfr/mpfr-4.1.0.tar.xz" \
    0c98a3f1732ff6ca4ea690552079da9c597872d30e96ec28414ee23c95558a7f mpfr.tar.xz
fetch "$GNU/mpc/mpc-1.2.1.tar.gz" \
    17503d2c395dfcf106b622dc142683c1199431d095367c6aacba6eec30340459 mpc.tar.gz
cd "$WORK"
tar -xJf binutils.tar.xz
tar -xJf gcc.tar.xz
tar -xJf gmp.tar.xz -C gcc-13.2.0 && mv gcc-13.2.0/gmp-6.2.1 gcc-13.2.0/gmp
tar -xJf mpfr.tar.xz -C gcc-13.2.0 && mv gcc-13.2.0/mpfr-4.1.0 gcc-13.2.0/mpfr
tar -xzf mpc.tar.gz -C gcc-13.2.0 && mv gcc-13.2.0/mpc-1.2.1 gcc-13.2.0/mpc
compiler_wrappers "$WORK/static-bin"
export PATH="$WORK/static-bin:$STAGE/bin:$PATH" CC=cc-static CXX=cxx-static
# on macOS GMP without its assembly, whose x86-64 code Apple's linker refuses
case "$HOST" in
    macos-*) GMP_FLAGS="--disable-assembly --without-isl --without-zstd --with-system-zlib" ;;
    *)       GMP_FLAGS= ;;
esac
mkdir -p "$WORK/binutils-build" && cd "$WORK/binutils-build"
../binutils-2.41/configure --target=m68k-elf --prefix=/ --disable-nls --disable-werror \
    --disable-gdb --disable-gdbserver --disable-sim --disable-gprofng --disable-plugins \
    --disable-shared --with-system-zlib > "$WORK/build.log" 2>&1
make -j"$(nproc)" >> "$WORK/build.log" 2>&1 || { tail -60 "$WORK/build.log"; exit 1; }
make install DESTDIR="$STAGE" >> "$WORK/build.log" 2>&1
mkdir -p "$WORK/gcc-build" && cd "$WORK/gcc-build"
../gcc-13.2.0/configure --target=m68k-elf --prefix=/ --with-cpu=m68000 --disable-multilib \
    --enable-languages=c --without-headers --with-newlib --disable-nls --disable-shared \
    --disable-threads --disable-libssp --disable-libquadmath --disable-libgomp \
    --disable-libatomic --disable-plugin --disable-lto --with-gnu-as --with-gnu-ld \
    --with-build-time-tools="$STAGE/m68k-elf/bin" $GMP_FLAGS >> "$WORK/build.log" 2>&1
make -j"$(nproc)" all-gcc all-target-libgcc >> "$WORK/build.log" 2>&1 ||
    { cp "$WORK/build.log" "$OUT/m68k-elf-build.log"; tail -60 "$WORK/build.log"; exit 1; }
make install-strip-gcc install-target-libgcc DESTDIR="$STAGE" >> "$WORK/build.log" 2>&1
rm -rf "$STAGE/share" "$STAGE/include"
find "$STAGE" -name '*.la' -delete
static_check $(find "$STAGE/bin" "$STAGE/m68k-elf/bin" "$STAGE/libexec" -type f -perm -u+x)
cp "$WORK/gcc-13.2.0/COPYING" "$WORK/gcc-13.2.0/COPYING.LIB" \
    "$WORK/gcc-13.2.0/COPYING.RUNTIME" "$STAGE/"
pack
case "$HOST" in macos-*) return ;; esac
# Windows: the same programs for it, binutils' own zlib; GCC's parts and libgcc kept
LINUX="$WORK/linux-stage"
mv "$STAGE" "$LINUX" && mkdir -p "$STAGE"
for part in binutils gcc; do rm -rf "$WORK/$part-build"; done
mkdir -p "$WORK/binutils-build" && cd "$WORK/binutils-build"
../binutils-2.41/configure --host=x86_64-w64-mingw32 --target=m68k-elf --prefix=/ \
    --disable-nls --disable-werror --disable-gdb --disable-gdbserver --disable-sim \
    --disable-gprofng --disable-plugins --disable-shared LDFLAGS=-static \
    CC=x86_64-w64-mingw32-gcc CXX=x86_64-w64-mingw32-g++ > "$WORK/build.log" 2>&1
make -j"$(nproc)" >> "$WORK/build.log" 2>&1 || { tail -60 "$WORK/build.log"; exit 1; }
make install DESTDIR="$STAGE" >> "$WORK/build.log" 2>&1
export PATH="$LINUX/bin:$PATH"           # a Canadian cross runs the build's own m68k-elf-gcc
mkdir -p "$WORK/gcc-build" && cd "$WORK/gcc-build"
../gcc-13.2.0/configure --host=x86_64-w64-mingw32 --target=m68k-elf --prefix=/ \
    --with-cpu=m68000 --disable-multilib --enable-languages=c --without-headers --with-newlib \
    --disable-nls --disable-shared --disable-threads --disable-plugin --disable-lto \
    --with-gnu-as --with-gnu-ld LDFLAGS=-static \
    CC=x86_64-w64-mingw32-gcc CXX=x86_64-w64-mingw32-g++ >> "$WORK/build.log" 2>&1
make -j"$(nproc)" all-gcc >> "$WORK/build.log" 2>&1 ||
    { cp "$WORK/build.log" "$OUT/m68k-elf-windows-build.log"; tail -60 "$WORK/build.log"; exit 1; }
make install-gcc DESTDIR="$STAGE" >> "$WORK/build.log" 2>&1
cp -r "$LINUX/lib/gcc/m68k-elf/13.2.0/." "$STAGE/lib/gcc/m68k-elf/13.2.0/"
rm -rf "$STAGE/share" "$STAGE/include"
find "$STAGE" -name '*.la' -delete
find "$STAGE" -name '*.exe' -exec x86_64-w64-mingw32-strip --strip-all {} +
cp "$WORK/gcc-13.2.0/COPYING" "$WORK/gcc-13.2.0/COPYING.LIB" \
    "$WORK/gcc-13.2.0/COPYING.RUNTIME" "$STAGE/"
KIND=windows-x64 pack
