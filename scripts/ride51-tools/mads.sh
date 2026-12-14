# scripts/ride51-tools/mads.sh - MADS (Mad-Assembler), the Atari scene's 6502 and 65816
# assembler, by Tomasz Biela (MIT License). Its authors keep the source and a 32-bit Windows
# program in the repository, no other host's: every host is built here, from the release's
# tag, with Free Pascal 3.2.2 as its README says (fpc -Mdelphi -O3 mads.pas): Linux with
# Free Pascal's own build (its programs need no C library: static) and, beside it, Windows
# x64 by the same compiler (-Twin64, its internal linker) on the RTL built here for win64
# from Free Pascal's source; macOS on the computer, with Homebrew's
# fpc. Every host's with our crt unit (patches/mads-crt.pas: MADS's colors left out; Free
# Pascal's breaks its messages at 80 columns). The SHA-256s are of GitHub's tarball of the
# tag and Free Pascal's files, fetched on 2026-12-14.
TOOL=mads
VERSION=2.1.9
export SOURCE_DATE_EPOCH=1791196779   # 2026-10-05, the release
fetch "https://github.com/tebe6502/Mad-Assembler/archive/refs/tags/$VERSION.tar.gz" \
    4e664cc7756a9ec5d5c925ae3b31f26b451fd69ea69e9256ddae2f576298eed7 mads.tar.gz
tar -xzf "$WORK/mads.tar.gz" -C "$WORK"
SRC="$WORK/Mad-Assembler-$VERSION"
mkdir -p "$WORK/crt"
cp "$RECIPES/patches/mads-crt.pas" "$WORK/crt/crt.pas"
FPCFLAGS="-Mdelphi -O3 -Xs -XX -CX"
case "$HOST" in
    linux-*)
        need make binutils
        fetch "https://downloads.freepascal.org/fpc/dist/3.2.2/x86_64-linux/fpc-3.2.2.x86_64-linux.tar" \
            5adac308a5534b6a76446d8311fc340747cbb7edeaacfe6b651493ff3fe31e83 fpc.tar
        FPC="$WORK/fpc"
        mkdir -p "$FPC"
        tar -xf "$WORK/fpc.tar" -C "$WORK"
        tar -xf "$WORK/fpc-3.2.2.x86_64-linux/binary.x86_64-linux.tar" -C "$WORK"
        tar -xzf "$WORK/base.x86_64-linux.tar.gz" -C "$FPC"
        PPC="$FPC/lib/fpc/3.2.2/ppcx64"
        UNITS="$FPC/lib/fpc/3.2.2/units"
        mkdir -p "$STAGE/bin" "$WORK/out"
        "$PPC" $FPCFLAGS -Fu"$UNITS/x86_64-linux/*" -Fu"$WORK/crt" -FU"$WORK/out" \
            -o"$STAGE/bin/mads" "$SRC/mads.pas"
        static_check "$STAGE/bin/mads"
        ;;
    macos-*)
        mkdir -p "$STAGE/bin" "$WORK/out"
        case "$HOST" in
            macos-x64)   MIN=-WM10.13 ;;
            macos-arm64) MIN=-WM11.0 ;;
        esac
        fpc $FPCFLAGS $MIN -Fu"$WORK/crt" -FU"$WORK/out" -o"$STAGE/bin/mads" "$SRC/mads.pas"
        static_check "$STAGE/bin/mads"
        ;;
esac
cp "$SRC/LICENSE" "$SRC/mads-usage.txt" "$STAGE/"
pack
case "$HOST" in macos-*) return ;; esac
# Windows: the RTL for win64 from Free Pascal's source, then mads.exe
fetch "https://downloads.freepascal.org/fpc/dist/3.2.2/source/fpc-3.2.2.source.tar.gz" \
    d542e349de246843d4f164829953d1f5b864126c5b62fd17c9b45b33e23d2f44 fpc-src.tar.gz
tar -xzf "$WORK/fpc-src.tar.gz" -C "$WORK"
FPCSRC="$WORK/fpc-3.2.2"
make -s -C "$FPCSRC/rtl" all OS_TARGET=win64 CPU_TARGET=x86_64 FPC="$PPC" \
    OPT="-Xs" > /dev/null
rm -r "$STAGE/bin" "$WORK/out" && mkdir -p "$STAGE/bin" "$WORK/out"
"$PPC" -Twin64 $FPCFLAGS -Fu"$FPCSRC/rtl/units/x86_64-win64" -Fu"$WORK/crt" -FU"$WORK/out" \
    -o"$STAGE/bin/mads.exe" "$SRC/mads.pas"
KIND=windows-x64 pack
