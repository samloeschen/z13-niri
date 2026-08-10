#!/usr/bin/env bash
set -euo pipefail

output=${1:?usage: build-squeekboard.sh OUTPUT}
repo_dir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
source_dir="$repo_dir/build/squeekboard-latched-src"
patch_file="$repo_dir/patches/squeekboard-latched-visibility.patch"
revision=15569da021824b6da5c337ba9875c5002158f43e
url=https://gitlab.gnome.org/World/Phosh/squeekboard.git

if [ ! -d "$source_dir/.git" ]; then
    git clone "$url" "$source_dir"
fi
git -C "$source_dir" fetch --depth 1 origin "$revision"
git -C "$source_dir" checkout --detach "$revision"
git -C "$source_dir" restore --source "$revision" -- src/state.rs
git -C "$source_dir" apply "$patch_file"

meson setup --wipe "$source_dir/_build" "$source_dir" \
    --buildtype=release \
    --prefix=/usr \
    -Ddepdatadir=/usr/share/squeekboard
meson compile -C "$source_dir/_build"
install -Dm755 "$source_dir/_build/src/squeekboard" "$output"
