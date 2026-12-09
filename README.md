# NEON STRIKE

A native C++17 3D mobile game foundation using **raylib**. Android is the primary target; a desktop CMake build is also included.

## Current playable build

- Native 3D arena rendered by raylib
- XML-loaded arena barriers and cover objects
- Moving training targets and score-based rounds
- First-person, third-person and top-down camera modes
- Touch movement/look, keyboard/mouse and gamepad input paths
- Customization for FOV, sensitivity, shadows, clouds and quality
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

The Android Studio project is in `android/`. It uses the Android NDK, CMake and raylib's NativeActivity backend. The configured APK target is `arm64-v8a`.

### Build locally

Install Android Studio with Android SDK Platform 35, Build Tools 35.0.0, NDK 27.2.12479018, CMake 3.22.1, JDK 17 and Gradle 8.9 or newer. Then run from the repository root:

```bash
cd android
gradle assembleDebug
```

The APK is created at `android/app/build/outputs/apk/debug/app-debug.apk`.

### Build on GitHub

Open **Actions → Build Android APK → Run workflow**. When the build finishes, download the `neon-strike-debug-apk` artifact and extract `app-debug.apk`.

The APK is a debug build for testing, not a Play Store release.

## Controls

- Keyboard: WASD/arrows move, right mouse button + mouse movement aims, Space tags a target, V changes camera, Esc pauses.
- Touch: left side moves, right side aims. On-screen TAG and CAM controls are available.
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
