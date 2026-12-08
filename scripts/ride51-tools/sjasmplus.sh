# scripts/ride51-tools/sjasmplus.sh - SjASMPlus, the Z80 assembler (BSD
# 3-clause). Its authors publish Windows builds and the source; the
# SHA-256 is the one GitHub shows for the source.
TOOL=sjasmplus
VERSION=1.24.0
export SOURCE_DATE_EPOCH=1787875200   # 2026-08-28, the release
need build-base
fetch "https://github.com/z00m128/sjasmplus/releases/download/v$VERSION/sjasmplus-$VERSION-src.tar.xz" \
    0b5013f07e8d8505f9e296529655668b6fdf0268625c19e883b0fff484e209f1 sjasmplus.tar.xz
tar -xJf "$WORK/sjasmplus.tar.xz" -C "$WORK"
cd "$WORK/sjasmplus-$VERSION"
# its bundled Lua, linked in; -ldl is only for a shared Lua
use_libcxx   # std::filesystem
make -s -j"$(nproc)" LDFLAGS="$STATIC" ${CXX:+CXX="$CXX"}
mkdir -p "$STAGE/bin"
cp sjasmplus "$STAGE/bin/"
static_check "$STAGE"/bin/*
cp LICENSE.md "$STAGE/"
pack
