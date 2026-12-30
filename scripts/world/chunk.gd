class_name VoxelChunk
extends Node3D
## Represents a single 16x64x16 voxel chunk.
## Generates hills, oceans, rivers, sandy beaches, stone layers, trees,
## and a classic unbreakable bottom Bedrock layer deterministically from world seed.

const SIZE := 16
const HEIGHT := 64
const SEA_LEVEL := 18

# Verified Godot 4 CW front-face vertex ordering per face:
# 0=top(+Y), 1=bottom(-Y), 2=right(+X), 3=left(-X), 4=front(+Z), 5=back(-Z)
const FACE_VERTS := [
	[Vector3(0, 1, 0), Vector3(1, 1, 0), Vector3(1, 1, 1), Vector3(0, 1, 1)], # top
	[Vector3(0, 0, 1), Vector3(1, 0, 1), Vector3(1, 0, 0), Vector3(0, 0, 0)], # bottom
	[Vector3(1, 1, 1), Vector3(1, 1, 0), Vector3(1, 0, 0), Vector3(1, 0, 1)], # right
	[Vector3(0, 1, 0), Vector3(0, 1, 1), Vector3(0, 0, 1), Vector3(0, 0, 0)], # left
	[Vector3(0, 1, 1), Vector3(1, 1, 1), Vector3(1, 0, 1), Vector3(0, 0, 1)], # front
	[Vector3(1, 1, 0), Vector3(0, 1, 0), Vector3(0, 0, 0), Vector3(1, 0, 0)], # back
]

const FACE_NORMALS := [
	Vector3(0, 1, 0),
	Vector3(0, -1, 0),
	Vector3(1, 0, 0),
	Vector3(-1, 0, 0),
	Vector3(0, 0, 1),
	Vector3(0, 0, -1),
]

const FACE_DIRS := [
	Vector3i(0, 1, 0),
	Vector3i(0, -1, 0),
	Vector3i(1, 0, 0),
	Vector3i(-1, 0, 0),
	Vector3i(0, 0, 1),
	Vector3i(0, 0, -1),
]

var chunk_coord: Vector2i = Vector2i.ZERO
var blocks: PackedByteArray = PackedByteArray()

var opaque_mesh_instance: MeshInstance3D
var water_mesh_instance: MeshInstance3D
var static_body: StaticBody3D
var collision_shape: CollisionShape3D

func _init() -> void:
	blocks.resize(SIZE * HEIGHT * SIZE)

func setup_nodes(opaque_mat: Material, water_mat: Material) -> void:
	opaque_mesh_instance = MeshInstance3D.new()
	opaque_mesh_instance.material_override = opaque_mat
	opaque_mesh_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	add_child(opaque_mesh_instance)

	water_mesh_instance = MeshInstance3D.new()
	water_mesh_instance.material_override = water_mat
	water_mesh_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(water_mesh_instance)

	static_body = StaticBody3D.new()
	static_body.collision_layer = 1
	static_body.collision_mask = 0
	collision_shape = CollisionShape3D.new()
	static_body.add_child(collision_shape)
	add_child(static_body)

static func _idx(x: int, y: int, z: int) -> int:
	return x + (z * SIZE) + (y * SIZE * SIZE)

func get_local(x: int, y: int, z: int) -> int:
	if x < 0 or x >= SIZE or z < 0 or z >= SIZE or y < 0 or y >= HEIGHT:
		return BlockRegistry.AIR
	return blocks[_idx(x, y, z)]

func set_local(x: int, y: int, z: int, block_id: int) -> void:
	if x < 0 or x >= SIZE or z < 0 or z >= SIZE or y < 0 or y >= HEIGHT:
		return
	blocks[_idx(x, y, z)] = block_id

static func _column_hash(wx: int, wz: int, world_seed: int) -> int:
	var h: int = wx * 374761393 + wz * 668265263 + world_seed * 1442695041
	h = (h ^ (h >> 13)) * 1274126177
	return abs(h ^ (h >> 16))

static func sample_terrain_height(
	wx: int,
	wz: int,
	cont_noise: FastNoiseLite,
	detail_noise: FastNoiseLite,
	river_noise: FastNoiseLite
) -> int:
	var cont: float = cont_noise.get_noise_2d(float(wx), float(wz))
	var detail: float = detail_noise.get_noise_2d(float(wx), float(wz))
	var base_h: float = 21.0 + cont * 16.0 + detail * 6.0

	if cont < -0.18:
		base_h -= (-0.18 - cont) * 28.0

	var r: float = abs(river_noise.get_noise_2d(float(wx), float(wz)))
	if r < 0.085:
		var t: float = 1.0 - (r / 0.085)
		var carve: float = t * t * 14.0
		base_h = min(base_h, float(SEA_LEVEL) + 4.0) - carve

	return clampi(int(round(base_h)), 4, HEIGHT - 12)

func generate(
	coord: Vector2i,
	world_seed: int,
	cont_noise: FastNoiseLite,
	detail_noise: FastNoiseLite,
	river_noise: FastNoiseLite,
	modifications: Dictionary
) -> void:
	chunk_coord = coord
	position = Vector3(coord.x * SIZE, 0.0, coord.y * SIZE)
	blocks.fill(BlockRegistry.AIR)

	var origin_x := coord.x * SIZE
	var origin_z := coord.y * SIZE

	# 1. Base terrain, beaches, rivers, oceans, and classic bottom Bedrock layers
	var surface_heights := PackedInt32Array()
	surface_heights.resize(SIZE * SIZE)
	for lx in range(SIZE):
		var wx := origin_x + lx
		for lz in range(SIZE):
			var wz := origin_z + lz
			var h := sample_terrain_height(wx, wz, cont_noise, detail_noise, river_noise)
			surface_heights[lx + lz * SIZE] = h

			var is_beach := h <= SEA_LEVEL + 2
			for y in range(HEIGHT):
				if y == 0:
					# Solid unbreakable bottom layer
					blocks[_idx(lx, y, lz)] = BlockRegistry.BEDROCK
				elif y == 1:
					var bh1 := _column_hash(wx + 17, wz + 31, world_seed) % 100
					blocks[_idx(lx, y, lz)] = BlockRegistry.BEDROCK if bh1 < 65 else BlockRegistry.STONE
				elif y == 2:
					var bh2 := _column_hash(wx + 53, wz + 97, world_seed) % 100
					blocks[_idx(lx, y, lz)] = BlockRegistry.BEDROCK if bh2 < 30 else BlockRegistry.STONE
				elif y < h - 3:
					blocks[_idx(lx, y, lz)] = BlockRegistry.STONE
				elif y < h:
					if is_beach:
						blocks[_idx(lx, y, lz)] = BlockRegistry.SAND
					else:
						blocks[_idx(lx, y, lz)] = BlockRegistry.DIRT
				elif y == h:
					if h <= SEA_LEVEL + 2:
						blocks[_idx(lx, y, lz)] = BlockRegistry.SAND
					elif h >= 34:
						blocks[_idx(lx, y, lz)] = BlockRegistry.STONE
					else:
						blocks[_idx(lx, y, lz)] = BlockRegistry.GRASS
				elif y <= SEA_LEVEL:
					blocks[_idx(lx, y, lz)] = BlockRegistry.WATER

	# 2. Deterministic trees strictly on grass well inside chunk bounds
	for lx in range(2, SIZE - 2):
		var wx := origin_x + lx
		for lz in range(2, SIZE - 2):
			var wz := origin_z + lz
			var h := surface_heights[lx + lz * SIZE]
			if h > SEA_LEVEL + 2 and h < 32 and get_local(lx, h, lz) == BlockRegistry.GRASS:
				var ch := _column_hash(wx, wz, world_seed)
				if (ch % 100) < 3:
					_place_tree(lx, h + 1, lz, 4 + (ch % 2))

	# 3. Apply player-saved block edits (never allow overwriting bottom bedrock)
	if not modifications.is_empty():
		for local_key in modifications.keys():
			var lp: Vector3i = local_key
			if lp.x >= 0 and lp.x < SIZE and lp.y > 0 and lp.y < HEIGHT and lp.z >= 0 and lp.z < SIZE:
				if blocks[_idx(lp.x, lp.y, lp.z)] != BlockRegistry.BEDROCK:
					blocks[_idx(lp.x, lp.y, lp.z)] = int(modifications[local_key])

func _place_tree(lx: int, base_y: int, lz: int, trunk_h: int) -> void:
	if base_y + trunk_h + 2 >= HEIGHT:
		return
	for y in range(base_y, base_y + trunk_h):
		set_local(lx, y, lz, BlockRegistry.WOOD)

	var top_y := base_y + trunk_h
	for dy in range(-2, 2):
		var radius := 2 if dy <= 0 else 1
		var ly := top_y + dy
		for dx in range(-radius, radius + 1):
			for dz in range(-radius, radius + 1):
				if abs(dx) == radius and abs(dz) == radius and (dy == 1 or (abs(dx + dz) % 2 == 0 and dy == -2)):
					continue
				if dx == 0 and dz == 0 and dy < 0:
					continue
				if get_local(lx + dx, ly, lz + dz) == BlockRegistry.AIR:
					set_local(lx + dx, ly, lz + dz, BlockRegistry.LEAVES)

func rebuild_mesh(world_manager: Node = null) -> void:
	var opaque_st := SurfaceTool.new()
	opaque_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var water_st := SurfaceTool.new()
	water_st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var has_opaque := false
	var has_water := false

	for y in range(HEIGHT):
		var y_off := y * SIZE * SIZE
		for z in range(SIZE):
			var z_off := y_off + z * SIZE
			for x in range(SIZE):
				var b: int = blocks[z_off + x]
				if b == BlockRegistry.AIR:
					continue

				var pos := Vector3(x, y, z)
				if b == BlockRegistry.WATER:
					for f in range(6):
						var dir: Vector3i = FACE_DIRS[f]
						var nb := _get_neighbor(x + dir.x, y + dir.y, z + dir.z, world_manager)
						if nb == BlockRegistry.AIR:
							_emit_face(water_st, pos, f, b, true)
							has_water = true
				else:
					for f in range(6):
						var dir: Vector3i = FACE_DIRS[f]
						var nb := _get_neighbor(x + dir.x, y + dir.y, z + dir.z, world_manager)
						if not BlockRegistry.is_opaque(nb):
							_emit_face(opaque_st, pos, f, b, false)
							has_opaque = true

	if has_opaque:
		var o_mesh := opaque_st.commit()
		opaque_mesh_instance.mesh = o_mesh
		if static_body != null and collision_shape != null:
			collision_shape.shape = o_mesh.create_trimesh_shape()
	else:
		opaque_mesh_instance.mesh = null
		if collision_shape != null:
			collision_shape.shape = null

	if has_water:
		water_mesh_instance.mesh = water_st.commit()
	else:
		water_mesh_instance.mesh = null

func _get_neighbor(nx: int, ny: int, nz: int, world_manager: Node) -> int:
	if ny < 0:
		return BlockRegistry.BEDROCK
	if ny >= HEIGHT:
		return BlockRegistry.AIR
	if nx >= 0 and nx < SIZE and nz >= 0 and nz < SIZE:
		return blocks[_idx(nx, ny, nz)]
	if world_manager != null and world_manager.has_method("get_block_at"):
		var wx := chunk_coord.x * SIZE + nx
		var wz := chunk_coord.y * SIZE + nz
		return int(world_manager.get_block_at(wx, ny, wz))
	return BlockRegistry.AIR

func _emit_face(st: SurfaceTool, pos: Vector3, face_idx: int, block_id: int, is_water: bool) -> void:
	var verts: Array = FACE_VERTS[face_idx]
	var normal: Vector3 = FACE_NORMALS[face_idx]
	var uvs: Array[Vector2] = BlockRegistry.get_tile_uvs(block_id, face_idx)

	var shade := 1.0
	match face_idx:
		0: shade = 1.0
		1: shade = 0.58
		2, 3: shade = 0.84
		4, 5: shade = 0.74
	var col := Color(shade, shade, shade, 1.0)
	var water_drop := 0.12 if is_water else 0.0

	var p0: Vector3 = pos + verts[0]
	var p1: Vector3 = pos + verts[1]
	var p2: Vector3 = pos + verts[2]
	var p3: Vector3 = pos + verts[3]
	if is_water and face_idx == 0:
		p0.y -= water_drop
		p1.y -= water_drop
		p2.y -= water_drop
		p3.y -= water_drop

	st.set_color(col)
	st.set_normal(normal)
	st.set_uv(uvs[0]); st.add_vertex(p0)
	st.set_uv(uvs[1]); st.add_vertex(p1)
	st.set_uv(uvs[2]); st.add_vertex(p2)

	st.set_uv(uvs[0]); st.add_vertex(p0)
	st.set_uv(uvs[2]); st.add_vertex(p2)
	st.set_uv(uvs[3]); st.add_vertex(p3)
