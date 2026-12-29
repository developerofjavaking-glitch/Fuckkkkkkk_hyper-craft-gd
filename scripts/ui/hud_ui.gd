extends CanvasLayer
## In-game mobile HUD: crosshair, block hotbar, Jump/Break/Place buttons,
## compact coordinate/chunk debug readout, and Pause/Save menu.

@export var player_path: NodePath
@export var world_manager_path: NodePath

@onready var coords_label: Label = $TopLeft/CoordsLabel
@onready var chunk_label: Label = $TopLeft/ChunkLabel
@onready var hotbar_container: HBoxContainer = $HotbarWrap/Hotbar
@onready var pause_overlay: Control = $PauseOverlay
@onready var render_slider: HSlider = $PauseOverlay/Panel/VBox/RenderRow/RenderSlider
@onready var render_val: Label = $PauseOverlay/Panel/VBox/RenderRow/RenderVal
@onready var sens_slider: HSlider = $PauseOverlay/Panel/VBox/SensRow/SensSlider
@onready var sens_val: Label = $PauseOverlay/Panel/VBox/SensRow/SensVal
@onready var world_info_label: Label = $PauseOverlay/Panel/VBox/WorldInfoLabel

var _player: VoxelPlayer = null
var _world: WorldManager = null
var _slot_buttons: Array[Button] = []

func _ready() -> void:
	if not player_path.is_empty():
		_player = get_node_or_null(player_path)
	if not world_manager_path.is_empty():
		_world = get_node_or_null(world_manager_path)

	_build_hotbar()
	pause_overlay.visible = false

	render_slider.value = GameState.render_distance
	render_val.text = "%d" % GameState.render_distance
	sens_slider.value = GameState.look_sensitivity * 1000.0
	sens_val.text = "%.1f" % (GameState.look_sensitivity * 1000.0)
	world_info_label.text = "World: %s  |  Seed: %d" % [GameState.active_world_name, GameState.active_seed]

	if _player != null:
		_player.hotbar_selection_changed.connect(_on_hotbar_changed)
		_player.coords_updated.connect(_on_coords_updated)
		_on_hotbar_changed(0, _player.get_selected_block_id())

	if _world != null:
		_world.chunk_stats_updated.connect(_on_chunk_stats)

func _build_hotbar() -> void:
	for child in hotbar_container.get_children():
		child.queue_free()
	_slot_buttons.clear()

	for i in range(BlockRegistry.HOTBAR_BLOCKS.size()):
		var bid: int = BlockRegistry.HOTBAR_BLOCKS[i]
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(62, 56)
		btn.focus_mode = Control.FOCUS_NONE
		btn.text = BlockRegistry.get_name_for(bid)
		btn.add_theme_font_size_override("font_size", 11)
		btn.add_theme_color_override("font_color", Color.WHITE)
		btn.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
		btn.add_theme_constant_override("shadow_offset_x", 1)
		btn.add_theme_constant_override("shadow_offset_y", 1)
		var slot_idx := i
		btn.pressed.connect(func() -> void:
			if _player != null:
				_player.select_hotbar_slot(slot_idx)
		)
		hotbar_container.add_child(btn)
		_slot_buttons.append(btn)

func _style_slot_button(btn: Button, block_id: int, selected: bool) -> void:
	var sb := StyleBoxFlat.new()
	var c := BlockRegistry.get_color_for(block_id)
	sb.bg_color = c.darkened(0.28)
	sb.border_width_left = 4 if selected else 2
	sb.border_width_top = 4 if selected else 2
	sb.border_width_right = 4 if selected else 2
	sb.border_width_bottom = 4 if selected else 2
	sb.border_color = Color(1.0, 1.0, 1.0, 1.0) if selected else Color(0.18, 0.18, 0.18, 0.9)
	btn.add_theme_stylebox_override("normal", sb)
	btn.add_theme_stylebox_override("hover", sb)
	btn.add_theme_stylebox_override("pressed", sb)

func _on_hotbar_changed(slot_index: int, _block_id: int) -> void:
	for i in range(_slot_buttons.size()):
		var bid: int = BlockRegistry.HOTBAR_BLOCKS[i]
		_style_slot_button(_slot_buttons[i], bid, i == slot_index)

func _on_coords_updated(wp: Vector3i, cc: Vector2i) -> void:
	coords_label.text = "XYZ: %d / %d / %d" % [wp.x, wp.y, wp.z]
	if _world != null:
		chunk_label.text = "Chunk: %d, %d  |  Loaded: %d" % [cc.x, cc.y, _world.loaded_chunks.size()]

func _on_chunk_stats(loaded_count: int, cc: Vector2i) -> void:
	chunk_label.text = "Chunk: %d, %d  |  Loaded: %d" % [cc.x, cc.y, loaded_count]

func _on_jump_button_down() -> void:
	if _player != null:
		_player.set_jump_held(true)

func _on_jump_button_up() -> void:
	if _player != null:
		_player.set_jump_held(false)

func _on_break_button_pressed() -> void:
	if _player != null:
		_player.action_break()

func _on_place_button_pressed() -> void:
	if _player != null:
		_player.action_place()

func _on_pause_button_pressed() -> void:
	var show := not pause_overlay.visible
	pause_overlay.visible = show
	if _player != null:
		_player.set_paused(show)

func _on_resume_button_pressed() -> void:
	pause_overlay.visible = false
	if _player != null:
		_player.set_paused(false)

func _on_render_slider_value_changed(value: float) -> void:
	var iv := int(round(value))
	GameState.render_distance = iv
	GameState.save_settings()
	render_val.text = "%d" % iv
	if _world != null:
		_world.update_render_distance(iv)

func _on_sens_slider_value_changed(value: float) -> void:
	GameState.look_sensitivity = value / 1000.0
	GameState.save_settings()
	sens_val.text = "%.1f" % value

func _on_save_quit_pressed() -> void:
	if _world != null:
		_world.save_modifications()
	get_tree().change_scene_to_file("res://scenes/lobby.tscn")
