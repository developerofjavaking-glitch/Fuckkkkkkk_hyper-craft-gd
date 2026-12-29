class_name WorldManager
extends Node3D
## Streams infinite voxel chunks around the player, unloads distant chunks,
## persists player block edits, and exposes block get/set queries.

signal chunk_stats_updated(loaded_count: int, player_chunk: Vector2i)

const CHUNKS_PER_FRAME := 2
const MESHES_PER_FRAME := 2

@export var player_path: NodePath

var world_seed: int = 12345
var render_distance: int = 3

var cont_noise: FastNoiseLite
var detail_noise: FastNoiseLite
var river_noise: FastNoiseLite

var opaque_material: StandardMaterial3D
var water_material: StandardMaterial3D

var loaded_chunks: Dictionary = {} # Vector2i -> VoxelChunk
var pending_load: Array[Vector2i] = []
var pending_remesh: Array[Vector2i] = []
var saved_mods: Dictionary = {} # Vector2i -> Dictionary(Vector3i -> int)

var _last_player_chunk: Vector2i = Vector2i(999999, 999999)
var _player: Node3D = null
var _mods_dirty: bool = false

func _ready() -> void:
	world_seed = GameState.active_seed
	render_distance = GameState.render_distance
	_setup_noises(world_seed)
	_setup_materials()
	_load_modifications()

	if not player_path.is_empty():
		_player = get_node_or_null(player_path)

	# Generate spawn area immediately so the player lands on solid ground
	var spawn_x := 8
	var spawn_z := 8
	var spawn_chunk := Vector2i(0, 0)
	for dx in range(-1, 2):
		for dz in range(-1, 2):
			_create_chunk(spawn_chunk + Vector2i(dx, dz))
	for c in loaded_chunks.values():
		c.rebuild_mesh(self)

	if _player != null:
		var ground_y := find_spawn_y(spawn_x, spawn_z)
		_player.global_position = Vector3(spawn_x + 0.5, float(ground_y) + 1.8, spawn_z + 0.5)
	_last_player_chunk = spawn_chunk
	_queue_missing_chunks(spawn_chunk)
	chunk_stats_updated.emit(loaded_chunks.size(), spawn_chunk)

func _setup_noises(seed_val: int) -> void:
	cont_noise = FastNoiseLite.new()
	cont_noise.seed = seed_val
	cont_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	cont_noise.frequency = 0.0085
	cont_noise.fractal_octaves = 4

	detail_noise = FastNoiseLite.new()
	detail_noise.seed = seed_val + 101
	detail_noise.noise_type = FastNoiseLite.TYPE_PERLIN
	detail_noise.frequency = 0.032
	detail_noise.fractal_octaves = 3

	river_noise = FastNoiseLite.new()
	river_noise.seed = seed_val + 777
	river_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	river_noise.frequency = 0.0055
	river_noise.fractal_octaves = 2

func _setup_materials() -> void:
	var atlas_tex: Texture2D = load("res://assets/textures/block_atlas.png")

	opaque_material = StandardMaterial3D.new()
	opaque_material.albedo_texture = atlas_tex
	opaque_material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	opaque_material.vertex_color_use_as_albedo = true
	opaque_material.roughness = 0.92

	water_material = StandardMaterial3D.new()
	water_material.albedo_texture = atlas_tex
	water_material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	water_material.vertex_color_use_as_albedo = true
	water_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	water_material.roughness = 0.18
	water_material.cull_mode = BaseMaterial3D.CULL_DISABLED

func find_spawn_y(wx: int, wz: int) -> int:
	var h := VoxelChunk.sample_terrain_height(wx, wz, cont_noise, detail_noise, river_noise)
	return max(h, VoxelChunk.SEA_LEVEL) + 1

func update_render_distance(new_dist: int) -> void:
	render_distance = clampi(new_dist, 2, 6)
	_queue_missing_chunks(_last_player_chunk)
	_unload_far_chunks(_last_player_chunk)

func _process(_delta: float) -> void:
	if _player != null:
		var pc := world_to_chunk(Vector3i(
			int(floor(_player.global_position.x)),
			int(floor(_player.global_position.y)),
			int(floor(_player.global_position.z))
		))
		if pc != _last_player_chunk:
			_last_player_chunk = pc
			_unload_far_chunks(pc)
			_queue_missing_chunks(pc)
			chunk_stats_updated.emit(loaded_chunks.size(), pc)

	var built := 0
	while built < CHUNKS_PER_FRAME and not pending_load.is_empty():
		var coord: Vector2i = pending_load.pop_front()
		if loaded_chunks.has(coord):
			continue
		if _chunk_distance(coord, _last_player_chunk) > render_distance:
			continue
		_create_chunk(coord)
		pending_remesh.append(coord)
		# Remesh immediate neighbors so seam faces stay clean
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var nb: Vector2i = coord + d
			if loaded_chunks.has(nb) and not pending_remesh.has(nb):
				pending_remesh.append(nb)
		built += 1
		chunk_stats_updated.emit(loaded_chunks.size(), _last_player_chunk)

	var meshed := 0
	while meshed < MESHES_PER_FRAME and not pending_remesh.is_empty():
		var coord: Vector2i = pending_remesh.pop_front()
		if loaded_chunks.has(coord):
			loaded_chunks[coord].rebuild_mesh(self)
			meshed += 1

func _queue_missing_chunks(center: Vector2i) -> void:
	var candidates: Array[Vector2i] = []
	for dx in range(-render_distance, render_distance + 1):
		for dz in range(-render_distance, render_distance + 1):
			var c := center + Vector2i(dx, dz)
			if not loaded_chunks.has(c) and not pending_load.has(c):
				candidates.append(c)
	candidates.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		return a.distance_squared_to(center) < b.distance_squared_to(center)
	)
	for c in candidates:
		pending_load.append(c)

func _unload_far_chunks(center: Vector2i) -> void:
	var max_dist := render_distance + 1
	var to_remove: Array[Vector2i] = []
	for c in loaded_chunks.keys():
		if _chunk_distance(c, center) > max_dist:
			to_remove.append(c)
	for c in to_remove:
		var chunk: VoxelChunk = loaded_chunks[c]
		loaded_chunks.erase(c)
		chunk.queue_free()

func _create_chunk(coord: Vector2i) -> VoxelChunk:
	var chunk := VoxelChunk.new()
	chunk.setup_nodes(opaque_material, water_material)
	var mods: Dictionary = saved_mods.get(coord, {})
	chunk.generate(coord, world_seed, cont_noise, detail_noise, river_noise, mods)
	add_child(chunk)
	loaded_chunks[coord] = chunk
	return chunk

static func _chunk_distance(a: Vector2i, b: Vector2i) -> int:
	return max(abs(a.x - b.x), abs(a.y - b.y))

static func world_to_chunk(wp: Vector3i) -> Vector2i:
	return Vector2i(
		int(floor(float(wp.x) / float(VoxelChunk.SIZE))),
		int(floor(float(wp.z) / float(VoxelChunk.SIZE)))
	)

static func world_to_local(wp: Vector3i) -> Vector3i:
	var lx := ((wp.x % VoxelChunk.SIZE) + VoxelChunk.SIZE) % VoxelChunk.SIZE
	var lz := ((wp.z % VoxelChunk.SIZE) + VoxelChunk.SIZE) % VoxelChunk.SIZE
	return Vector3i(lx, wp.y, lz)

func get_block_at(wx: int, wy: int, wz: int) -> int:
	if wy < 0:
		return BlockRegistry.BEDROCK
	if wy >= VoxelChunk.HEIGHT:
		return BlockRegistry.AIR
	var cc := world_to_chunk(Vector3i(wx, wy, wz))
	if not loaded_chunks.has(cc):
		return BlockRegistry.AIR
	var lp := world_to_local(Vector3i(wx, wy, wz))
	return loaded_chunks[cc].get_local(lp.x, lp.y, lp.z)

func set_block_at(wx: int, wy: int, wz: int, block_id: int) -> bool:
	if wy <= 0 or wy >= VoxelChunk.HEIGHT:
		return false
	var wp := Vector3i(wx, wy, wz)
	var cc := world_to_chunk(wp)
	if not loaded_chunks.has(cc):
		return false
	var lp := world_to_local(wp)
	var chunk: VoxelChunk = loaded_chunks[cc]
	chunk.set_local(lp.x, lp.y, lp.z, block_id)

	if not saved_mods.has(cc):
		saved_mods[cc] = {}
	saved_mods[cc][lp] = block_id
	_mods_dirty = true

	chunk.rebuild_mesh(self)
	# Rebuild neighbor chunk if editing along a chunk boundary
	if lp.x == 0 and loaded_chunks.has(cc + Vector2i(-1, 0)):
		loaded_chunks[cc + Vector2i(-1, 0)].rebuild_mesh(self)
	elif lp.x == VoxelChunk.SIZE - 1 and loaded_chunks.has(cc + Vector2i(1, 0)):
		loaded_chunks[cc + Vector2i(1, 0)].rebuild_mesh(self)
	if lp.z == 0 and loaded_chunks.has(cc + Vector2i(0, -1)):
		loaded_chunks[cc + Vector2i(0, -1)].rebuild_mesh(self)
	elif lp.z == VoxelChunk.SIZE - 1 and loaded_chunks.has(cc + Vector2i(0, 1)):
		loaded_chunks[cc + Vector2i(0, 1)].rebuild_mesh(self)
	return true

func save_modifications() -> void:
	if not _mods_dirty:
		return
	var path := GameState.get_world_mods_path()
	if path.is_empty():
		return
	var out: Array = []
	for cc in saved_mods.keys():
		var dict: Dictionary = saved_mods[cc]
		for lp in dict.keys():
			out.append([cc.x, cc.y, lp.x, lp.y, lp.z, int(dict[lp])])
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return
	f.store_string(JSON.stringify(out))
	f.close()
	_mods_dirty = false

func _load_modifications() -> void:
	saved_mods.clear()
	var path := GameState.get_world_mods_path()
	if path.is_empty() or not FileAccess.file_exists(path):
		return
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	f.close()
	if typeof(parsed) != TYPE_ARRAY:
		return
	for item in parsed:
		if typeof(item) == TYPE_ARRAY and item.size() == 6:
			var cc := Vector2i(int(item[0]), int(item[1]))
			var lp := Vector3i(int(item[2]), int(item[3]), int(item[4]))
			var bid := int(item[5])
			if not saved_mods.has(cc):
				saved_mods[cc] = {}
			saved_mods[cc][lp] = bid

func _exit_tree() -> void:
	save_modifications()
