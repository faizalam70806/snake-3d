extends Node3D

const INK := Color("101e26")
const MINT := Color("b9f77a")
const MUTED := Color("77969a")
# Button symbols are drawn as vector icons rather than text: the web build has
# no system fonts to supply arrow glyphs missing from Godot's default font.
const ICON_PATHS := {
	"left": "M19 12H5M11 6l-6 6 6 6",
	"up": "M12 19V5M6 11l6-6 6 6",
	"down": "M12 5v14M6 13l6 6 6-6",
	"right": "M5 12h14M13 6l6 6-6 6",
	"restart": "M20 12a8 8 0 1 1-2.34-5.66L20 8M20 3v5h-5",
	"play": "M8 5v14l11-7z",
}
var icons := {}
var camera: Camera3D
var segments: Array[Node3D] = []
var apple: Node3D
var bonus: Node3D
var effects: Node3D
var score_label: Label
var high_score_label: Label
var length_label: Label
var speed_label: Label
var game_over_panel: Control
var game_over_score: Label
var game_over_high: Label
var pause_panel: Control
var start_panel: Control
var end_title: Label
var status_label: Label
var bonus_label: Label
var pause_button: Button
var sound_button: Button
var clock_time := 0.0
var body_material: StandardMaterial3D
var head_material: StandardMaterial3D
var eye_material: StandardMaterial3D
var pupil_material: StandardMaterial3D
var game

func material(color: Color, metallic := 0.0, emission := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.metallic = metallic
	m.roughness = 0.58
	if emission > 0.0:
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = emission
	return m

func mesh_at(parent: Node3D, mesh: Mesh, pos: Vector3, mat: Material) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = mat
	node.position = pos
	parent.add_child(node)
	return node

func box(parent: Node3D, pos: Vector3, size: Vector3, mat: Material) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	return mesh_at(parent, mesh, pos, mat)

func sphere(parent: Node3D, pos: Vector3, radius: float, mat: Material) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh.radial_segments = 20
	mesh.rings = 12
	return mesh_at(parent, mesh, pos, mat)

func cell_position(cell: Vector2i) -> Vector3:
	return Vector3(cell.x - 11.5, 0.48, cell.y - 9.5)

func build(controller) -> void:
	game = controller
	var world := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("0b171e")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("adc8d6")
	env.ambient_light_energy = 0.40
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	world.environment = env
	add_child(world)
	camera = Camera3D.new()
	add_child(camera)
	camera.position = Vector3(10, 28, 30)
	camera.look_at(Vector3(0, 0, 0))
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 31.8
	camera.current = true
	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-58, -25, 0)
	key.light_color = Color("e0ffe0")
	key.light_energy = 0.85
	key.shadow_enabled = true
	key.directional_shadow_max_distance = 70
	add_child(key)
	var fill := OmniLight3D.new()
	fill.position = Vector3(8, 8, -8)
	fill.light_color = Color("59cbd5")
	fill.light_energy = 0.4
	fill.omni_range = 30
	add_child(fill)
	box(self, Vector3(0, -1.2, 0), Vector3(200, 0.2, 200), material(Color("0c1b23")))
	box(self, Vector3(0, -0.55, 0), Vector3(25.4, 0.9, 21.4), material(Color("152e35"), 0.35))
	var tile_a := material(Color("1d3a40"), 0.15)
	var tile_b := material(Color("203e44"), 0.15)
	for x in range(24):
		for z in range(20):
			box(self, Vector3(x - 11.5, -0.08, z - 9.5), Vector3(0.97, 0.16, 0.97), tile_a if (x + z) % 2 == 0 else tile_b)
	var rail := material(Color("71c3a2"), 0.4, 0.3)
	for z in [-10.2, 10.2]:
		box(self, Vector3(0, 0.02, z), Vector3(24.6, 0.13, 0.13), rail)
	for x in [-12.2, 12.2]:
		box(self, Vector3(x, 0.02, 0), Vector3(0.13, 0.13, 20.5), rail)
	for x in [-12.35, 12.35]:
		for z in [-10.35, 10.35]:
			box(self, Vector3(x, 0.08, z), Vector3(0.45, 0.28, 0.45), material(MINT, 0.1, 0.5))
	body_material = material(Color("8ed76e"), 0.15)
	head_material = material(MINT, 0.12)
	eye_material = material(Color("f4ffe9"))
	pupil_material = material(Color("132e2a"))
	apple = Node3D.new()
	add_child(apple)
	var fruit := sphere(apple, Vector3.ZERO, 0.39, material(Color("ff8051"), 0.2, 0.2))
	fruit.scale = Vector3(1, 0.92, 1)
	box(apple, Vector3(0, 0.4, 0), Vector3(0.07, 0.23, 0.07), material(Color("97614a")))
	var leaf := sphere(apple, Vector3(0.14, 0.48, 0), 0.16, head_material)
	leaf.scale = Vector3(1.3, 0.25, 0.7)
	var ring := TorusMesh.new()
	ring.inner_radius = 0.51
	ring.outer_radius = 0.55
	mesh_at(apple, ring, Vector3(0, -0.36, 0), material(Color("f79859"), 0.2, 0.5))
	bonus = Node3D.new()
	add_child(bonus)
	var gem := box(bonus, Vector3.ZERO, Vector3(0.6, 0.6, 0.6), material(Color("ffdc70"), 0.6, 0.5))
	gem.rotation_degrees = Vector3(35, 0, 45)
	effects = Node3D.new()
	add_child(effects)
	build_ui()

func style(bg: Color, border := Color.TRANSPARENT, radius := 16) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(1)
	s.set_corner_radius_all(radius)
	s.content_margin_left = 24
	s.content_margin_right = 24
	s.content_margin_top = 20
	s.content_margin_bottom = 20
	return s

func label(parent: Node, text: String, size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	parent.add_child(l)
	return l

func icon(icon_name: String) -> Texture2D:
	if not icons.has(icon_name):
		var fill := "#fff" if icon_name == "play" else "none"
		var svg := "<svg xmlns='http://www.w3.org/2000/svg' width='16' height='16' viewBox='0 0 24 24'><path d='%s' fill='%s' stroke='#fff' stroke-width='2.2' stroke-linecap='round' stroke-linejoin='round'/></svg>" % [ICON_PATHS[icon_name], fill]
		var image := Image.new()
		image.load_svg_from_string(svg, 2.0)
		image.generate_mipmaps()
		icons[icon_name] = ImageTexture.create_from_image(image)
	return icons[icon_name]

func button(parent: Node, text: String, callback: Callable, primary := false, icon_name := "") -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(130, 46)
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", 15)
	b.add_theme_color_override("font_color", INK if primary else Color("d7e7df"))
	b.add_theme_color_override("font_hover_color", INK if primary else Color.WHITE)
	b.add_theme_color_override("font_pressed_color", INK)
	b.add_theme_color_override("icon_normal_color", INK if primary else Color("d7e7df"))
	b.add_theme_color_override("icon_hover_color", INK if primary else Color.WHITE)
	b.add_theme_color_override("icon_pressed_color", INK)
	b.add_theme_color_override("icon_hover_pressed_color", INK)
	b.add_theme_constant_override("icon_max_width", 16)
	b.add_theme_constant_override("h_separation", 10)
	b.icon_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	b.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	if not icon_name.is_empty():
		b.icon = icon(icon_name)
	b.add_theme_stylebox_override("normal", style(MINT if primary else Color("1c333b"), Color("35504c"), 10))
	b.add_theme_stylebox_override("hover", style(Color("d0ff9d") if primary else Color("2a4c51"), MINT, 10))
	b.add_theme_stylebox_override("pressed", style(Color("80b75b"), MINT, 10))
	b.pressed.connect(callback)
	parent.add_child(b)
	return b

func build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(root)
	var top := HBoxContainer.new()
	root.add_child(top)
	top.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	top.offset_left = 42
	top.offset_top = 28
	top.offset_right = -42
	top.add_theme_constant_override("separation", 36)
	var brand := VBoxContainer.new()
	brand.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(brand)
	label(brand, "S N A K E", 32, Color("e7f4e4"))
	label(brand, "T H I R D   D I M E N S I O N", 11, MINT)
	for item in ["SCORE", "PERSONAL BEST", "LENGTH", "PACE"]:
		var stat := VBoxContainer.new()
		top.add_child(stat)
		label(stat, item, 10, MUTED)
		var number := label(stat, "000", 29, MINT if item == "SCORE" else Color("e7f4e4"))
		match item:
			"SCORE": score_label = number
			"PERSONAL BEST": high_score_label = number
			"LENGTH": length_label = number
			"PACE": speed_label = number
	var line := ColorRect.new()
	root.add_child(line)
	line.color = Color("294047")
	line.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	line.offset_left = 42
	line.offset_right = -42
	line.offset_top = 112
	line.offset_bottom = 113
	status_label = label(root, "01  /  THE GRID", 12, MUTED)
	status_label.position = Vector2(44, 131)
	bonus_label = label(root, "", 12, Color("ffce78"))
	bonus_label.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	bonus_label.offset_left = -300
	bonus_label.offset_right = -44
	bonus_label.offset_top = 131
	bonus_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var bottom := HBoxContainer.new()
	root.add_child(bottom)
	bottom.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	bottom.offset_left = 42
	bottom.offset_right = -42
	bottom.offset_top = -88
	bottom.offset_bottom = -30
	bottom.add_theme_constant_override("separation", 12)
	var instructions := VBoxContainer.new()
	instructions.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bottom.add_child(instructions)
	label(instructions, "A little focus. A little hunger.", 17, Color("d7e7df"))
	label(instructions, "WASD / ARROWS  steer     SPACE  pause     R  restart", 12, MUTED)
	sound_button = button(bottom, "Sound: ON", toggle_audio)
	pause_button = button(bottom, "Pause  II", game.toggle_pause)
	button(bottom, "Restart", game.begin_run, false, "restart")
	start_panel = overlay(root)
	var start_box: VBoxContainer = start_panel.get_meta("box")
	center_label(start_box, "C L A S S I C   I N   A   N E W   D I M E N S I O N", 10, MINT)
	center_label(start_box, "Stay sharp. Grow long.", 30, Color("eef8e9"))
	center_label(start_box, "Collect the fruit. Find your rhythm.\nKeep clear of the edges and your own tail.", 15, MUTED)
	button(start_box, "Enter the arena", game.begin_run, true, "right")
	center_label(start_box, "or press SPACE to begin", 12, MUTED)
	pause_panel = overlay(root)
	var pause_box: VBoxContainer = pause_panel.get_meta("box")
	center_label(pause_box, "T A K E   A   B R E A T H", 11, MINT)
	center_label(pause_box, "On pause.", 34, Color("eef8e9"))
	center_label(pause_box, "Your next move can wait.", 16, MUTED)
	button(pause_box, "Back to the arena", game.toggle_pause, true)
	pause_panel.hide()
	game_over_panel = overlay(root)
	var end_box: VBoxContainer = game_over_panel.get_meta("box")
	end_title = center_label(end_box, "END OF THE LINE", 28, Color("eef8e9"))
	game_over_high = center_label(end_box, "NEW PERSONAL BEST", 12, MINT)
	game_over_score = center_label(end_box, "", 17, MUTED)
	button(end_box, "One more round", game.begin_run, true, "right")
	center_label(end_box, "Press R or SPACE to play again", 12, MUTED)
	game_over_panel.hide()
	# Mouse/touch controls complement the keyboard without obscuring the arena.
	var pad := HBoxContainer.new()
	root.add_child(pad)
	pad.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	pad.offset_left = 42
	pad.offset_top = -150
	pad.offset_bottom = -104
	pad.add_theme_constant_override("separation", 6)
	for entry in [["left", Vector2i.LEFT], ["up", Vector2i.UP], ["down", Vector2i.DOWN], ["right", Vector2i.RIGHT]]:
		var dir: Vector2i = entry[1]
		var steer := func():
			if game.waiting_for_start:
				game.begin_run()
			if game.alive and not game.paused:
				game.queue_turn(dir)
		var b := button(pad, "", steer, false, entry[0])
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.custom_minimum_size = Vector2(46, 40)
		b.add_theme_stylebox_override("normal", style(Color("152930"), Color("29434a"), 8))

func center_label(parent: Node, text: String, size: int, color: Color) -> Label:
	var l := label(parent, text, size, color)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l

func overlay(root: Control) -> PanelContainer:
	var panel := PanelContainer.new()
	root.add_child(panel)
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	panel.offset_left = -260
	panel.offset_right = 260
	panel.offset_top = -142
	panel.offset_bottom = 142
	panel.add_theme_stylebox_override("panel", style(Color(0.045, 0.10, 0.13, 0.97), Color("446251"), 20))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 16)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	panel.add_child(v)
	panel.set_meta("box", v)
	return panel

func toggle_audio() -> void:
	var muted := not AudioServer.is_bus_mute(0)
	AudioServer.set_bus_mute(0, muted)
	sound_button.text = "Sound: OFF" if muted else "Sound: ON"

func make_segment(index: int) -> Node3D:
	var segment := Node3D.new()
	add_child(segment)
	var body := sphere(segment, Vector3.ZERO, 0.49, head_material if index == 0 else body_material)
	body.scale = Vector3(1.0, 0.83, 1.0)
	if index == 0:
		for side in [-1, 1]:
			sphere(segment, Vector3(0.22, 0.29, side * 0.24), 0.14, eye_material)
			sphere(segment, Vector3(0.30, 0.35, side * 0.24), 0.10, pupil_material)
	else:
		box(segment, Vector3(0, 0.39, 0), Vector3(0.20, 0.035, 0.30), head_material)
	return segment

func render_game(state, delta: float) -> void:
	if not state.paused:
		clock_time += delta
	while segments.size() < state.snake.size():
		segments.append(make_segment(segments.size()))
	while segments.size() > state.snake.size():
		segments.pop_back().queue_free()
	var blend := clampf(state.move_timer / state.move_interval, 0.0, 1.0)
	if state.waiting_for_start or not state.alive:
		blend = 1.0
	for i in range(segments.size()):
		var target := cell_position(state.snake[i])
		var old := cell_position(state.previous_snake[mini(i, state.previous_snake.size() - 1)])
		segments[i].position = old.lerp(target, blend)
		if i == 0:
			segments[i].rotation.y = -atan2(float(state.direction.y), float(state.direction.x))
	apple.position = cell_position(state.normal_food) + Vector3(0, 0.10 + sin(clock_time * 3) * 0.10, 0)
	apple.rotation.y = clock_time * 0.5
	apple.visible = not state.won
	bonus.visible = state.bonus_active
	if state.bonus_active:
		bonus.position = cell_position(state.bonus_food) + Vector3(0, 0.25 + sin(clock_time * 4) * 0.15, 0)
		bonus.rotation.y = clock_time * 1.8
	bonus_label.text = "GOLDEN FRUIT  +30   /   %.1fs" % state.bonus_timer if state.bonus_active else "24 × 20   /   BOUNDLESS FOCUS"
	status_label.text = "01  /  " + ("READY WHEN YOU ARE" if state.waiting_for_start else ("PAUSED" if state.paused else ("IN THE FLOW" if state.alive else "ROUND COMPLETE")))
	pause_button.text = "Resume" if state.paused else "Pause  II"
	pause_button.icon = icon("play") if state.paused else null
	pause_button.disabled = state.waiting_for_start or not state.alive

func clear_effects() -> void:
	if effects:
		for child in effects.get_children():
			child.queue_free()

func burst(cell: Vector2i, color: Color, count: int) -> void:
	var mat := material(color, 0.2, 0.3)
	for i in range(count):
		var p := box(effects, cell_position(cell), Vector3.ONE * randf_range(0.07, 0.16), mat)
		var tween := p.create_tween().set_parallel(true)
		tween.tween_property(p, "position", p.position + Vector3(randf_range(-1.2, 1.2), randf_range(0.5, 1.9), randf_range(-1.2, 1.2)), 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tween.tween_property(p, "scale", Vector3.ZERO, 0.5)
		tween.chain().tween_callback(p.queue_free)

func score_popup(cell: Vector2i, text: String, color: Color) -> void:
	var l := Label3D.new()
	effects.add_child(l)
	l.text = text
	l.font_size = 64
	l.pixel_size = 0.012
	l.modulate = color
	l.outline_size = 8
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.position = cell_position(cell) + Vector3(0, 1, 0)
	var tween := l.create_tween().set_parallel(true)
	tween.tween_property(l, "position:y", 2.8, 0.85)
	tween.tween_property(l, "modulate:a", 0.0, 0.85)
	tween.chain().tween_callback(l.queue_free)
