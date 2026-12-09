#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"
: "${ANDROID_NDK_HOME:?Set ANDROID_NDK_HOME to your Android NDK folder}"
: "${ANDROID_HOME:?Set ANDROID_HOME to your Android SDK folder}"
: "${JAVA_HOME:?Set JAVA_HOME to your JDK folder}"

RAYLIB_DIR="$ROOT/external/raylib"
if [ ! -d "$RAYLIB_DIR/.git" ]; then
  mkdir -p "$ROOT/external"
  git clone --depth 1 --branch 5.5 https://github.com/raysan5/raylib.git "$RAYLIB_DIR"
fi

HOST_TAG=linux-x86_64
TOOLCHAIN="$ANDROID_NDK_HOME/toolchains/llvm/prebuilt/$HOST_TAG"
API=33
export ANDROID_NDK="$ANDROID_NDK_HOME"

# Build raylib itself for the phone's 64-bit ARM architecture.
make -C "$RAYLIB_DIR/src" PLATFORM=PLATFORM_ANDROID ANDROID_ARCH=arm64 ANDROID_API_VERSION="$API" ANDROID_NDK="$ANDROID_NDK_HOME"

BUILD="$ROOT/android.neon_strike"
mkdir -p "$BUILD/obj/src" "$BUILD/assets"
rm -rf "$BUILD/assets/resources"
cp -R "$ROOT/resources" "$BUILD/assets/resources"

# Compile the C++ game module. The tiny C entry file is compiled by the Android makefile.
"$TOOLCHAIN/bin/aarch64-linux-android${API}-clang++" -std=c++17 -O2 -fPIC -DNEON_ANDROID -I"$RAYLIB_DIR/src" -Isrc -c src/main.cpp -o "$BUILD/obj/src/game.o"
"$TOOLCHAIN/bin/aarch64-linux-android${API}-clang++" -std=c++17 -O2 -fPIC -DNEON_ANDROID -I"$RAYLIB_DIR/src" -Isrc -c src/object_loader.cpp -o "$BUILD/obj/src/object_loader.o"
"$TOOLCHAIN/bin/llvm-ar" rcs "$ROOT/libgame.a" "$BUILD/obj/src/game.o" "$BUILD/obj/src/object_loader.o"

# raylib's Android template packages the native library and assets into a signed APK.
make -f "$RAYLIB_DIR/examples/Makefile.Android" \
  RAYLIB_PATH="$RAYLIB_DIR" ANDROID_NDK="$ANDROID_NDK_HOME" ANDROID_HOME="$ANDROID_HOME" JAVA_HOME="$JAVA_HOME" \
  ANDROID_BUILD_TOOLS="$ANDROID_HOME/build-tools/36.0.0" ANDROID_ARCH=ARM64 \
  PROJECT_NAME=neon_strike PROJECT_LIBRARY_NAME=main PROJECT_BUILD_ID=android \
  PROJECT_BUILD_PATH="$BUILD" PROJECT_SOURCE_FILES=src/android_entry.c \
  PROJECT_RESOURCES_PATH=resources APP_LABEL_NAME="NEON STRIKE" \
  APP_COMPANY_NAME=cruzeforge APP_PRODUCT_NAME=neonstrike \
  CC="$TOOLCHAIN/bin/aarch64-linux-android${API}-clang++" \
  CFLAGS="-std=c++17 -ffunction-sections -funwind-tables -fstack-protector-strong -fPIC -DANDROID -DPLATFORM_ANDROID -Wall -Wformat -Werror=format-security" \
  OBJS="$BUILD/obj/src/android_entry.o $BUILD/obj/src/game.o" \
  LDLIBS="-lm -lc -lgame -lraylib -llog -landroid -lEGL -lGLESv2 -lOpenSLES -ldl"

echo "APK created: $ROOT/neon_strike.apk"
