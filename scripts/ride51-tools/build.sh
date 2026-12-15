#!/usr/bin/env bash
# scripts/ride51-tools/build.sh - Builds the tools RIDE51 offers from its own
# repository, ride51-tools (D-054): those whose authors publish no build
# for a host. Each is built from its official source: on Linux linked
# statically in an Alpine container (musl), so it runs on any Linux
# distribution; on macOS on the computer itself (GitHub's runners: the
# workflow .github/workflows/macos-tools.yml of ride51-tools), for the
# macOS it runs (Intel: from 10.13; Apple Silicon: from 11), needing
# only the system's libraries.
#
# Usage: scripts/ride51-tools/build.sh [tool...]     (default: every tool)
#   tools: nasm sjasmplus z88dk djgpp allegro jgmod mikmod cc65 asm6f pvsneslib mads m68k-elf sgdk gbdk (the libraries after
#   djgpp, jgmod after allegro: they are built with them)
#
# Output: build/ride51-tools/<tool>-<version>-<host>.tar.xz (host: linux-x64,
# macos-x64, macos-arm64; a library of
# DOS code, Allegro: <tool>-<version>-dos.tar.xz) and its
# .sha256, ready to be published: both are committed, as they are, at the
# root of the repository ride51-tools and pushed by the user (an archive
# already there is never replaced: a new version is a new file); the
# catalog (data/catalog/tools/<tool>.json, libraries/<library>.json, D-097)
# pins the SHA-256 printed at the end
# and downloads https://github.com/area51bis/ride51-tools/raw/main/<file>.
#
# The archives are reproducible: names sorted, owner 0, one date, the same
# xz settings, so building again gives the same bytes. Sources are checked
# against the SHA-256 pinned in the recipes before anything is built.
#
# Needs the network to fetch the sources and, on Linux, podman (or docker:
# CONTAINER=docker) and the Alpine packages. On macOS: Xcode's command line
# tools and Homebrew's coreutils, gnu-tar, gnu-sed, findutils, grep, gawk,
# make, xz, bison, flex, texinfo, m4, autoconf, automake, libtool,
# pkg-config, cmake, boost and subversion, GNU's first in PATH (their gnubin directories).
set -euo pipefail

HERE="$(cd "$(dirname "$0")" && pwd)"
ROOT="$(cd "$HERE/../.." && pwd)"
OUT="$ROOT/build/ride51-tools"
CACHE="$ROOT/build/ride51-tools-cache"   # sources fetched, by their SHA-256 (common.sh's fetch)
IMAGE="docker.io/library/alpine:3.20"
CONTAINER="${CONTAINER:-podman}"
TOOLS=("$@")
if [ ${#TOOLS[@]} -eq 0 ]; then
    TOOLS=(nasm sjasmplus z88dk djgpp allegro jgmod mikmod cc65 asm6f pvsneslib mads m68k-elf sgdk gbdk)
fi

mkdir -p "$OUT" "$CACHE"
for tool in "${TOOLS[@]}"; do
    recipe="$HERE/$tool.sh"
    if [ ! -f "$recipe" ]; then
        echo "no recipe for $tool ($recipe)" >&2
        exit 1
    fi
    echo "== $tool"
    if [ "$(uname -s)" = Darwin ]; then
        rm -rf "$ROOT/build/ride51-tools-work"
        RECIPES="$HERE" OUT="$OUT" CACHE="$CACHE" WORK="$ROOT/build/ride51-tools-work/work" \
            STAGE="$ROOT/build/ride51-tools-work/stage" \
            bash -euc ". \"\$RECIPES/common.sh\"; . \"\$RECIPES/$tool.sh\""
    else
        "$CONTAINER" run --rm -v "$HERE:/recipes:ro,Z" -v "$OUT:/out:Z" -v "$CACHE:/cache:Z" \
            "$IMAGE" sh -euc ". /recipes/common.sh; . /recipes/$tool.sh"
    fi
done
echo "== archives"
(cd "$OUT" && for f in *.tar.xz; do sha256sum "$f" | tee "$f.sha256"; ls -l "$f" | awk '{print "   " $5 " bytes"}'; done)
