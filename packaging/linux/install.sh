#!/usr/bin/env bash
# Builds ProjectManga and installs it for the current user, without sudo:
#   ~/.local/bin/projectmanga                                          the app
#   ~/.local/share/icons/hicolor/scalable/apps/<app id>.svg            its icon
#   ~/.local/share/applications/<app id>.desktop                       its launcher entry
# PREFIX=/some/folder packaging/linux/install.sh installs under that folder instead of ~/.local.
# The sync server and key come from keys/sync.env in the project folder (copy it there from your
# backup). The app needs Qt 6 and OpenSSL (for HTTPS) from the system at run time.
set -euo pipefail

here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
root="$(cd "$here/../.." && pwd)"
prefix="${PREFIX:-$HOME/.local}"
id="io.github.chandandasgit.ProjectManga"
build="$root/build/release"

sync="$root/keys/sync.env"
if [ ! -f "$sync" ]; then
    echo "No keys/sync.env: copy it from your backup into $root/keys/" >&2
    exit 1
fi
server="$(sed -n 's/^PROJECTMANGA_SYNC_SERVER=//p' "$sync")"
key="$(sed -n 's/^PROJECTMANGA_SYNC_KEY=//p' "$sync")"

echo "Building ProjectManga (Release) in $build ..."
cmake -S "$root" -B "$build" -G Ninja -DCMAKE_BUILD_TYPE=Release \
      "-DPROJECTMANGA_SYNC_SERVER=$server" "-DPROJECTMANGA_SYNC_KEY=$key" > /dev/null
cmake --build "$build" --target appProjectManga

echo "Installing under $prefix ..."
install -Dm755 "$build/appProjectManga" "$prefix/bin/projectmanga"
install -Dm644 "$root/resources/icons/icon.svg" "$prefix/share/icons/hicolor/scalable/apps/$id.svg"
# The launcher runs the installed app by its full path, so ~/.local/bin need not be on PATH.
entry="$(mktemp)"
trap 'rm -f "$entry"' EXIT
sed "s|^Exec=.*|Exec=$prefix/bin/projectmanga|" "$here/$id.desktop" > "$entry"
install -Dm644 "$entry" "$prefix/share/applications/$id.desktop"

if command -v update-desktop-database > /dev/null; then
    update-desktop-database -q "$prefix/share/applications" || true
fi
if command -v gtk-update-icon-cache > /dev/null; then
    gtk-update-icon-cache -q -t "$prefix/share/icons/hicolor" || true
fi

echo "Installed. Start it from your launcher (ProjectManga) or run $prefix/bin/projectmanga"
