#!/usr/bin/env bash
set -euo pipefail

output=${1:?usage: build-lisgd.sh OUTPUT}
repo_dir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
source_dir="$repo_dir/build/lisgd-niri-src"
patch_file="$repo_dir/patches/lisgd-niri-spawn.patch"
revision=8f89c7e4b1b0bc19a5140a5b59948f0f75a0e7a4
url=https://github.com/JLCareglio/lisgd-niri.git

if [ ! -d "$source_dir/.git" ]; then
    git clone "$url" "$source_dir"
fi
git -C "$source_dir" fetch --depth 1 origin "$revision"
git -C "$source_dir" checkout --detach "$revision"
if ! git -C "$source_dir" apply --reverse --check "$patch_file" 2>/dev/null; then
    git -C "$source_dir" apply "$patch_file"
fi
make -C "$source_dir" clean
make -C "$source_dir"
install -Dm755 "$source_dir/lisgd" "$output"
