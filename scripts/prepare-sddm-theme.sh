#!/usr/bin/env bash
set -euo pipefail

repo_dir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
source_dir="$repo_dir/build/sddm-noctalia-src"
patch_file="$repo_dir/patches/sddm-noctalia-header-width.patch"
revision=0e571005de1ea330f945a85268ade24576801aa8
url=https://github.com/Vorxiu/sddm-noctalia.git

if [ ! -d "$source_dir/.git" ]; then
    git clone "$url" "$source_dir"
fi
git -C "$source_dir" fetch --depth 1 origin "$revision"
git -C "$source_dir" checkout --detach "$revision"
git -C "$source_dir" restore --source "$revision" -- Main.qml
git -C "$source_dir" apply "$patch_file"
