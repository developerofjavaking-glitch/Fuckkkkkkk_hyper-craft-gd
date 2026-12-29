extends CanvasLayer
## Classic Minecraft-style Lobby UI controller:
## Main Menu, Saved Worlds List, Create New World (fresh random seed every time),
## Settings overlay, and Quit.

@onready var main_menu: Control = $MainMenu
@onready var worlds_panel: Control = $WorldsPanel
@onready var create_panel: Control = $CreateWorldPanel
@onready var settings_panel: Control = $SettingsPanel

@onready var worlds_list: VBoxContainer = $WorldsPanel/Panel/VBox/Scroll/WorldsList
@onready var empty_label: Label = $WorldsPanel/Panel/VBox/Scroll/WorldsList/EmptyLabel

@onready var world_name_input: LineEdit = $CreateWorldPanel/Panel/VBox/NameInput
@onready var seed_input: LineEdit = $CreateWorldPanel/Panel/VBox/SeedRow/SeedInput

@onready var render_slider: HSlider = $SettingsPanel/Panel/VBox/RenderRow/RenderSlider
@onready var render_val: Label = $SettingsPanel/Panel/VBox/RenderRow/RenderVal
@onready var sens_slider: HSlider = $SettingsPanel/Panel/VBox/SensRow/SensSlider
@onready var sens_val: Label = $SettingsPanel/Panel/VBox/SensRow/SensVal

@onready var splash_label: Label = $MainMenu/SplashLabel

var _splash_time: float = 0.0
var _splashes: Array[String] = [
	"Infinite Chunks!",
	"Rivers & Oceans!",
	"No Mobs! Pure Build!",
	"Mobile Touch Ready!",
	"Fresh Seed Every Time!",
]

func _ready() -> void:
	splash_label.text = _splashes[randi() % _splashes.size()]
	_show_screen(main_menu)

	render_slider.value = GameState.render_distance
	render_val.text = "%d" % GameState.render_distance
	sens_slider.value = GameState.look_sensitivity * 1000.0
	sens_val.text = "%.1f" % (GameState.look_sensitivity * 1000.0)

	_apply_minecraft_button_styles(self)

func _process(delta: float) -> void:
	if main_menu.visible:
		_splash_time += delta * 3.8
		var s := 1.0 + sin(_splash_time) * 0.055
		splash_label.scale = Vector2(s, s)

func _show_screen(target: Control) -> void:
	main_menu.visible = (target == main_menu)
	worlds_panel.visible = (target == worlds_panel)
	create_panel.visible = (target == create_panel)
	settings_panel.visible = (target == settings_panel)

func _apply_minecraft_button_styles(node: Node) -> void:
	if node is Button:
		var btn := node as Button
		if not btn.has_meta("styled"):
			_style_mc_button(btn)
	for child in node.get_children():
		_apply_minecraft_button_styles(child)

func _style_mc_button(btn: Button) -> void:
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color(0.45, 0.45, 0.45, 0.96)
	normal.border_width_left = 3
	normal.border_width_top = 3
	normal.border_width_right = 3
	normal.border_width_bottom = 5
	normal.border_color = Color(0.18, 0.18, 0.18, 1.0)
	normal.shadow_color = Color(0, 0, 0, 0.35)
	normal.shadow_size = 2

	var hover := normal.duplicate()
	hover.bg_color = Color(0.49, 0.56, 0.36, 0.98)
	hover.border_color = Color(0.95, 0.98, 0.85, 1.0)

	var pressed := normal.duplicate()
	pressed.bg_color = Color(0.32, 0.32, 0.32, 1.0)
	pressed.border_width_top = 5
	pressed.border_width_bottom = 3

	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", pressed)
	btn.add_theme_color_override("font_color", Color.WHITE)
	btn.add_theme_color_override("font_shadow_color", Color(0.12, 0.12, 0.12, 1.0))
	btn.add_theme_constant_override("shadow_offset_x", 2)
	btn.add_theme_constant_override("shadow_offset_y", 2)

func _on_play_pressed() -> void:
	_rebuild_worlds_list()
	_show_screen(worlds_panel)

func _on_open_create_pressed() -> void:
	world_name_input.text = "World %d" % (GameState.worlds.size() + 1)
	# Always auto-generate a brand-new random seed on every create
	seed_input.text = str(GameState.generate_random_seed())
	_show_screen(create_panel)

func _on_random_seed_pressed() -> void:
	seed_input.text = str(GameState.generate_random_seed())

func _on_create_and_play_pressed() -> void:
	var wname := world_name_input.text.strip_edges()
	var seed_text := seed_input.text.strip_edges()
	var custom_seed := -1
	if not seed_text.is_empty():
		if seed_text.is_valid_int():
			custom_seed = abs(int(seed_text))
		else:
			custom_seed = abs(seed_text.hash()) % 2147483000 + 1
	GameState.create_new_world(wname, custom_seed)
	get_tree().change_scene_to_file("res://scenes/main_world.tscn")

func _on_settings_pressed() -> void:
	_show_screen(settings_panel)

func _on_back_to_main_pressed() -> void:
	_show_screen(main_menu)

func _on_quit_pressed() -> void:
	get_tree().quit()

func _on_render_slider_changed(value: float) -> void:
	var iv := int(round(value))
	GameState.render_distance = iv
	GameState.save_settings()
	render_val.text = "%d" % iv

func _on_sens_slider_changed(value: float) -> void:
	GameState.look_sensitivity = value / 1000.0
	GameState.save_settings()
	sens_val.text = "%.1f" % value

func _rebuild_worlds_list() -> void:
	for child in worlds_list.get_children():
		if child != empty_label:
			child.queue_free()

	empty_label.visible = GameState.worlds.is_empty()
	for entry in GameState.worlds:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)

		var info_btn := Button.new()
		info_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info_btn.custom_minimum_size = Vector2(0, 58)
		info_btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		var w_name := str(entry.get("name", "World"))
		var w_seed := int(entry.get("seed", 0))
		info_btn.text = "  %s\n  Seed: %d" % [w_name, w_seed]
		_style_mc_button(info_btn)
		var captured := entry
		info_btn.pressed.connect(func() -> void:
			GameState.select_world(captured)
			get_tree().change_scene_to_file("res://scenes/main_world.tscn")
		)
		row.add_child(info_btn)

		var del_btn := Button.new()
		del_btn.custom_minimum_size = Vector2(88, 58)
		del_btn.text = "DELETE"
		_style_mc_button(del_btn)
		var del_id := str(entry.get("id", ""))
		del_btn.pressed.connect(func() -> void:
			GameState.delete_world(del_id)
			_rebuild_worlds_list()
		)
		row.add_child(del_btn)

		worlds_list.add_child(row)
