# scripts/ride51-tools/nasm.sh - NASM, the Netwide Assembler (BSD 2-clause).
# Its authors publish Linux builds only as Fedora RPMs. The SHA-256 is of
# the tarball as fetched on 2026-11-23 (nasm.us publishes none).
TOOL=nasm
VERSION=3.02
export SOURCE_DATE_EPOCH=1782604800   # 2026-06-28, the release
need build-base
fetch "https://www.nasm.us/pub/nasm/releasebuilds/$VERSION/nasm-$VERSION.tar.xz" \
    87336eba53b4acfe917424ab5d500d2b0054d9f5148d35c2273ccf2cfb712f0d nasm.tar.xz
tar -xJf "$WORK/nasm.tar.xz" -C "$WORK"
cd "$WORK/nasm-$VERSION"
./configure --quiet LDFLAGS="$STATIC"
make -s -j"$(nproc)" nasm ndisasm
mkdir -p "$STAGE/bin"
cp nasm ndisasm "$STAGE/bin/"
static_check "$STAGE"/bin/*
cp LICENSE "$STAGE/"
pack
