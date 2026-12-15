# scripts/ride51-tools/sgdk.sh - SGDK, Stephane Dallongeville's Mega Drive C library (MIT
# license): the release's headers, its library (libmd.a, and libmd_debug.a with its
# checks and KDebug's messages), its boot (src/boot/sega.s, rom_head.c) and its linker's
# script (md.ld), as its authors build them with GCC 13.2.0, RIDE51's m68k-elf. The
# release is a 7-Zip archive of every host's tools (Windows's programs, Java's): the IDE
# installs only what it needs, so this recipe repacks those files as they are. Its
# resource compiler (rescomp, Java) is not taken: imgconv makes the resources (D-149).
#
# One archive for every host (68000 code): inc/, res/libres.h, lib/, src/boot/, md.ld,
# license.txt.
TOOL=sgdk
VERSION=2.11
KIND=m68k    # the 68000's code: one archive for every host
export SOURCE_DATE_EPOCH=1743631736   # 2025-04-02, the release
need 7zip
fetch "https://github.com/Stephane-D/SGDK/releases/download/v$VERSION/sgdk211.7z" \
    5cc704b7e3a15183c33e721a1d7f84c067cf78808754556d03bb14764df51437 sgdk.7z
7z x -y -bd -o"$WORK/sgdk" "$WORK/sgdk.7z" inc res/libres.h lib/libmd.a lib/libmd_debug.a \
    src/boot md.ld license.txt > "$WORK/7z.log" || { tail -20 "$WORK/7z.log"; exit 1; }
cp -r "$WORK/sgdk/inc" "$WORK/sgdk/lib" "$WORK/sgdk/md.ld" "$WORK/sgdk/license.txt" "$STAGE/"
mkdir -p "$STAGE/res" "$STAGE/src"
cp "$WORK/sgdk/res/libres.h" "$STAGE/res/"
cp -r "$WORK/sgdk/src/boot" "$STAGE/src/"
find "$STAGE" -type f -exec chmod 644 {} +
find "$STAGE" -type d -exec chmod 755 {} +
pack
