# NEON STRIKE

A native C++17 3D mobile game foundation using **raylib**. The Android target is an ARM64 APK. The same gameplay source has a desktop CMake build.

## Current playable build

- Native 3D arena rendered by raylib
- XML-loaded arena barriers and cover objects
- Moving training targets and score-based rounds
- First-person, third-person and top-down camera modes
- Touch movement/look layout, keyboard and mouse, plus gamepad input
- Customization screen for FOV, sensitivity, shadows, clouds and quality
- Menu, pause, results and replay screens

This is a single-player foundation, not an online multiplayer release. Multiplayer networking, production character animation, polished art/audio and device QA are not included yet.

## Desktop build

Install CMake and a C++17 compiler. From the repository root:

```bash
cmake -S . -B build
cmake --build build --config Release
```

CMake downloads raylib 5.5 on the first configure. Run the executable from the repository root so it can load `resources/Objects/*.xml`.

## Android APK

The Android build uses raylib's Android makefile and Android NDK. The included GitHub Actions workflow builds an APK automatically when game source/assets change, or when manually started from **Actions → Build Android APK → Run workflow**.

The workflow artifact is named `neon-strike-debug-apk`. Download the artifact from the completed workflow run and extract `neon_strike.apk`.

To build locally on Linux/WSL:

1. Install Git, Make, JDK 17, Android SDK command-line tools, Android platform 35, build-tools 36.0.0 and NDK 27.2.12479018.
2. Set `ANDROID_HOME`, `ANDROID_NDK_HOME` and `JAVA_HOME`.
3. Run:

```bash
chmod +x tools/build-android.sh
tools/build-android.sh
```

The script builds for `arm64-v8a`, the standard 64-bit Android phone ABI. The APK is output as `neon_strike.apk`.

## Controls

- Keyboard: WASD/arrows move, right mouse button + mouse movement aims, Space tags a target, V changes camera, Esc pauses.
- Touch: left side moves, right side aims. The on-screen TAG/CAM indicators are the mobile control areas.
- Gamepad: left stick moves, right stick aims, right-face button tags, right-thumb changes camera.

## XML object format

Each object is a self-contained XML element with position, dimensions and RGB material values:

```xml
<object id="CoverA" x="-12" y="1" z="-9"
        sx="4" sy="2" sz="3" r="0.12" g="0.24" b="0.31"/>
```

The C++ object loader reads these definitions and raylib draws the resulting geometry. Add object entries to files under `resources/Objects/`.

## Third-party library

NEON STRIKE uses raylib 5.5. raylib is licensed under zlib/libpng; see the raylib repository for its license and notices: https://github.com/raysan5/raylib
