# scripts/ride51-tools/openwatcom.sh - Open Watcom's macOS programs (Sybase Open
# Watcom Public License), for macOS only: the snapshot the catalog pins has them, but
# built for macOS 12. Built here from the source of the same snapshot (its tag) for the
# macOS this host builds for, with clang, as its authors' CI builds them (the
# bootstrap's wmake and builder, then "builder rel"); what every host shares (headers,
# DOS libraries, the DOS extenders) is the snapshot's own, as the catalog keeps it for
# the other hosts. The SHA-256 of the source is the one it had on 2026-12-08.
#
# The archive is the snapshot's layout: bino64/ (Intel) or armo64/ (Apple Silicon)
# with the programs, and eddat/, h/, lib286/, lib386/, binw/'s extenders, the licence.
TOOL=openwatcom
VERSION=2026-11-01
export SOURCE_DATE_EPOCH=1793491200   # 2026-11-01, the snapshot
case "$HOST" in
    macos-x64)   BIN=bino64 ;;
    macos-arm64) BIN=armo64 ;;
    *) echo "openwatcom.sh builds macOS's programs only" >&2; exit 1 ;;
esac
fetch "https://github.com/open-watcom/open-watcom-v2/archive/refs/tags/$VERSION-Build.tar.gz" \
    0ebeb7b5383300fcd2f8f73d3b271ca4d311d18eae1da7a387adf676aa840c45 ow-src.tgz
fetch "$WATCOM_URL" "$WATCOM_SHA256" ow-snapshot.tar.xz
tar -xzf "$WORK/ow-src.tgz" -C "$WORK"
rm "$WORK/ow-src.tgz"
export OWROOT="$WORK/open-watcom-v2-$VERSION-Build"
export OWTOOLS=CLANG OWDOCBUILD=0 OWNOWGML=1 OWDISTRBUILD=0 OWOBJDIR=binbuild
cd "$OWROOT"
set +u   # its scripts read variables that may be unset
. ./cmnvars.sh
{
    mkdir -p "build/$OWOBJDIR" "bld/wmake/$OWOBJDIR" "bld/builder/$OWOBJDIR" &&
    (cd "bld/wmake/$OWOBJDIR" && make -f ../posmake TARGETDEF=-D__OSX__) &&
    (cd "bld/builder/$OWOBJDIR" && "$OWROOT/build/$OWOBJDIR/wmake" -f ../preboot) &&
    (cd bld && builder boot && builder rel)
} > "$WORK/build.log" 2>&1 ||
    { cp "$WORK/build.log" "$OUT/openwatcom-build.log"; tail -60 "$WORK/build.log"; exit 1; }
set -u
test -x "rel/$BIN/wcl"
cp -R "rel/$BIN" "$STAGE/"
static_check "$STAGE/$BIN"/*
tar -xJf "$WORK/ow-snapshot.tar.xz" -C "$STAGE" ./eddat ./h ./lib286 ./lib386 ./license.txt \
    ./readme.txt ./binw/dos4gw.exe ./binw/dos4gw.doc ./binw/pmodew.exe ./binw/pmodew.doc
rm "$WORK/ow-snapshot.tar.xz"
# a DOS program built with what the archive holds
printf '#include <stdio.h>\nint main(void) { printf("HOLA\\n"); return 0; }\n' > "$WORK/h.c"
(cd "$WORK" && WATCOM="$STAGE" INCLUDE="$STAGE/h" PATH="$STAGE/$BIN:$PATH" \
    wcl -q -bt=dos -fe=h.exe h.c)
test -s "$WORK/h.exe"
pack
