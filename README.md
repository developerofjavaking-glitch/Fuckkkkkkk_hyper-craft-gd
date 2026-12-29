# VoxelCraft Mobile (Godot 4 Project)

A lightweight, mobile-ready **Minecraft-inspired infinite voxel sandbox** built for **Godot 4.3+**.

## Features
- **Infinite Chunk Load & Unload**: Streams `16x64x16` chunks around the player (closest first, throttled 2 chunks/frame) and automatically frees distant chunks for mobile memory efficiency.
- **Fresh Random World Every Time**: Each time you open *Create New World*, a brand-new random seed is generated automatically (you can also type a custom seed or tap `RANDOM`).
- **Terrain & Biomes**: Grass, Dirt, Stone, Sand, Bedrock, procedural **Trees** (Wood + Leaves), winding **Rivers**, and **Oceans** with sandy beaches.
- **No Mobs**: Pure peaceful building & exploration.
- **Mobile Touch Controls**:
  - Left **Virtual Joystick** (move)
  - Right screen drag (look around)
  - **JUMP / SWIM**, **BREAK**, **PLACE** buttons
  - Bottom clickable **Hotbar**
  - Desktop testing fallback: `WASD` / `Arrow Keys` + `Space`
- **Classic Minecraft-Style Lobby UI**: Live rotating 3D voxel island backdrop, bold title, animated yellow splash text, beveled stone buttons, saved world list (with delete), and mobile settings.
- **Edit Persistence**: Broken/placed blocks are saved per world in `user://worlds/`.

## How to Open in Godot 4
1. Install **Godot 4.3** (or newer).
2. Open Godot Project Manager -> **Import** -> select `project.godot` inside this folder.
3. Click **Run** (`F5`) to launch the Lobby UI!

## How to Export Android APK
1. In Godot: **Editor -> Manage Export Templates** and install the template matching your Godot version.
2. Go to **Project -> Export -> Add... -> Android**.
3. Configure Android SDK / JDK / Debug Keystore in **Editor Settings -> Export -> Android**.
4. Tap **Export Project** to build your `.apk`.
