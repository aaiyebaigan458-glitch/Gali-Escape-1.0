# Gali Escape — Native Android APK (Godot 4.3 Compatibility Renderer)

This is a **true native Android 3D game project** built with **Godot 4.3** using the **Compatibility (`gl_compatibility` / OpenGL ES 3.0)** renderer — **no WebView, no browser wrapper**.

## What's included
- Fullscreen landscape immersive Android config (`sensor_landscape`, min SDK 24, `arm64-v8a` + `armeabi-v7a`)
- First-person lime-green & black motocross cockpit with turning handlebars, animated levers, amber blinkers, and live LCD speedometer/RPM/gear cluster
- Rural India village, bazaar stalls, auto-rickshaws, dirt bypass, NH-48 highway, and Escape Gate using `MultiMeshInstance3D` instancing (tuned for 3GB RAM phones, targeting 60 FPS)
- Police pursuit jeep AI with flashing red/blue rooftop lightbar
- Zero-dependency procedural audio at 22050 Hz (engine starter crank/idle/throttle, dual-tone horn, indicator ticks, distance-modulated police siren, collisions, win/loss cues)
- Multitouch HUD supporting simultaneous steering, gas, brake, horn, turn indicators, engine start/stop, minimap, pause, mute, and restart

## Option A — Build the APK automatically on GitHub (no local install needed)
1. Upload this folder to a new GitHub repository.
2. Open the **Actions** tab and run **Build Gali Escape Android APK**.
3. Download `GaliEscape-Android-APK` (`GaliEscape.apk`) and install it on your Android phone.

## Option B — Build the APK locally with Godot 4.3
1. Install **Godot 4.3 Standard** and download its **Export Templates** (`Editor → Manage Export Templates`).
2. Install **OpenJDK 17** and **Android SDK Command-line Tools** (SDK 34, Build-Tools 34, NDK).
3. In Godot: `Editor → Editor Settings → Export → Android`, set your Java SDK, Android SDK, and debug keystore.
4. Click **Open** on `project.godot`, wait a few seconds for import, then go to **Project → Export → Android → Export Project…**
5. Save as `GaliEscape.apk` and transfer to your Android phone to install.

## Key Android Performance Choices (3GB RAM target)
- **Compatibility Renderer (OpenGL ES 3.0)** instead of Vulkan/Forward+
- **0× MSAA**, single 1024px directional sun shadow, linear fog
- **`MultiMeshInstance3D`** for 200+ neem trees, utility poles, and rolling hills
- **Procedural compact textures** (64–128px) and **22050 Hz procedural audio** — zero heavy external asset downloads
- **15 Hz throttled HUD updates** and cached `StyleBoxFlat` instances to avoid GC stutters
