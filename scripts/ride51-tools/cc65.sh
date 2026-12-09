# scripts/ride51-tools/cc65.sh - cc65, the 6502 C compiler, assembler and linker (zlib
# License). Its authors publish the source and, for Windows, only a snapshot that is
# replaced with each change (nothing to pin): every host is built here, from the last
# release: Linux statically and, beside it, Windows with MinGW-w64; macOS on the computer. The SHA-256 is of GitHub's tarball of
# the tag as fetched on 2026-12-07.
#
# The tool's root is cc65's own tree: bin/, asminc/, cfg/, include/, lib/ (the targets'
# libraries, built once: the same on every host), target/. Its Windows programs find the
# tree beside bin/; the others through CC65_HOME, which the catalog sets.
TOOL=cc65
VERSION=2.19
export SOURCE_DATE_EPOCH=1605894067   # 2020-11-20, the release
need build-base mingw-w64-gcc
fetch "https://github.com/cc65/cc65/archive/refs/tags/V$VERSION.tar.gz" \
    157b8051aed7f534e5093471e734e7a95e509c577324099c3c81324ed9d0de77 cc65.tar.gz
tar -xzf "$WORK/cc65.tar.gz" -C "$WORK"
cd "$WORK/cc65-$VERSION"
make -s -j"$(nproc)" -C src bin BUILD_ID=V$VERSION LDFLAGS="$STATIC"
make -s -C libsrc          # one job: its rules race with several (2.19)
# the tree both hosts share
for dir in asminc cfg include lib target; do
    cp -r "$dir" "$STAGE/"
done
find "$STAGE/target" -name '*.o' -delete
cp LICENSE "$STAGE/"
mkdir -p "$STAGE/bin"
cp bin/* "$STAGE/bin/"
static_check "$STAGE"/bin/*
pack
case "$HOST" in macos-*) return ;; esac
# Windows: the same tree, its programs instead
make -s -C src clean
make -s -j"$(nproc)" -C src bin BUILD_ID=V$VERSION CROSS_COMPILE=x86_64-w64-mingw32- \
    LDFLAGS=-static
rm -r "$STAGE/bin" && mkdir -p "$STAGE/bin"
cp bin/*.exe "$STAGE/bin/"
x86_64-w64-mingw32-strip --strip-all "$STAGE"/bin/*.exe
KIND=windows-x64 pack
