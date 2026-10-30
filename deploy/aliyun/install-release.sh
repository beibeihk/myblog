#!/usr/bin/env bash
set -euo pipefail

release=${1:?usage: install-release.sh RELEASE_ID ARCHIVE}
archive=${2:?usage: install-release.sh RELEASE_ID ARCHIVE}
[[ "$release" =~ ^[0-9]{8}T[0-9]{6}Z-[a-f0-9]{7,40}$ ]] || exit 2
base=/srv/huangkun-blog
target="$base/releases/$release"
test -f "$archive"
test ! -e "$target"
mkdir -p "$target/myblog" /etc/huangkun-blog /var/log/huangkun-blog
tar -xzf "$archive" -C "$target/myblog"
test -s "$target/myblog/index.html"
test -s "$target/myblog/archives/index.html"
test -s "$target/myblog/resume/index.html"
test -s "$target/myblog/local-search.xml"
chmod -R u=rwX,go=rX "$target"

# Release directories are immutable. Keep the previous target for rollback.
if test -L "$base/current"; then
    readlink "$base/current" > "$base/previous-release.txt"
elif test -e "$base/current"; then
    echo 'Refusing to replace a non-symlink current directory' >&2
    exit 3
fi
ln -s "$target" "$base/current-$release"
mv -Tf "$base/current-$release" "$base/current"
printf '%s\n' "$release" > "$base/current-release.txt"
printf 'Installed release %s\n' "$release"
