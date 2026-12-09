# NEON STRIKE
Native mobile-first 3D game project built with Godot 4 and GDScript. Android APK is the primary target; desktop keyboard/mouse and gamepad input are supported.

## Open
Install Godot 4.3 or newer, import this folder using project.godot, then run the project.

## Android APK
Install matching Godot export templates and Android SDK/JDK. Configure Android under Project > Export, then export an APK. This repository is a source project, not a signed APK.

## Controls
Touch: left side movement, right side camera look; on-screen Deploy, Fire, Jump, Reload, Camera and Settings buttons.
Keyboard/mouse: WASD, mouse look, left click fire, R reload, Space jump, V camera, Shift sprint, Esc release mouse.
Gamepad: left stick movement, right stick look.

## XML objects
Objects/*.xml describe procedural geometry, materials, transforms, collision and LOD metadata. Scripts/object_factory.gd parses XML and constructs nodes. XML describes objects; the renderer creates meshes and physics.

## Implemented foundation
Procedural training arena, simple target movement, three camera perspectives, in-match customization (FOV, sensitivity, render scale, shadows, clouds, effects), input paths for touch/keyboard/mouse/gamepad and XML definitions.

This is not yet a finished commercial multiplayer title. Online matchmaking, authoritative multiplayer, character animation, progression, audio, and device QA remain future work.
