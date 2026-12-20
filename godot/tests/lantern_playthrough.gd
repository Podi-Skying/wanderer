extends SceneTree
## 第一夜的輸入回歸。只用玩家動作與對話確認，不傳送、不直接改血量或拆殼。
## godot --headless --path godot --fixed-fps 60 -s res://tests/lantern_playthrough.gd

var frame := 0
var held := []
var buffered := false
var healing := false
var healed := false
var launched := false
var hit := false
var rested := false
var fighting := false
var reload_pending := false
var saw_shell := false
var done := false
var shots := ""
var taken := {}
var campaign_before: PackedByteArray


func _init() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--captures="):
			shots = arg.trim_prefix("--captures=")
	campaign_before = _campaign()
	var title: TitleScreen = load("res://demo.tscn").instantiate()
	var error := RunProfile.start(title.profile_path)
	title.free()
	if error != "" or SaveGame.active_path == SaveGame.PATH or Night.count() != 1:
		_fail("profile or save isolation: " + error)
		return
	# 不讀寫玩家自己的試玩存檔。
	SaveGame.active_path = "user://test_lantern_%d.json" % OS.get_process_id()
	MenuFlow.start_new()
	change_scene_to_file("res://main.tscn")
	physics_frame.connect(_play)


func _campaign() -> PackedByteArray:
	return FileAccess.get_file_as_bytes(SaveGame.PATH) if FileAccess.file_exists(SaveGame.PATH) else PackedByteArray()


func _fail(reason: String) -> void:
	push_error("LANTERN_FAIL " + reason)
	quit(1)


func _capture(key: String) -> void:
	if shots == "" or taken.has(key):
		return
	taken[key] = true
	var image := root.get_texture().get_image()
	if image != null:
		image.save_png(shots.path_join(key + ".png"))


func _input_for_frame(want: Array) -> void:
	for action in held:
		if not want.has(action):
			Input.action_release(action)
	for action in want:
		if not Input.is_action_pressed(action):
			Input.action_press(action)
	held = want


func _play() -> void:
	frame += 1
	var game = current_scene
	if frame > 6500:
		_fail("timeout")
		return
	if game == null:
		return
	if game is TitleScreen:
		if not done or SaveGame.exists() or _campaign() != campaign_before:
			_fail("return to title / save isolation")
			return
		print("LANTERN_OK heal, seek, rest, shell, victory, title, saves (frame %d)" % frame)
		quit()
		return
	if not game.is_node_ready():
		return
	if paused:
		_input_for_frame([])
		game.pause_menu.instant = true
		game.pause_menu.handle("pause")
		return
	var p: Player = game.player
	var x := p.position.x
	var kit: SpiritKit = game.spirits.kit
	if frame % 300 == 0:
		print("ROUTE ", frame, " ", p.position, " hp ", p.health, " boss ", game.boss.brain.health, " ", game.boss.brain.mode)
	if game.dialogue_box.is_open():
		_input_for_frame([])
		if frame % 15 == 0:
			game.dialogue_box.press_confirm()
		return
	if game.finished:
		_capture("ending")
		if not (healed and hit and rested and saw_shell and game.boss.brain.health == 0):
			_fail("missing milestones %s" % str([healed, hit, rested, saw_shell]))
			return
		done = true
		_input_for_frame(["interact"] if frame % 15 == 0 else [])
		return
	if p.dying:
		_fail("died at %s" % p.position)
		return
	if reload_pending:
		reload_pending = false
		var lamp: Dictionary = Night.LAMP_STANDS.back()
		if not game.resumed or not is_equal_approx(x, lamp.x) or not game.level.lit_lamps.has(lamp.id):
			_fail("resume at last lamp")
			return
		print("LANTERN_RESUME ", lamp.id, " ", x)
	var actions := []
	if game.hitstop.is_frozen() and not buffered and p.health < Sins.max_health():
		# 頓幀中只按一格切換，恢復後會在暖燈上。
		buffered = true
		actions.append("spirit_cycle")
	if x < 840.0:
		if x > 300.0:
			_capture("village")
		actions.append("move_right")
	elif x < 1080.0:
		actions.assign(["move_right", "jump"])
	elif x < 1580.0:
		actions.append("move_right")
	elif p.health >= Sins.max_health() and not healing:
		pass # 等荊棘伸出，實際受傷一次。
	elif x < 1800.0:
		actions.append("move_right")
	elif not healed:
		healing = true
		if not buffered or kit.current().effect != "heal":
			_fail("lost spirit switch during hit stop")
			return
		elif p.health == Sins.max_health():
			healed = true
			actions.append("spirit_cycle")
		elif kit.channel_end < 0.0 and frame % 6 == 0:
			actions.append("spirit_cast")
		elif kit.channel_end - game.now < 250.0 and kit.channel_end > game.now:
			_capture("heal")
	elif x < 2120.0:
		actions.append("move_right")
	elif not hit:
		if not launched:
			game.spirits.struck.connect(func(_foe, _power, _at): hit = true, CONNECT_ONE_SHOT)
			launched = true
			actions.append("spirit_cast")
		if not game.spirits.flights.is_empty() and game.now - game.spirits.flights[0].launched_at > 235:
			_capture("spirit")
	elif x < 2540.0:
		actions.append("move_right")
		if game.enemies[0].alive() and frame % 8 == 0:
			actions.append("attack")
	elif x < 3240.0:
		actions.assign(["move_right", "raise_lantern"])
		if not p.is_on_floor() or x < 2620 or (x >= 2790 and x < 2825) or (x >= 2980 and x < 3015) or x >= 3150:
			actions.append("jump")
		if x > 2800.0:
			_capture("bridge")
	elif x < 3495.0:
		actions.append("move_right")
	elif not rested:
		if game.level.lit_lamps.is_empty():
			if frame % 8 == 0:
				actions.append("interact")
		else:
			rested = kit.remaining.wisp == kit.slots[0].charges and kit.remaining.bloom == kit.slots[1].charges
			if not rested or not game.enemies[0].alive() or SaveGame.peek().state != "ok":
				_fail("lamp refill / enemies / checkpoint")
				return
	elif x < 4785.0:
		actions.append("move_right")
		if (x >= 3600 and x < 3840) or x > 4110:
			actions.append("jump")
		if x >= 4250 and frame % 60 == 0:
			actions.append("dash")
	elif not fighting:
		if game.level.lit_lamps.size() < 2:
			if frame % 10 == 0:
				actions.append("interact")
		else:
			fighting = true
			_input_for_frame([])
			if not MenuFlow.start_continue():
				_fail("continue")
				return
			reload_pending = true
			reload_current_scene.call_deferred()
			return
	elif x < game.boss.position.x - 100:
		actions.append("move_right")
	elif game.boss.brain.shell_intact:
		saw_shell = true
		actions.append("raise_lantern")
		if game.boss.brain.shell_exposure_ms >= 300:
			_capture("shell")
	elif game.boss.brain.mode not in ["defeated", "awakening"]:
		_capture("guardian")
		if frame % 8 == 0:
			actions.append("attack")
		if frame % 60 == 0:
			actions.append("spirit_cast")
		if frame % 35 == 0 and p.energy > 60:
			actions.append("starfire")
	_input_for_frame(actions)
