#!/usr/bin/env bash
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "$0")/.." && pwd)"
TMP_DIR="${TMP_DIR:-/tmp/artrefai_setup}"
ANDROID_HOME="${ANDROID_HOME:-/opt/android-sdk}"
ANDROID_NDK_VERSION="${ANDROID_NDK_VERSION:-27.2.12479018}"
DRIVE_FILE_ID="${DRIVE_FILE_ID:-1_DpRKhVDthyNlbjBpWU_2BSI9dE2UljK}"

mkdir -p "$TMP_DIR"
cd "$TMP_DIR"

echo "[1/6] Downloading ArtRefAI source zip from Google Drive"
curl -fL "https://drive.google.com/uc?export=download&confirm=t&id=${DRIVE_FILE_ID}" -o ArtRef.zip
file ArtRef.zip | tee /tmp/artref_filetype.txt
if ! grep -q "Zip archive data" /tmp/artref_filetype.txt; then
  echo "ERROR: Download was not a zip archive" >&2
  exit 1
fi

echo "[2/6] Extracting and importing into repo"
rm -rf "$TMP_DIR/artref_extracted"
unzip -q ArtRef.zip -d "$TMP_DIR/artref_extracted"
cp -r "$TMP_DIR"/artref_extracted/*/. "$REPO_ROOT"/

echo "[3/6] Installing Android toolchain deps"
sudo apt-get update -qq
sudo apt-get install -y openjdk-17-jdk-headless unzip wget git cmake ninja-build
mkdir -p "$ANDROID_HOME/cmdline-tools"
wget -q -P /tmp https://dl.google.com/android/repository/commandlinetools-linux-11076708_latest.zip
unzip -q /tmp/commandlinetools-linux-11076708_latest.zip -d "$ANDROID_HOME/cmdline-tools"
mv "$ANDROID_HOME/cmdline-tools/cmdline-tools" "$ANDROID_HOME/cmdline-tools/latest"

export ANDROID_HOME
export ANDROID_NDK_HOME="$ANDROID_HOME/ndk/$ANDROID_NDK_VERSION"
export PATH="$PATH:$ANDROID_HOME/cmdline-tools/latest/bin:$ANDROID_HOME/platform-tools"

yes | sdkmanager --licenses
sdkmanager "platform-tools" "platforms;android-35" "build-tools;35.0.0" "ndk;$ANDROID_NDK_VERSION"

echo "[4/6] Building stable-diffusion.cpp Android shared library"
cd "$TMP_DIR"
rm -rf sd_cpp
git clone --recursive https://github.com/leejet/stable-diffusion.cpp sd_cpp
cd sd_cpp
cmake -B build-android \
  -DCMAKE_TOOLCHAIN_FILE="$ANDROID_NDK_HOME/build/cmake/android.toolchain.cmake" \
  -DANDROID_ABI=arm64-v8a \
  -DANDROID_PLATFORM=android-26 \
  -DSD_BUILD_SHARED_LIBS=ON \
  -DCMAKE_BUILD_TYPE=Release
cmake --build build-android --config Release -j"$(nproc)"

mkdir -p "$REPO_ROOT/app/src/main/jniLibs/arm64-v8a"
mkdir -p "$REPO_ROOT/app/src/main/cpp"
cp build-android/libstable-diffusion.so "$REPO_ROOT/app/src/main/jniLibs/arm64-v8a/"
cp stable-diffusion.h "$REPO_ROOT/app/src/main/cpp/"

echo "[5/6] Building APK"
cd "$REPO_ROOT"
./gradlew assembleRelease || ./gradlew assembleDebug
mkdir -p /mnt/user-data/outputs
if [[ -f app/build/outputs/apk/release/app-release-unsigned.apk ]]; then
  cp app/build/outputs/apk/release/app-release-unsigned.apk /mnt/user-data/outputs/ArtRefAI-on-device.apk
else
  cp app/build/outputs/apk/debug/app-debug.apk /mnt/user-data/outputs/ArtRefAI-on-device.apk
fi

echo "[6/6] Done: /mnt/user-data/outputs/ArtRefAI-on-device.apk"
