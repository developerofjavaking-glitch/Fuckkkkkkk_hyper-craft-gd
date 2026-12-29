extends Node3D
## Generates a small scenic 3D voxel island (with river, sea, beach, stone cliffs, and trees)
## and slowly orbits the camera behind the Minecraft-style Lobby UI.

@export var orbit_radius: float = 34.0
@export var orbit_height: float = 31.0
@export var orbit_speed: float = 0.09

var _angle: float = 0.4
var _camera: Camera3D
var _center: Vector3 = Vector3(16.0, 20.0, 16.0)

func _ready() -> void:
	_camera = $Camera3D
	var atlas_tex: Texture2D = load("res://assets/textures/block_atlas.png")

	var opaque_mat := StandardMaterial3D.new()
	opaque_mat.albedo_texture = atlas_tex
	opaque_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	opaque_mat.vertex_color_use_as_albedo = true
	opaque_mat.roughness = 0.9

	var water_mat := StandardMaterial3D.new()
	water_mat.albedo_texture = atlas_tex
	water_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	water_mat.vertex_color_use_as_albedo = true
	water_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	water_mat.roughness = 0.2
	water_mat.cull_mode = BaseMaterial3D.CULL_DISABLED

	var seed_val := GameState.generate_random_seed()
	var cont := FastNoiseLite.new()
	cont.seed = seed_val
	cont.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	cont.frequency = 0.025

	var detail := FastNoiseLite.new()
	detail.seed = seed_val + 55
	detail.noise_type = FastNoiseLite.TYPE_PERLIN
	detail.frequency = 0.05

	var river := FastNoiseLite.new()
	river.seed = seed_val + 333
	river.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	river.frequency = 0.02

	for cx in range(2):
		for cz in range(2):
			var chunk := VoxelChunk.new()
			chunk.setup_nodes(opaque_mat, water_mat)
			chunk.generate(Vector2i(cx, cz), seed_val, cont, detail, river, {})
			add_child(chunk)
			chunk.rebuild_mesh(null)

	_update_camera()

func _process(delta: float) -> void:
	_angle += delta * orbit_speed
	_update_camera()

func _update_camera() -> void:
	if _camera == null:
		return
	var pos := _center + Vector3(cos(_angle) * orbit_radius, orbit_height - _center.y, sin(_angle) * orbit_radius)
	_camera.global_position = pos
	_camera.look_at(_center, Vector3.UP)
