# VoxelCraft Mobile — One-Page Game Brief

**Genre:** 3D Voxel Sandbox (Mobile)
**Engine:** Godot 4.3+ (`GL Compatibility` renderer for smooth Android/mobile performance)
**Mobs:** None (peaceful exploration & building)

## Player Request (Preserved)
- Minecraft-style 3D voxel game for mobile as a Godot project
- Infinite chunk loading and unloading around the player
- Blocks: Grass, Dirt, Stone, Sand, Water, Wood (Tree), Leaves, Bedrock
- Procedural rivers and oceans (with sandy beaches)
- No mobs
- Virtual joystick mobile control (+ touch drag camera, Jump/Swim, Break, Place, Hotbar)
- Every time a new world is created, a brand-new random world is generated
- Full Minecraft-style Lobby UI

## Core Loop (First Minute)
1. Player opens the **Minecraft-style Lobby** with a live rotating 3D voxel island panorama behind the title and beveled stone buttons.
2. Tapping **Create New World** generates a fresh random seed automatically.
3. Player spawns safely on terrain near rolling hills, trees, beaches, rivers, or ocean.
4. Player explores infinitely with the left **Virtual Joystick**, looks around by dragging the right side of the screen, swims in rivers/oceans, and builds or mines using **Break / Place / Hotbar**.
5. Chunks load closest-first (throttled per frame) and unload cleanly when far away; edited blocks are saved to `user://worlds/`.

## Visual Style
- Crisp 16x16 pixel-art texture atlas (`assets/textures/block_atlas.png`) with `NEAREST` filtering.
- Directional vertex-color shading (light fake-AO) for readable block depth with minimal mobile GPU cost.
- Semi-transparent turquoise water lowered slightly below solid blocks.

## Out of Scope (Kept Out Intentionally)
- Mobs / combat / health / hunger
- Crafting tables / furnaces / redstone
- Multiplayer / server sync
