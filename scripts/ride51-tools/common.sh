# scripts/ride51-tools/common.sh - What every recipe uses (sourced by
# build.sh before the recipe): in the Alpine container on Linux, on the
# computer itself on macOS.
#
# Where things are: RECIPES (these scripts), OUT (the archives), CACHE (the
# sources fetched), WORK (a scratch directory), STAGE (the tool's root);
# the container's /recipes, /out, /cache, /work and /stage, or build.sh's
# directories on macOS. HOST is what the programs run on: linux-x64,
# macos-x64 (from macOS 10.13) or macos-arm64 (from macOS 11, Apple
# Silicon's first).
#
# A recipe sets TOOL, VERSION and SOURCE_DATE_EPOCH (its release's date:
# what compilers put for __DATE__, so a build on another day gives the
# same bytes), and REVISION when the same version is packed again (an
# archive published is never replaced: the new one is
# $TOOL-$VERSION-$REVISION), calls fetch with its source's URL and pinned SHA-256,
# builds into $STAGE (the tool's root as the IDE installs it: the
# programs in bin/, its licence beside them) and calls pack.

RECIPES="${RECIPES:-/recipes}"
OUT="${OUT:-/out}"
CACHE="${CACHE:-/cache}"
WORK="${WORK:-/work}"
STAGE="${STAGE:-/stage}"
mkdir -p "$WORK" "$STAGE"

case "$(uname -s)-$(uname -m)" in
    Darwin-x86_64) HOST=macos-x64; export MACOSX_DEPLOYMENT_TARGET=10.13 ;;
    Darwin-arm64)  HOST=macos-arm64; export MACOSX_DEPLOYMENT_TARGET=11.0 ;;
    *)             HOST=linux-x64 ;;
esac

# packages: what to build with (apk), quietly. On macOS what build.sh lists is
# installed beforehand (Homebrew's), GNU's coreutils, tar, sed and the rest first in PATH.
need() {
    case "$HOST" in
        linux-*) apk add --no-cache --quiet "$@" ;;
    esac
}
need file

# STATIC: the linker's option for programs that need nothing of the computer but
# its system: -static on Linux (musl); macOS has no static programs, and links only
# its own libraries (static_check makes sure)
case "$HOST" in
    linux-*) STATIC=-static ;;
    *)       STATIC= ;;
esac

# static_check FILE...: each program needs only the system's libraries, or the
# recipe stops
static_check() {
    for f in "$@"; do
        case "$HOST" in
            linux-*)
                if file -b "$f" | grep -q "dynamically linked"; then
                    echo "$f is not static" >&2
                    exit 1
                fi ;;
            *)
                if file -b "$f" | grep -q Mach-O &&
                   otool -L "$f" | tail -n +2 | grep -vqE '^[[:space:]]+/(usr/lib|System)/'; then
                    otool -L "$f" >&2
                    echo "$f needs libraries the system lacks" >&2
                    exit 1
                fi ;;
        esac
    done
}

# fetch URL SHA256 FILE [PROTOCOLS]: the source, checked. HTTPS only unless
# the recipe names others ("http,https") for a source served no other way:
# the pinned SHA-256 is what makes the bytes the ones the recipe was made
# with. A source fetched once is kept in CACHE by its digest (build.sh
# mounts build/ride51-tools-cache there): Open Watcom's 150 MB once for
# every library.
fetch() {
    need curl
    if [ -f "$CACHE/$2" ]; then
        cp "$CACHE/$2" "$WORK/$3"
    else
        curl -fsSL --proto "=${4:-https}" --proto-redir "=${4:-https}" -o "$WORK/$3" "$1"
    fi
    echo "$2  $WORK/$3" | sha256sum -c -
    if [ -d "$CACHE" ] && [ ! -f "$CACHE/$2" ]; then
        cp "$WORK/$3" "$CACHE/$2"
    fi
}

# patch DIR NAME: RECIPES/patches/NAME applied to the source in DIR (a fix of
# ours to a library's source, said in the patch's first lines)
patch_source() {
    need patch
    patch -d "$1" -p1 --no-backup-if-mismatch < "$RECIPES/patches/$2"
}

# use_watcom: Open Watcom (the catalog's snapshot, the same pin) in /watcom: its
# Linux programs, headers and 32-bit libraries; WATCOM, INCLUDE and PATH set
WATCOM_URL=https://github.com/open-watcom/open-watcom-v2/releases/download/2026-11-01-Build/ow-snapshot.tar.xz
WATCOM_SHA256=89e90b7544cf3ea4a38124ec4c104a5027f31101405d7115c3f833daa465bb48
use_watcom() {
    need tar xz
    fetch "$WATCOM_URL" "$WATCOM_SHA256" watcom.tar.xz
    mkdir -p /watcom
    tar -xJf "$WORK/watcom.tar.xz" -C /watcom ./binl64 ./h ./lib386
    rm "$WORK/watcom.tar.xz"
    export WATCOM=/watcom INCLUDE=/watcom/h PATH="/watcom/binl64:$PATH"
}

# use_libcxx: where the macOS it builds for (macos-x64: 10.13) lacks what C++17 added to
# the system's C++ library (std::filesystem came with 10.15), LLVM's own, built here for
# that macOS, goes into the programs: CXX is then a compiler that takes it, else unset
LLVM_VERSION=19.1.7
LLVM_URL=https://github.com/llvm/llvm-project/releases/download/llvmorg-$LLVM_VERSION/llvm-project-$LLVM_VERSION.src.tar.xz
LLVM_SHA256=82401fea7b79d0078043f7598b835284d6650a75b93e64b6f761ea7b63097501
use_libcxx() {
    case "${MACOSX_DEPLOYMENT_TARGET:-}" in
        10.1[0-4]) ;;
        *) return 0 ;;
    esac
    local src="$WORK/llvm-project-$LLVM_VERSION.src" lib="$WORK/libcxx"
    fetch "$LLVM_URL" "$LLVM_SHA256" llvm.tar.xz
    tar -xJf "$WORK/llvm.tar.xz" -C "$WORK" "${src##*/}/runtimes" "${src##*/}/cmake" \
        "${src##*/}/llvm/cmake" "${src##*/}/llvm/utils" "${src##*/}/libcxx" \
        "${src##*/}/libcxxabi" "${src##*/}/libunwind"
    rm "$WORK/llvm.tar.xz"
    cmake -G Ninja -S "$src/runtimes" -B "$WORK/libcxx-build" -DCMAKE_BUILD_TYPE=Release \
        -DLLVM_ENABLE_RUNTIMES="libcxx;libcxxabi" -DCMAKE_INSTALL_PREFIX="$lib" \
        -DCMAKE_OSX_DEPLOYMENT_TARGET="$MACOSX_DEPLOYMENT_TARGET" \
        -DLIBCXX_ENABLE_SHARED=OFF -DLIBCXXABI_ENABLE_SHARED=OFF \
        -DLIBCXX_INCLUDE_TESTS=OFF -DLIBCXXABI_INCLUDE_TESTS=OFF \
        -DLIBCXX_INCLUDE_BENCHMARKS=OFF -DLIBCXXABI_USE_LLVM_UNWINDER=OFF \
        > "$WORK/libcxx.log" 2>&1 &&
        ninja -C "$WORK/libcxx-build" install-cxx install-cxxabi >> "$WORK/libcxx.log" 2>&1 ||
        { tail -40 "$WORK/libcxx.log"; exit 1; }
    mkdir -p "$WORK/libcxx-bin"
    printf '#!/bin/sh\nexec clang++ -nostdinc++ -isystem %s/include/c++/v1 "$@" %s\n' \
        "$lib" "-nostdlib++ $lib/lib/libc++.a $lib/lib/libc++abi.a -Wno-unused-command-line-argument" \
        > "$WORK/libcxx-bin/c++"
    chmod +x "$WORK/libcxx-bin/c++"
    CXX="$WORK/libcxx-bin/c++"
}

# use ARCHIVE SHA256 DIR: an archive built before (in OUT: DJGPP for the
# libraries, Allegro for JGMOD), checked against the digest the catalog
# pins for it, unpacked into DIR
use() {
    need tar xz
    echo "$2  $OUT/$1" | sha256sum -c -
    mkdir -p "$3"
    tar -xJf "$OUT/$1" -C "$3"
}
DJGPP_ARCHIVE=djgpp-12.2.0-linux-x64.tar.xz
DJGPP_SHA256=a80171c1c2b433a454b49fbe195f42125a975f5d9f7a8473c4a5a7a59aafa680

# wlib_create LIB DIR: Open Watcom's library LIB of the objects DIR/objects.lbc
# lists ("+name.obj" lines), reproducibly: wlib keeps each object's date (in
# its member's header and in a timestamp record it adds to it), so every
# object gets the release's (SOURCE_DATE_EPOCH) first; a library in ar's
# format (Allegro's: COFF objects in it) dates its symbol table now, so its
# header gets the release's too
wlib_create() {
    need coreutils
    find "$2" -name '*.obj' -exec touch -d "@$SOURCE_DATE_EPOCH" {} +
    (cd "$2" && wlib -q -b -n -c "$1" @objects.lbc)
    if [ "$(head -c 10 "$1")" = "$(printf '!<arch>\n/ ')" ]; then
        printf '%-12s' "$SOURCE_DATE_EPOCH" | dd of="$1" bs=1 seek=24 conv=notrunc 2> /dev/null
    fi
}

# rearchive LIB OUT: the DJGPP archive LIB again as OUT without dates or
# owners (ar's D), its members in the same order (needs DJGPP's ar in PATH)
rearchive() {
    rm -rf "$WORK/ar" && mkdir -p "$WORK/ar"
    (cd "$WORK/ar" && i586-pc-msdosdjgpp-ar x "$1" &&
        i586-pc-msdosdjgpp-ar Drcs "$2" $(i586-pc-msdosdjgpp-ar t "$1"))
}

# pack: $STAGE as OUT/$TOOL-$VERSION[-$REVISION]-$KIND.tar.xz, reproducibly; KIND is the
# host its programs run on (HOST), or "dos" for a library of DOS code
# (the same archive on every host). macOS's programs are signed again once
# stripped (ad hoc, as the linker signs them: Apple Silicon runs no other).
pack() {
    KIND="${KIND:-$HOST}"
    need tar xz file
    find "$STAGE" -type f -perm -u+x | while read -r f; do
        case "$(file -b "$f")" in
            ELF*)    strip --strip-all "$f" ;;
            Mach-O*) strip "$f" && codesign -f -s - "$f" 2> /dev/null ;;
        esac
    done
    # hard links (make install's gcc and gcc-12.2.0) as copies: the IDE's
    # installer takes no links (D-054)
    tar --sort=name --owner=0 --group=0 --numeric-owner --mtime='@0' --hard-dereference \
        --format=gnu -C "$STAGE" -cf "$WORK/out.tar" .
    xz -9e -T1 --check=crc64 -c "$WORK/out.tar" \
        > "$OUT/$TOOL-$VERSION${REVISION:+-$REVISION}-$KIND.tar.xz"
}
