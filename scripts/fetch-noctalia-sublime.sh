#!/usr/bin/env bash
set -euo pipefail

output_dir=${1:?usage: fetch-noctalia-sublime.sh OUTPUT_DIR}
repo_dir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
source_dir="$repo_dir/build/noctalia-sublime-src"
revision=2d1acbd07c520a46dda39407ea7769655a133f19
url=https://github.com/samloeschen/noctalia-sublime.git

if [ ! -d "$source_dir/.git" ]; then
    git clone "$url" "$source_dir"
fi
git -C "$source_dir" fetch --depth 1 origin "$revision"
git -C "$source_dir" checkout --detach "$revision"

install -Dm644 "$source_dir/Noctalia.sublime-color-scheme" \
    "$output_dir/Noctalia.sublime-color-scheme"
install -Dm644 "$source_dir/Noctalia.sublime-theme" \
    "$output_dir/Noctalia.sublime-theme"
install -Dm644 "$source_dir/output-path.sh" "$output_dir/output-path.sh"
