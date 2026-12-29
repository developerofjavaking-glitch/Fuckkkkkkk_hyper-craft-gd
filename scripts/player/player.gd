class_name VoxelPlayer
extends CharacterBody3D
## First-person mobile voxel controller supporting virtual joystick movement,
## right-side touch drag look, swimming in rivers/oceans, block break/place,
## and desktop WASD/Arrow fallback for testing inside Godot Editor.

signal hotbar_selection_changed(slot_index: int, block_id: int)
signal coords_updated(world_pos: Vector3i, chunk_coord: Vector2i)

const MOVE_SPEED := 5.6
const SWIM_SPEED := 3.4
const JUMP_VELOCITY := 7.6
const GRAVITY := 21.0
const REACH_DISTANCE := 6.0

@export var world_manager_path: NodePath
@export var joystick_path: NodePath

@onready var head: Node3D = $Head
@onready var camera: Camera3D = $Head/Camera3D
@onready var raycast: RayCast3D = $Head/Camera3D/BlockRay

var _world: WorldManager = null
var _joystick: VirtualJoystick = null

var _yaw: float = 0.0
var _pitch: float = 0.0
var _look_touch_id: int = -1
var _jump_held: bool = false
var _selected_slot: int = 0
var _last_coords: Vector3i = Vector3i(999999, 999999, 999999)

var _highlight_box: MeshInstance3D = null
var _target_break_pos: Vector3i = Vector3i.ZERO
var _target_place_pos: Vector3i = Vector3i.ZERO
var _has_target: bool = false

var _is_paused: bool = false

func _ready() -> void:
	if not world_manager_path.is_empty():
		_world = get_node_or_null(world_manager_path)
	if not joystick_path.is_empty():
		_joystick = get_node_or_null(joystick_path)

	raycast.target_position = Vector3(0.0, 0.0, -REACH_DISTANCE)
	_build_highlight_box()
	hotbar_selection_changed.emit(_selected_slot, get_selected_block_id())

func _build_highlight_box() -> void:
	_highlight_box = MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(1.02, 1.02, 1.02)
	_highlight_box.mesh = box

	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(1.0, 1.0, 1.0, 0.16)
	_highlight_box.material_override = mat
	_highlight_box.visible = false
	_highlight_box.top_level = true
	add_child(_highlight_box)

func set_paused(paused: bool) -> void:
	_is_paused = paused
	if paused:
		_look_touch_id = -1
		_jump_held = false

func select_hotbar_slot(idx: int) -> void:
	_selected_slot = clampi(idx, 0, BlockRegistry.HOTBAR_BLOCKS.size() - 1)
	hotbar_selection_changed.emit(_selected_slot, get_selected_block_id())

func get_selected_block_id() -> int:
	return BlockRegistry.HOTBAR_BLOCKS[_selected_slot]

func set_jump_held(held: bool) -> void:
	_jump_held = held
	if held and is_on_floor() and not _is_in_water():
		velocity.y = JUMP_VELOCITY

func action_break() -> void:
	if _is_paused or _world == null or not _has_target:
		return
	var bid := _world.get_block_at(_target_break_pos.x, _target_break_pos.y, _target_break_pos.z)
	if BlockRegistry.is_breakable(bid):
		_world.set_block_at(_target_break_pos.x, _target_break_pos.y, _target_break_pos.z, BlockRegistry.AIR)

func action_place() -> void:
	if _is_paused or _world == null or not _has_target:
		return
	var px := _target_place_pos.x
	var py := _target_place_pos.y
	var pz := _target_place_pos.z
	# Prevent placing a solid block directly inside the player's body
	var p_floor := Vector3i(int(floor(global_position.x)), int(floor(global_position.y)), int(floor(global_position.z)))
	var p_head := p_floor + Vector3i(0, 1, 0)
	if Vector3i(px, py, pz) == p_floor or Vector3i(px, py, pz) == p_head:
		return
	var existing := _world.get_block_at(px, py, pz)
	if existing == BlockRegistry.AIR or existing == BlockRegistry.WATER:
		_world.set_block_at(px, py, pz, get_selected_block_id())

func _unhandled_input(event: InputEvent) -> void:
	if _is_paused:
		return

	# Right-side touch drag rotates the camera smoothly
	if event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		var half_x := get_viewport().get_visible_rect().size.x * 0.42
		if st.pressed and st.position.x > half_x and _look_touch_id == -1:
			_look_touch_id = st.index
		elif not st.pressed and st.index == _look_touch_id:
			_look_touch_id = -1
	elif event is InputEventScreenDrag:
		var sd := event as InputEventScreenDrag
		if sd.index == _look_touch_id:
			_apply_look_delta(sd.relative)
	elif event is InputEventMouseMotion and Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED:
		_apply_look_delta(event.relative)

func _apply_look_delta(rel: Vector2) -> void:
	var sens := GameState.look_sensitivity
	_yaw -= rel.x * sens
	_pitch = clampf(_pitch - rel.y * sens, deg_to_rad(-85.0), deg_to_rad(85.0))
	rotation.y = _yaw
	head.rotation.x = _pitch

func _is_in_water() -> bool:
	if _world == null:
		return false
	var fx := int(floor(global_position.x))
	var fy := int(floor(global_position.y + 0.45))
	var fz := int(floor(global_position.z))
	return _world.get_block_at(fx, fy, fz) == BlockRegistry.WATER

func _physics_process(delta: float) -> void:
	if _is_paused:
		return

	var input_vec := Vector2.ZERO
	if _joystick != null:
		input_vec = _joystick.output

	# Desktop keyboard fallback for testing in Godot Editor
	if input_vec.length_squared() < 0.001:
		var kb_x := 0.0
		var kb_y := 0.0
		if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT): kb_x -= 1.0
		if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT): kb_x += 1.0
		if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP): kb_y -= 1.0
		if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN): kb_y += 1.0
		input_vec = Vector2(kb_x, kb_y)
		if input_vec.length() > 1.0:
			input_vec = input_vec.normalized()

	var forward := -transform.basis.z
	forward.y = 0.0
	forward = forward.normalized()
	var right := transform.basis.x
	right.y = 0.0
	right = right.normalized()

	var wish_dir := (right * input_vec.x + forward * (-input_vec.y))
	if wish_dir.length() > 1.0:
		wish_dir = wish_dir.normalized()

	var in_water := _is_in_water()
	var speed := SWIM_SPEED if in_water else MOVE_SPEED
	velocity.x = wish_dir.x * speed
	velocity.z = wish_dir.z * speed

	if in_water:
		velocity.y = lerp(velocity.y, -1.6, delta * 5.0)
		if _jump_held or Input.is_key_pressed(KEY_SPACE):
			velocity.y = 3.8
	else:
		if not is_on_floor():
			velocity.y -= GRAVITY * delta
		elif _jump_held or Input.is_key_pressed(KEY_SPACE):
			velocity.y = JUMP_VELOCITY

	move_and_slide()

	# Safety recovery if player falls below bedrock
	if global_position.y < -12.0 and _world != null:
		var sy := _world.find_spawn_y(int(floor(global_position.x)), int(floor(global_position.z)))
		global_position.y = float(sy) + 2.0
		velocity.y = 0.0

	_update_target_block()

	var wp := Vector3i(int(floor(global_position.x)), int(floor(global_position.y)), int(floor(global_position.z)))
	if wp != _last_coords:
		_last_coords = wp
		coords_updated.emit(wp, WorldManager.world_to_chunk(wp))

func _update_target_block() -> void:
	raycast.force_raycast_update()
	if not raycast.is_colliding():
		_has_target = false
		_highlight_box.visible = false
		return

	var hit_point := raycast.get_collision_point()
	var hit_normal := raycast.get_collision_normal()
	var inside := hit_point - hit_normal * 0.05
	var outside := hit_point + hit_normal * 0.05

	_target_break_pos = Vector3i(int(floor(inside.x)), int(floor(inside.y)), int(floor(inside.z)))
	_target_place_pos = Vector3i(int(floor(outside.x)), int(floor(outside.y)), int(floor(outside.z)))
	_has_target = true

	_highlight_box.global_position = Vector3(_target_break_pos) + Vector3(0.5, 0.5, 0.5)
	_highlight_box.visible = true
