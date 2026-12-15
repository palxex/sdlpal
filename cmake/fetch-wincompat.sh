#!/usr/bin/env bash
#
# Restores the VC-LTL and YY-Thunks NuGet packages into packages/, in the
# layout the old MSVC solution's "nuget restore win32\\sdlpal.sln" produced,
# so the CMake build can find them (see cmake/PALWinCompat.cmake).
#
# Downloads the .nupkg directly, so no NuGet or Mono installation is
# needed. Skips packages that are already present, so a restore cache can
# be reused.

set -euo pipefail

cd "$(dirname "$0")/.."

PACKAGES=packages

# Must stay in sync with cmake/PALWinCompat.cmake. These are the latest
# stable releases of the two packages.
VCLTL_VERSION=5.3.1
YYTHUNKS_VERSION=1.2.3

# extract_nupkg <nupkg> <dest>
extract_nupkg() {
    local nupkg=$1 dest=$2
    if command -v python3 >/dev/null 2>&1; then
        local python=python3
    elif command -v python >/dev/null 2>&1; then
        local python=python
    else
        echo "No python interpreter found to unpack $nupkg" >&2
        return 1
    fi
    "$python" - "$nupkg" "$dest" <<'PYEOF'
import os, sys, zipfile
nupkg, dest = sys.argv[1], sys.argv[2]
with zipfile.ZipFile(nupkg) as archive:
    for entry in archive.infolist():
        # The NuGet feed adds directory entries with backslashes; keep the
        # path layout the packages themselves use.
        target = os.path.join(dest, *entry.filename.replace("\\", "/").split("/"))
        if entry.is_dir():
            os.makedirs(target, exist_ok=True)
            continue
        os.makedirs(os.path.dirname(target), exist_ok=True)
        with open(target, "wb") as out, archive.open(entry) as src:
            out.write(src.read())
PYEOF
}

# fetch_package <name> <version>
fetch_package() {
    local name=$1 version=$2
    local dir="$PACKAGES/$name/$version"
    if [ -d "$dir/build" ]; then
        echo "$name $version already restored"
        return
    fi
    local url="https://www.nuget.org/api/v2/package/$name/$version"
    local tmp
    tmp=$(mktemp -d)
    echo "Downloading $name $version"
    curl -fsSL "$url" -o "$tmp/$name.nupkg"
    mkdir -p "$dir"
    # Extract with Python's zipfile module: unzip is not in the Windows
    # images, and GNU tar refuses zip input.
    extract_nupkg "$tmp/$name.nupkg" "$dir"
    rm -rf "$tmp"
}

fetch_package VC-LTL "$VCLTL_VERSION"
fetch_package YY-Thunks "$YYTHUNKS_VERSION"
