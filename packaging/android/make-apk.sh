#!/usr/bin/env bash
# Builds the Android app for arm64 phones and signs it with your release key:
#   ProjectManga-<version>-arm64.apk in the project folder (it builds in build/android)
# It needs two files in keys/ in the project folder (copy them there from your backup):
#   keys/sync.env                    the sync server and key
#   keys/projectmanga-release.jks    the signing key (alias projectmanga); apksigner asks for its
#                                    password (or set KEYSTORE_PASSWORD)
# Android only updates the app with an APK signed by the same key.
#
# Where Qt and Android's tools are: QT_ANDROID_ARM64, QT_HOST_PATH, ANDROID_SDK_ROOT, ANDROID_NDK_ROOT
# (defaults: ~/Qt/6.11.2/android_arm64_v8a, ~/Qt/6.11.2/gcc_64, ~/Android/Sdk and its newest NDK).
set -euo pipefail

here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
root="$(cd "$here/../.." && pwd)"
build="${BUILD_DIR:-$root/build/android}"
qt="${QT_ANDROID_ARM64:-$HOME/Qt/6.11.2/android_arm64_v8a}"
host="${QT_HOST_PATH:-$HOME/Qt/6.11.2/gcc_64}"
sdk="${ANDROID_SDK_ROOT:-$HOME/Android/Sdk}"
ndk="${ANDROID_NDK_ROOT:-$(ls -d "$sdk"/ndk/* | sort -V | tail -1)}"
tools="$(ls -d "$sdk"/build-tools/* | sort -V | tail -1)"
keystore="$root/keys/projectmanga-release.jks"
alias="projectmanga"
sync="$root/keys/sync.env"

for needed in "$sync" "$keystore"; do
    if [ ! -f "$needed" ]; then
        echo "No keys/$(basename "$needed"): copy it from your backup into $root/keys/" >&2
        exit 1
    fi
done
server="$(sed -n 's/^PROJECTMANGA_SYNC_SERVER=//p' "$sync")"
key="$(sed -n 's/^PROJECTMANGA_SYNC_KEY=//p' "$sync")"

options=(-DCMAKE_BUILD_TYPE=Release "-DANDROID_SDK_ROOT=$sdk" "-DANDROID_NDK_ROOT=$ndk" "-DQT_HOST_PATH=$host"
         "-DPROJECTMANGA_SYNC_SERVER=$server" "-DPROJECTMANGA_SYNC_KEY=$key")

echo "Building the APK in $build ..."
"$qt/bin/qt-cmake" -S "$root" -B "$build" -G Ninja "${options[@]}" > /dev/null
cmake --build "$build" --target apk

version="$(sed -n 's/^project(ProjectManga VERSION \([0-9.]*\).*/\1/p' "$root/CMakeLists.txt")"
unsigned="$build/android-build/build/outputs/apk/release/android-build-release-unsigned.apk"
out="$root/ProjectManga-$version-arm64.apk"
aligned="$(mktemp --suffix=.apk)"
trap 'rm -f "$aligned"' EXIT

echo "Signing with $keystore ($alias) ..."
"$tools/zipalign" -f -p 4 "$unsigned" "$aligned"
passwords=()
if [ -n "${KEYSTORE_PASSWORD:-}" ]; then
    passwords=(--ks-pass env:KEYSTORE_PASSWORD --key-pass env:KEYSTORE_PASSWORD)
fi
"$tools/apksigner" sign --ks "$keystore" --ks-key-alias "$alias" "${passwords[@]}" --out "$out" "$aligned"
"$tools/apksigner" verify "$out"

echo "Signed: $out"
echo "Install it on a phone connected over USB: adb install -r \"$out\""
