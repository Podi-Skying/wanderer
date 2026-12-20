class_name SpiritController
extends Node2D
## 把燈靈效果接到遊戲時鐘與場景；傷害仍走夜晚的破殼、掉落、頭目流程。
signal struck(target: Node2D, power: int, at: Vector2)
signal hint(text: String)
signal cue(sound: String)

var kit: SpiritKit
var hero: Player
var flights: Array[LanternSpirit] = []
var _channel_progress := 0.0
var _heal_at := -INF
var _now := 0.0


func _init(player: Player, profile: Dictionary) -> void:
	hero = player
	kit = SpiritKit.new(profile.spirits, profile.get("combo_echo", {}))
	material = FxArt.additive_material()
	z_index = 4


func clear_casts() -> void:
	for flight in flights:
		flight.queue_free()
	flights.clear()
	kit.channel_end = -1.0
	hero.channeling = false
	kit.pending_cast = false
	kit.pending_cycle = false
	_heal_at = -INF
	_channel_progress = 0.0
	queue_redraw()


func refill() -> void:
	clear_casts()
	kit.refill()


func buffer_input() -> void:
	kit.pending_cycle = kit.pending_cycle or Input.is_action_just_pressed("spirit_cycle")
	kit.pending_cast = kit.pending_cast or Input.is_action_just_pressed("spirit_cast")


func finisher(now: float) -> void:
	_apply(kit.finisher(), now)


func tick(now: float, delta_ms: float, locked: bool, enemies: Array, moths: Array, boss: StoneGate) -> void:
	_now = now
	var still := not locked and hero.is_on_floor() and hero.velocity.is_zero_approx() and not hero.raised \
		and not hero.is_dashing(now) and now >= hero.hurt_until and hero.combo.phase == "idle" \
		and not Input.is_action_just_pressed("starfire") and not Input.is_action_just_pressed("interact")
	if locked:
		kit.pending_cycle = false
		kit.pending_cast = false
	else:
		buffer_input()
		if kit.pending_cycle:
			kit.pending_cycle = false
			kit.cycle()
			cue.emit("shard")
			hint.emit(kit.current().hint)
		if kit.pending_cast:
			kit.pending_cast = false
			_apply(kit.press(now, still, hero.health >= Sins.max_health()), now)
	_apply(kit.advance(now, still and hero.health < Sins.max_health()), now)
	hero.channeling = kit.channel_end >= 0.0
	_channel_progress = 1.0 - (kit.channel_end - now) / kit.current().channel_ms if kit.channel_end >= 0.0 else 0.0
	queue_redraw()
	for i in range(flights.size() - 1, -1, -1):
		var flight := flights[i]
		if not flight.expired(now):
			var targets := []
			for actor in enemies + moths:
				if actor.alive():
					targets.append(actor)
			if boss.active() and boss.brain.mode != "awakening":
				targets.append(boss)
			var hit := flight.step(now, delta_ms, targets)
			if hit == null:
				continue
			struck.emit(hit, int(flight.spec.power), flight.position)
		flight.queue_free()
		flights.remove_at(i)


func _apply(effect: Dictionary, now: float) -> void:
	match effect.get("effect", ""):
		"heal":
			hero.health = mini(Sins.max_health(), hero.health + int(effect.power))
			_heal_at = now
			cue.emit("recover")
		"seek":
			var flight := LanternSpirit.new()
			flight.setup(effect, hero.lantern_point(), hero.facing, now)
			add_child(flight)
			flights.append(flight)
			cue.emit("shard")
		_:
			if effect.has("hint"):
				hint.emit(effect.hint)


func _draw() -> void:
	var fade := maxf(0.0, 1.0 - (_now - _heal_at) / 450.0)
	if _channel_progress <= 0.0 and fade <= 0.0:
		return
	var at := hero.position + Vector2.UP * 38.0
	var intensity := maxf(_channel_progress, fade)
	for i in 5:
		var a := _now * 0.005 + TAU * i / 5.0
		var p := at + Vector2(cos(a), sin(a)) * (54.0 - 29.0 * intensity)
		FxArt.draw_at(self, "star_spark", "hot_spot", p, 0.08, Color(0.8, 1.0, 0.72, intensity), false, a)
