# ProjectManga

A manga and novel reader for Linux, Android and Windows, with a Qt 6 / QML interface and a pure
C++ backend.

- **Discover**: search MangaDex, browse shelves and tags, and open a series' details and chapters
- **Library**: the series you follow, with a badge when new chapters come out (checked daily, and
  at the estimated release time when one can be guessed)
- **Reader**: page-by-page or scrolling, full screen, with a page-curl effect; picks up where you
  left off
- **Novels**: books from Standard Ebooks and Project Gutenberg, read in the app with adjustable
  text settings
- **Add Site**: add any other site by the address of its chapter-list page; the app guesses the
  title, chapters and pages from the HTML
- Optional **sync** of the library and reading places with your own server, or directly between
  devices on the same Wi-Fi

## Install

### Your keys

Both install scripts read your keys from `keys/` in the project folder. Git never stores that
folder, so after a fresh clone copy the two files back from your backup:

- `keys/sync.env`: the sync server and its key, two lines:

  ```
  PROJECTMANGA_SYNC_SERVER=https://<your server>
  PROJECTMANGA_SYNC_KEY=<your key>
  ```

- `keys/projectmanga-release.jks`: the Android signing key (only the APK needs it). Android only
  updates the app with an APK signed by this same key.

If a file is missing, the script stops and says which one to copy in. The key ends up inside the
built apps, so don't share them (APK, binaries).

#### Connecting to your sync server

Without a backup, write `keys/sync.env` with your server's address and key:

```
mkdir -p keys
cat > keys/sync.env <<'EOF'
PROJECTMANGA_SYNC_SERVER=https://<your server address>
PROJECTMANGA_SYNC_KEY=<the key your server was set up with>
EOF
```

- The address is the server's full address, with `https://` and the port if it has one, and no
  trailing `/`.
- The key must be exactly the one the server checks.
- Build every device from the same file, or they won't sync with each other.
- The phone must reach the address (for example Tailscale on the phone).
- The address and key are built into the app: after changing the file, run `install.sh` or
  `make-apk.sh` again.

#### Creating the signing key

Without a backup, create a new signing key (`keytool` comes with the JDK):

```
keytool -genkeypair -keystore keys/projectmanga-release.jks -alias projectmanga \
        -keyalg RSA -keysize 4096 -validity 10000
```

- The alias must be `projectmanga`; `make-apk.sh` signs with it.
- `make-apk.sh` asks for the password, or reads it from `KEYSTORE_PASSWORD`.
- Back up the file and its password. Without them, a phone can't update the app; it can only
  uninstall and reinstall it, which deletes the app's data on the phone.

### Linux

1. Install the dependencies (all of them to build; Qt and OpenSSL also to run):

   - **Fedora**

     ```sh
     sudo dnf install git gcc-c++ cmake ninja-build qt6-qtbase-devel qt6-qtdeclarative-devel \
                      qt6-qtshadertools-devel qt6-qtimageformats
     ```

   - **Arch Linux**

     ```sh
     sudo pacman -S --needed git base-devel cmake ninja qt6-base qt6-declarative qt6-shadertools \
                             qt6-imageformats
     ```

   - **Ubuntu, Debian**: their own Qt is too old; follow [Ubuntu](#ubuntu) or [Debian](#debian)
     below (Qt from the Qt Online Installer, then the `apt install` line and
     `export CMAKE_PREFIX_PATH=...` in the same terminal you install from). The installed app then
     uses that Qt folder: keep it where it is.

2. Get the code and put your keys in:

   ```sh
   git clone https://github.com/ChandanDasGIT/ProjectManga.git
   cd ProjectManga
   mkdir -p keys    # then copy sync.env from your backup into it
   ```

3. Build and install (no root needed):

   ```sh
   packaging/linux/install.sh
   ```

   It builds in `build/release/` and installs `~/.local/bin/projectmanga`, its launcher entry and
   its icon. Start **ProjectManga** from your app launcher.

To update: `git pull`, then `packaging/linux/install.sh` again. `packaging/linux/uninstall.sh`
removes the app, its launcher entry and its icon. The library and settings stay in
`~/.local/share/ProjectManga` either way.

### Android

1. Once: the tools in [Android build requirements](#android-build-requirements).
2. Put both key files in `keys/` (see [Your keys](#your-keys)).
3. Build and sign the APK:

   ```sh
   packaging/android/make-apk.sh
   ```

   It builds in `build/android/`, asks for the signing key's password and writes the signed
   `ProjectManga-<version>-arm64.apk` into the project folder.

4. Install it: with the phone connected over USB (USB debugging on),
   `adb install -r ProjectManga-*-arm64.apk`; or copy the APK to the phone, open it and allow
   installing from that app. Installing over the app keeps its library.

The phone must reach the sync server (for example Tailscale on the phone).

## Build requirements

ProjectManga needs **Qt 6.10 or newer** (Quick, Network, Shader Tools, and Image Formats for WebP
covers), CMake 3.21+, Ninja and a C++20 compiler. HTTPS uses the system's OpenSSL.

### Fedora

```sh
sudo dnf install gcc-c++ cmake ninja-build qt6-qtbase-devel qt6-qtdeclarative-devel \
                 qt6-qtshadertools-devel qt6-qtimageformats
```

### Arch Linux

```sh
sudo pacman -S --needed base-devel cmake ninja qt6-base qt6-declarative qt6-shadertools \
                        qt6-imageformats
```

### Ubuntu

Ubuntu's own Qt is too old (Ubuntu 26.04 has Qt 6.9), so install Qt with the
[Qt Online Installer](https://www.qt.io/download-qt-installer-oss) (free Qt account): choose
Qt 6.10 or newer, *Desktop* (gcc 64-bit), and under *Additional Libraries* *Qt Shader Tools* and
*Qt Image Formats*. Then the build tools and the libraries Qt needs:

```sh
sudo apt install build-essential cmake ninja-build libgl1-mesa-dev libxkbcommon-dev \
                 libxcb-cursor0 libssl3
```

and point CMake at that Qt before configuring (adjust the version):

```sh
export CMAKE_PREFIX_PATH=$HOME/Qt/6.11.2/gcc_64
```

### Debian

Debian's own Qt is too old as well (Debian 13 has Qt 6.8). Install Qt with the
[Qt Online Installer](https://www.qt.io/download-qt-installer-oss) exactly as for Ubuntu above,
then:

```sh
sudo apt install build-essential cmake ninja-build libgl1-mesa-dev libxkbcommon-dev \
                 libxcb-cursor0 libssl3t64
```

(on Debian 12 the last package is `libssl3`), and point CMake at that Qt:

```sh
export CMAKE_PREFIX_PATH=$HOME/Qt/6.11.2/gcc_64
```

## Building by hand

### Linux

A build for working on the app, next to the installed one:

```sh
cmake -S . -B build/desktop -G Ninja
cmake --build build/desktop --target appProjectManga
./build/desktop/appProjectManga
```

Sync stays off in it unless you add the two values from `keys/sync.env` to the first line, as
`-DPROJECTMANGA_SYNC_SERVER=...` and `-DPROJECTMANGA_SYNC_KEY=...`.

### Android build requirements

Qt 6.10+ for *Android arm64-v8a* and *Desktop* from the Qt Online Installer (with *Qt Shader Tools*
and *Qt Image Formats*); the Android SDK (platform 36, build-tools 36) and NDK (27) from Android
Studio's SDK Manager; a JDK (17 or newer). The OpenSSL libraries the APK needs are already in
`third_party/openssl/arm64-v8a`. Where Qt and the Android tools are is set with
`QT_ANDROID_ARM64`, `QT_HOST_PATH`, `ANDROID_SDK_ROOT` and `ANDROID_NDK_ROOT` (see the top of
`packaging/android/make-apk.sh` for the defaults).

### Windows

Not tested yet. Install Qt 6.10+ with the Qt Online Installer: *MinGW 64-bit* (with *Qt Shader
Tools* and *Qt Image Formats*), plus *MinGW*, *CMake* and *Ninja* under Developer and Designer
Tools. In the "Qt 6.x (MinGW 64-bit)" command prompt, from the project folder:

```bat
cmake -S . -B build -G Ninja -DCMAKE_BUILD_TYPE=Release ^
      -DPROJECTMANGA_SYNC_SERVER=https://<your server> -DPROJECTMANGA_SYNC_KEY=<your key>
cmake --build build --target appProjectManga
windeployqt --qmldir . build\appProjectManga.exe
build\appProjectManga.exe
```

`windeployqt` copies the Qt libraries next to the app, so the `build` folder then runs on its own.
HTTPS needs OpenSSL 3 (`libssl-3-x64.dll`, `libcrypto-3-x64.dll`) next to the app or on `PATH`;
the Qt Online Installer offers it under Developer and Designer Tools. The library lives in
`%LOCALAPPDATA%\ProjectManga`.

## Tests

```sh
cmake --build build/desktop --target backendtests wrappertests
./build/desktop/backendtests     # every backend test; ./build/desktop/backendtests library runs one group
./build/desktop/wrappertests     # the Qt wrappers against a local test server
```

The tests need no internet and use throwaway folders.

## Layout

The code has three tiers, with the same folder names in each:

- `backend/`: plain C++20, no Qt (sources, library, update checks, sync), built as the
  `mangacore` library
- `wrapper/`: Qt C++ that hands the backend to QML
- `frontend/`: the QML interface

`third_party/openssl/` holds OpenSSL (Apache 2.0) for Android's HTTPS.

## Licence

GPL-3.0; see [LICENSE](LICENSE).
