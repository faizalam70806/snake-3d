extends Node3D

const GRID_WIDTH: int = 24
const GRID_HEIGHT: int = 20

const INITIAL_INTERVAL: float = 0.14
const MIN_INTERVAL: float = 0.07
const INTERVAL_STEP: float = 0.003
const BONUS_DURATION: float = 7.0

# Game State
var snake: Array[Vector2i] = []
var direction: Vector2i = Vector2i(1, 0)
var buffered_direction: Vector2i = Vector2i(1, 0)
var next_turn_queue: Array[Vector2i] = []

var normal_food: Vector2i = Vector2i.ZERO
var bonus_food: Vector2i = Vector2i(-1, -1)
var bonus_active: bool = false
var bonus_timer: float = 0.0

var score: int = 0
var high_score: int = 0
var food_eaten: int = 0
var bonus_eaten: int = 0
var steps_moved: int = 0

var move_interval: float = INITIAL_INTERVAL
var move_timer: float = 0.0
var alive: bool = true
var paused: bool = false
var waiting_for_start: bool = true
var won: bool = false
var previous_snake: Array[Vector2i] = []
@onready var arena = $Arena
var new_high_score_achieved: bool = false

const SoundGeneratorScript = preload("res://sound_generator.gd")

# Visual & Animation
var tongue_timer: float = 0.0
var pulse_timer: float = 0.0

# Audio
@onready var audio_player: AudioStreamPlayer = $AudioPlayer
var sound_eat: AudioStreamWAV
var sound_bonus: AudioStreamWAV
var sound_turn: AudioStreamWAV
var sound_die: AudioStreamWAV
var sound_highscore: AudioStreamWAV

# The existing controller drives the new 3D presentation.
var score_label: Label
var high_score_label: Label
var length_label: Label
var speed_label: Label
var game_over_panel: Control
var game_over_score: Label
var game_over_high: Label
var pause_panel: Control

# CLI / Testing
var screenshot_path: String = ""
var screenshot_mode: bool = false
var screenshot_frames: int = 0

var self_test_path: String = ""
var self_test_mode: bool = false
var self_test_initial_pos: Vector2i = Vector2i.ZERO
var self_test_step_move: bool = false
var self_test_step_act: bool = false
var self_test_step_hud: bool = false
var self_test_ticks: int = 0


func _ready() -> void:
	arena.build(self)
	score_label = arena.score_label
	high_score_label = arena.high_score_label
	length_label = arena.length_label
	speed_label = arena.speed_label
	game_over_panel = arena.game_over_panel
	game_over_score = arena.game_over_score
	game_over_high = arena.game_over_high
	pause_panel = arena.pause_panel
	parse_cli_arguments()
	init_audio()
	load_high_score()
	
	if self_test_mode:
		setup_self_test()
	else:
		start_new_game()
		
	if screenshot_mode:
		arena.start_panel.hide()
		waiting_for_start = true
		snake.assign([Vector2i(14, 10), Vector2i(13, 10), Vector2i(12, 10), Vector2i(11, 10), Vector2i(10, 10), Vector2i(9, 10), Vector2i(8, 10), Vector2i(8, 11), Vector2i(8, 12), Vector2i(7, 12), Vector2i(6, 12)])
		previous_snake.assign(snake)
		normal_food = Vector2i(17, 8)
		update_hud()


func parse_cli_arguments() -> void:
	var args: Array[String] = []
	args.append_array(OS.get_cmdline_args())
	args.append_array(OS.get_cmdline_user_args())
	
	var i: int = 0
	while i < args.size():
		var arg: String = args[i]
		if arg == "--screenshot" and i + 1 < args.size():
			screenshot_mode = true
			screenshot_path = args[i + 1]
			i += 1
		elif arg.begins_with("--screenshot="):
			screenshot_mode = true
			screenshot_path = arg.substr(13)
		elif arg == "--self-test" and i + 1 < args.size():
			self_test_mode = true
			self_test_path = args[i + 1]
			i += 1
		elif arg.begins_with("--self-test="):
			self_test_mode = true
			self_test_path = arg.substr(12)
		i += 1


func normalize_file_path(p: String) -> String:
	if p.is_absolute_path() or p.begins_with("res://") or p.begins_with("user://"):
		return p
	var cwd: String = OS.get_environment("PWD")
	if cwd.is_empty():
		return ProjectSettings.globalize_path("res://" + p)
	return cwd.path_join(p)


func init_audio() -> void:
	sound_eat = SoundGeneratorScript.create_beep(480.0, 780.0, 0.08, 0.3, "square")
	sound_bonus = SoundGeneratorScript.create_beep(600.0, 1200.0, 0.16, 0.35, "sine")
	sound_turn = SoundGeneratorScript.create_beep(380.0, 360.0, 0.02, 0.15, "triangle")
	sound_die = SoundGeneratorScript.create_beep(260.0, 70.0, 0.30, 0.45, "noise")
	sound_highscore = SoundGeneratorScript.create_beep(520.0, 1040.0, 0.25, 0.4, "sine")


func play_sound(s: AudioStreamWAV) -> void:
	if self_test_mode:
		return
	if audio_player and s:
		audio_player.stream = s
		audio_player.play()


func load_high_score() -> void:
	high_score = 0
	if FileAccess.file_exists("user://snake_highscore.dat"):
		var f := FileAccess.open("user://snake_highscore.dat", FileAccess.READ)
		if f:
			high_score = f.get_32()
			f.close()
	update_hud()


func save_high_score() -> void:
	if self_test_mode or screenshot_mode:
		return
	var f := FileAccess.open("user://snake_highscore.dat", FileAccess.WRITE)
	if f:
		f.store_32(high_score)
		f.close()


func start_new_game() -> void:
	alive = true
	won = false
	paused = false
	bonus_food = Vector2i(-1, -1)
	if arena:
		arena.clear_effects()
	score = 0
	food_eaten = 0
	bonus_eaten = 0
	steps_moved = 0
	new_high_score_achieved = false
	move_interval = INITIAL_INTERVAL
	move_timer = 0.0
	bonus_active = false
	bonus_timer = 0.0
	next_turn_queue.clear()
	
	# Initial snake: 3 segments starting at (6, 10) facing right
	direction = Vector2i(1, 0)
	buffered_direction = direction
	snake.clear()
	snake.append(Vector2i(6, 10))
	snake.append(Vector2i(5, 10))
	snake.append(Vector2i(4, 10))
	previous_snake.assign(snake)
	
	spawn_normal_food()
	
	if game_over_panel:
		game_over_panel.visible = false
	if pause_panel:
		pause_panel.visible = false
		
	update_hud()



func setup_self_test() -> void:
	start_new_game()
	waiting_for_start = false
	arena.start_panel.hide()
	move_interval = 0.04 # fast tick for instant automated check
	self_test_initial_pos = snake[0]
	# Place normal food exactly 2 steps ahead to guarantee an eat event
	normal_food = Vector2i(snake[0].x + 2, snake[0].y)


func spawn_normal_food() -> void:
	var open_cells: Array[Vector2i] = []
	for x in range(GRID_WIDTH):
		for y in range(GRID_HEIGHT):
			var cell := Vector2i(x, y)
			if cell not in snake and (not bonus_active or cell != bonus_food):
				open_cells.append(cell)
	if open_cells.is_empty():
		if snake.size() == GRID_WIDTH * GRID_HEIGHT:
			won = true
			trigger_game_over()
		elif bonus_active:
			normal_food = bonus_food
			bonus_active = false
			bonus_food = Vector2i(-1, -1)
		return
	normal_food = open_cells[randi() % open_cells.size()]


func try_spawn_bonus_food() -> void:
	if bonus_active:
		return
	if randf() < 0.20:
		var open_cells: Array[Vector2i] = []
		for x in range(GRID_WIDTH):
			for y in range(GRID_HEIGHT):
				var cell := Vector2i(x, y)
				if cell not in snake and cell != normal_food:
					open_cells.append(cell)
		if not open_cells.is_empty():
			bonus_food = open_cells[randi() % open_cells.size()]
			bonus_active = true
			bonus_timer = BONUS_DURATION


func queue_turn(new_dir: Vector2i) -> void:
	var last_planned: Vector2i = direction
	if not next_turn_queue.is_empty():
		last_planned = next_turn_queue.back()
	elif buffered_direction != direction:
		last_planned = buffered_direction

	# Prevent 180-degree immediate reversal
	if new_dir != -last_planned and new_dir != last_planned:
		if next_turn_queue.size() < 2:
			next_turn_queue.append(new_dir)
			play_sound(sound_turn)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.is_pressed() and not event.is_echo():
		var key: Key = event.keycode
		
		# Restart
		if key == KEY_R or (not alive and key == KEY_SPACE):
			begin_run()
			return
			
		if waiting_for_start:
			if key in [KEY_SPACE, KEY_ENTER, KEY_UP, KEY_DOWN, KEY_LEFT, KEY_RIGHT, KEY_W, KEY_A, KEY_S, KEY_D]:
				begin_run()
			else:
				return
			if key in [KEY_SPACE, KEY_ENTER]:
				return
		# Pause
		if alive and (key == KEY_P or key == KEY_ESCAPE or key == KEY_SPACE):
			toggle_pause()
			return
			
		if not alive or paused:
			return
			
		# Directions
		match key:
			KEY_UP, KEY_W:
				queue_turn(Vector2i(0, -1))
			KEY_DOWN, KEY_S:
				queue_turn(Vector2i(0, 1))
			KEY_LEFT, KEY_A:
				queue_turn(Vector2i(-1, 0))
			KEY_RIGHT, KEY_D:
				queue_turn(Vector2i(1, 0))


func toggle_pause() -> void:
	if not alive or waiting_for_start:
		return
	paused = not paused
	if pause_panel:
		pause_panel.visible = paused



func begin_run() -> void:
	waiting_for_start = false
	arena.start_panel.hide()
	start_new_game()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and alive and not paused and not waiting_for_start and not self_test_mode and not screenshot_mode:
		toggle_pause()


func _process(delta: float) -> void:
	pulse_timer += delta * 4.0
	tongue_timer += delta * 3.0
	
	
	if bonus_active and alive and not paused and not waiting_for_start:
		bonus_timer -= delta
		if bonus_timer <= 0.0:
			bonus_active = false
			bonus_food = Vector2i(-1, -1)
	
	if alive and not paused and not waiting_for_start:
		move_timer += delta
		while move_timer >= move_interval and alive:
			move_timer -= move_interval
			step_snake()
			

	
	arena.render_game(self, delta)

	# Screenshot handling
	if screenshot_mode:
		screenshot_frames += 1
		if screenshot_frames >= 120:
			take_screenshot_and_exit()
			
	# Self test tick check
	if self_test_mode and not self_test_path.is_empty():
		check_self_test_completion()


func step_snake() -> void:
	# Consume next queued turn
	if not next_turn_queue.is_empty():
		buffered_direction = next_turn_queue.pop_front()
	
	if buffered_direction != -direction:
		direction = buffered_direction
		
	var head: Vector2i = snake[0]
	var next_head: Vector2i = head + direction
	
	# Wall collision
	if next_head.x < 0 or next_head.x >= GRID_WIDTH or next_head.y < 0 or next_head.y >= GRID_HEIGHT:
		trigger_game_over()
		return
		
	# Self collision (exclude tail if it will vacate, unless growing)
	var will_grow: bool = (next_head == normal_food) or (bonus_active and next_head == bonus_food)
	for i in range(snake.size()):
		if not will_grow and i == snake.size() - 1:
			continue
		if snake[i] == next_head:
			trigger_game_over()
			return
			
	previous_snake.assign(snake)
	# Move head
	snake.push_front(next_head)
	steps_moved += 1
	
	if self_test_mode and next_head != self_test_initial_pos:
		self_test_step_move = true
		
	# Food collision
	if next_head == normal_food:
		score += 10
		food_eaten += 1
		add_score_popup(Vector2(next_head), "+10", Color("#2ecc71"))
		spawn_particles(Vector2(next_head), Color("#e74c3c"))
		play_sound(sound_eat)
		
		if self_test_mode:
			self_test_step_act = true
			
		# Increase speed
		move_interval = maxf(MIN_INTERVAL, move_interval - INTERVAL_STEP)
		
		# Check high score
		if score > high_score:
			high_score = score
			if not new_high_score_achieved:
				new_high_score_achieved = true
				play_sound(sound_highscore)
			save_high_score()
			
		spawn_normal_food()
		if alive:
			try_spawn_bonus_food()
		
	elif bonus_active and next_head == bonus_food:
		score += 30
		move_interval = maxf(MIN_INTERVAL, move_interval - INTERVAL_STEP)
		bonus_eaten += 1
		bonus_active = false
		bonus_food = Vector2i(-1, -1)
		add_score_popup(Vector2(next_head), "+30 BONUS!", Color("#f1c40f"))
		spawn_particles(Vector2(next_head), Color("#f1c40f"), 20)
		play_sound(sound_bonus)
		
		if score > high_score:
			high_score = score
			new_high_score_achieved = true
			save_high_score()
			
	else:
		# Remove tail segment
		snake.pop_back()
		
	if snake.size() == GRID_WIDTH * GRID_HEIGHT and alive:
		won = true
		trigger_game_over()
	update_hud()


func trigger_game_over() -> void:
	alive = false
	arena.end_title.text = "ARENA COMPLETE" if won else "END OF THE LINE"
	play_sound(sound_die)
	
	if score > high_score:
		high_score = score
		save_high_score()
		
	if game_over_panel:
		game_over_panel.visible = true
		if game_over_score:
			game_over_score.text = "Final Score: %d   Length: %d" % [score, snake.size()]
		if game_over_high:
			game_over_high.visible = new_high_score_achieved
			
	update_hud()


func update_hud() -> void:
	if score_label:
		score_label.text = "%03d" % score
	if high_score_label:
		high_score_label.text = "%03d" % high_score
	if length_label:
		length_label.text = "%02d" % snake.size()
	if speed_label:
		var speed_multiplier: float = INITIAL_INTERVAL / move_interval
		speed_label.text = "%.1fx" % speed_multiplier
		
	if self_test_mode and score_label and score_label.is_inside_tree() and score_label.visible:
		self_test_step_hud = true


func check_self_test_completion() -> void:
	self_test_ticks += 1
	if self_test_step_move and self_test_step_act and self_test_step_hud:
		finish_self_test(true)
	elif self_test_ticks > 60: # fallback timeout after ~1.5s
		finish_self_test(false)


func finish_self_test(success: bool) -> void:
	var result: Dictionary = {
		"version": 1,
		"steps": [
			{
				"step": "move",
				"passed": self_test_step_move,
				"detail": "Snake moved %d steps on the 24x20 grid to position %s" % [steps_moved, str(snake[0])]
			},
			{
				"step": "act",
				"passed": self_test_step_act,
				"detail": "Snake ate apple, grew to %d segments, score increased to %d" % [snake.size(), score]
			},
			{
				"step": "hud",
				"passed": self_test_step_hud,
				"detail": "Score, high score, length, and speed indicators drawn on screen"
			}
		]
	}
	
	var out_path: String = normalize_file_path(self_test_path)
	var dir: String = out_path.get_base_dir()
	if not dir.is_empty() and not DirAccess.dir_exists_absolute(dir):
		DirAccess.make_dir_recursive_absolute(dir)
		
	var file := FileAccess.open(out_path, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(result, "\t"))
		file.close()
	else:
		push_error("Failed to write self-test results to " + out_path)
		
	get_tree().quit(0 if success else 1)


func take_screenshot_and_exit() -> void:
	await RenderingServer.frame_post_draw
	var img: Image = get_viewport().get_texture().get_image()
	var out_path: String = normalize_file_path(screenshot_path)
	var dir: String = out_path.get_base_dir()
	if not dir.is_empty() and not DirAccess.dir_exists_absolute(dir):
		DirAccess.make_dir_recursive_absolute(dir)
	var err: Error = img.save_png(out_path)
	if err != OK:
		push_error("Failed to save screenshot to " + out_path + " code: " + str(err))
	get_tree().quit(0)


func add_score_popup(pos: Vector2, text: String, color: Color) -> void:
	arena.score_popup(Vector2i(pos), text, color)


func spawn_particles(pos: Vector2, color: Color, count: int = 12) -> void:
	arena.burst(Vector2i(pos), color, count)

