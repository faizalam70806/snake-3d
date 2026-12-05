extends SceneTree

var game
var checks := 0
var failures: Array[String] = []

func _initialize() -> void:
	call_deferred("run")

func check(condition: bool, description: String) -> void:
	checks += 1
	if not condition:
		failures.append(description)
	print(("PASS " if condition else "FAIL ") + description)

func reset() -> void:
	game.begin_run()
	game.normal_food = Vector2i(23, 19)

func run() -> void:
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	game.self_test_mode = true
	check(game.waiting_for_start, "New session waits for player input")
	check(game.arena.camera.current and game.arena.apple is Node3D, "Real 3D camera and food are active")
	reset()
	game.step_snake()
	check(game.snake[0] == Vector2i(7, 10) and game.snake.size() == 3, "Movement preserves length")
	game.normal_food = Vector2i(8, 10)
	game.step_snake()
	check(game.score == 10 and game.snake.size() == 4, "Apple awards ten points and grows snake")
	check(game.move_interval < game.INITIAL_INTERVAL, "Eating increases pace")
	check(game.score_label.text == "010", "Score appears in HUD")
	reset()
	game.queue_turn(Vector2i.LEFT)
	check(game.next_turn_queue.is_empty(), "Immediate reversal is rejected")
	game.queue_turn(Vector2i.UP)
	game.queue_turn(Vector2i.LEFT)
	game.queue_turn(Vector2i.DOWN)
	check(game.next_turn_queue.size() == 2, "Turn queue has a two-turn limit")
	game.step_snake()
	game.step_snake()
	check(game.snake[0] == Vector2i(5, 9), "Buffered corner turns execute in order")
	reset()
	game.snake.assign([Vector2i(23, 10), Vector2i(22, 10), Vector2i(21, 10)])
	game.step_snake()
	check(not game.alive and game.game_over_panel.visible, "Wall collision ends the round")
	reset()
	game.snake.assign([Vector2i(5, 5), Vector2i(5, 6), Vector2i(6, 6), Vector2i(6, 5), Vector2i(7, 5)])
	game.step_snake()
	check(not game.alive, "Body collision ends the round")
	reset()
	game.snake.assign([Vector2i(5, 5), Vector2i(5, 6), Vector2i(6, 6), Vector2i(6, 5)])
	game.step_snake()
	check(game.alive and game.snake[0] == Vector2i(6, 5), "Moving into the vacating tail is legal")
	reset()
	game.bonus_food = Vector2i(7, 10)
	game.bonus_active = true
	game.bonus_timer = 7.0
	game.step_snake()
	check(game.score == 30 and game.snake.size() == 4 and not game.bonus_active, "Golden fruit awards thirty points and growth")
	reset()
	game.bonus_active = true
	game.bonus_timer = 4.0
	game.toggle_pause()
	var head: Vector2i = game.snake[0]
	game._process(0.5)
	check(game.snake[0] == head and game.bonus_timer == 4.0, "Pause freezes movement and bonus countdown")
	game.toggle_pause()
	check(not game.paused and not game.pause_panel.visible, "Resume closes the pause panel")
	game._process(0.1)
	check(game.bonus_timer < 4.0, "Bonus countdown resumes")
	reset()
	check(game.score == 0 and game.snake.size() == 3 and game.alive and not game.paused, "Restart restores a clean round")
	game.snake.clear()
	game.snake.append(Vector2i(22, 19))
	for x in range(24):
		for y in range(20):
			var cell := Vector2i(x, y)
			if cell != Vector2i(22, 19) and cell != Vector2i(23, 19):
				game.snake.append(cell)
	game.normal_food = Vector2i(23, 19)
	game.step_snake()
	check(game.won and not game.alive and game.snake.size() == 480, "Filling the entire board wins the game")
	game.arena.toggle_audio()
	check(AudioServer.is_bus_mute(0) and game.arena.sound_button.text == "Sound: OFF", "Sound button mutes effects")
	game.arena.toggle_audio()
	check(not AudioServer.is_bus_mute(0), "Sound button restores effects")
	reset()
	var event := InputEventKey.new()
	event.keycode = KEY_SPACE
	event.pressed = true
	game._unhandled_input(event)
	check(game.paused, "Space pauses an active round")
	game._unhandled_input(event)
	check(not game.paused, "Space resumes a paused round")
	game.bonus_active = true
	game.bonus_timer = 0.01
	game._process(0.02)
	check(not game.bonus_active and game.bonus_food == Vector2i(-1, -1), "Expired bonus is removed")
	game.queue_free()
	await process_frame
	await process_frame
	print("RESULT: %d/%d checks passed" % [checks - failures.size(), checks])
	quit(0 if failures.is_empty() else 1)
