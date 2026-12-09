# scripts/ride51-tools/asm6f.sh - asm6f, loopy's ASM6 6502 assembler with freem's and
# others' changes for the NES (free software: "use, modify, and / or redistribute any
# part ... in any fashion"). Its authors publish Windows builds and the source; the
# SHA-256 is of GitHub's tarball of the tag as fetched on 2026-12-07.
TOOL=asm6f
VERSION=1.6_f03
export SOURCE_DATE_EPOCH=1737998445   # 2025-01-27, the release
need build-base
fetch "https://github.com/freem/asm6f/archive/refs/tags/v$VERSION.tar.gz" \
    bc9c8e20aa800f4dfba10fcbeb7e7dba7265b3a7ea96f5a5088db3347ddae7c8 asm6f.tar.gz
tar -xzf "$WORK/asm6f.tar.gz" -C "$WORK"
cd "$WORK/asm6f-$VERSION"
mkdir -p "$STAGE/bin"
cc -O2 $STATIC asm6f.c -o "$STAGE/bin/asm6f"
static_check "$STAGE/bin/asm6f"
cp readme.txt readme-original.txt "$STAGE/"
pack
