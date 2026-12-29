class_name BlockRegistry
extends RefCounted
## Central registry of voxel block types, texture atlas UV coordinates,
## solidity, transparency, and hotbar labels.

enum {
	AIR = 0,
	GRASS = 1,
	DIRT = 2,
	STONE = 3,
	SAND = 4,
	WATER = 5,
	WOOD = 6,
	LEAVES = 7,
	BEDROCK = 8,
}

const ATLAS_GRID := 8
const UV_EPS := 0.002

# Face indices: 0=top(+Y), 1=bottom(-Y), 2=right(+X), 3=left(-X), 4=front(+Z), 5=back(-Z)
const FACE_TILES := {
	GRASS: [Vector2i(0, 0), Vector2i(2, 0), Vector2i(1, 0), Vector2i(1, 0), Vector2i(1, 0), Vector2i(1, 0)],
	DIRT: [Vector2i(2, 0), Vector2i(2, 0), Vector2i(2, 0), Vector2i(2, 0), Vector2i(2, 0), Vector2i(2, 0)],
	STONE: [Vector2i(3, 0), Vector2i(3, 0), Vector2i(3, 0), Vector2i(3, 0), Vector2i(3, 0), Vector2i(3, 0)],
	SAND: [Vector2i(4, 0), Vector2i(4, 0), Vector2i(4, 0), Vector2i(4, 0), Vector2i(4, 0), Vector2i(4, 0)],
	WATER: [Vector2i(5, 0), Vector2i(5, 0), Vector2i(5, 0), Vector2i(5, 0), Vector2i(5, 0), Vector2i(5, 0)],
	WOOD: [Vector2i(7, 0), Vector2i(7, 0), Vector2i(6, 0), Vector2i(6, 0), Vector2i(6, 0), Vector2i(6, 0)],
	LEAVES: [Vector2i(0, 1), Vector2i(0, 1), Vector2i(0, 1), Vector2i(0, 1), Vector2i(0, 1), Vector2i(0, 1)],
	BEDROCK: [Vector2i(1, 1), Vector2i(1, 1), Vector2i(1, 1), Vector2i(1, 1), Vector2i(1, 1), Vector2i(1, 1)],
}

const HOTBAR_BLOCKS: Array[int] = [GRASS, DIRT, STONE, SAND, WOOD, LEAVES, WATER]

const BLOCK_NAMES := {
	AIR: "Air",
	GRASS: "Grass",
	DIRT: "Dirt",
	STONE: "Stone",
	SAND: "Sand",
	WATER: "Water",
	WOOD: "Wood",
	LEAVES: "Leaves",
	BEDROCK: "Bedrock",
}

const BLOCK_COLORS := {
	GRASS: Color(0.38, 0.66, 0.24),
	DIRT: Color(0.53, 0.38, 0.26),
	STONE: Color(0.50, 0.50, 0.51),
	SAND: Color(0.87, 0.80, 0.57),
	WATER: Color(0.16, 0.56, 0.84, 0.78),
	WOOD: Color(0.42, 0.30, 0.18),
	LEAVES: Color(0.25, 0.54, 0.19),
	BEDROCK: Color(0.23, 0.23, 0.25),
}

static func is_solid(block_id: int) -> bool:
	return block_id != AIR and block_id != WATER

static func is_opaque(block_id: int) -> bool:
	return block_id != AIR and block_id != WATER

static func is_breakable(block_id: int) -> bool:
	return block_id != AIR and block_id != BEDROCK

static func get_tile_uvs(block_id: int, face_idx: int) -> Array[Vector2]:
	var tiles: Array = FACE_TILES.get(block_id, FACE_TILES[STONE])
	var t: Vector2i = tiles[face_idx]
	var step := 1.0 / float(ATLAS_GRID)
	var u0 := float(t.x) * step + UV_EPS
	var v0 := float(t.y) * step + UV_EPS
	var u1 := float(t.x + 1) * step - UV_EPS
	var v1 := float(t.y + 1) * step - UV_EPS
	return [
		Vector2(u0, v0),
		Vector2(u1, v0),
		Vector2(u1, v1),
		Vector2(u0, v1),
	]

static func get_name_for(block_id: int) -> String:
	return str(BLOCK_NAMES.get(block_id, "Block"))

static func get_color_for(block_id: int) -> Color:
	return BLOCK_COLORS.get(block_id, Color.WHITE)
