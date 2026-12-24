class_name Npc2D
extends RefCounted

## Expressive 2D Indonesian Pasar Malam NPC with AI States, Comic Speech Bubbles,
## Dizzy Vomit Hazards, and Slapstick 2D Physics Ragdoll Launches!

enum State {
	WANDER,
	TO_RIDE,
	DIZZY_VOMIT,
	SABOTAGE,
	COPET_STALK,
	COPET_FLEE,
	PREMAN_BLOCK,
	LOST_KID,
	RAGDOLL,
	EXITING,
}

var archetype := "warga"
var state: int = State.WANDER
var x := 200.0
var y_off := 0.0 # Height above ground during ragdoll launch / bounce!
var speed := 110.0
var budget := 45000
var target_x := 800.0
var target_ride: Ride2D = null
var gate_x := 190.0

var shirt_col := Color(0.3, 0.62, 0.92)
var pants_col := Color(0.18, 0.22, 0.34)
var scale_f := 1.0
var facing := 1.0
var walk_phase := 0.0

var speech := ""
var speech_timer := 0.0
var speech_col := Color.WHITE
var state_timer := 0.0
var stunned_timer := 0.0
var alive := true

# 2D Ragdoll Physics
var vx := 0.0
var vy := 0.0
var ragdoll_angle := 0.0
var ragdoll_spin := 0.0
var ragdoll_timer := 0.0
var bounced := false

func setup(arch: String, spawn_x: float, exit_x: float) -> void:
	archetype = arch
	x = spawn_x
	gate_x = exit_x
	var cfg: Dictionary = GameData.NPC_ARCHETYPES.get(arch, GameData.NPC_ARCHETYPES["warga"])
	shirt_col = cfg.get("shirt", Color(0.3, 0.62, 0.92))
	if arch == "warga":
		shirt_col = Color.from_hsv(randf(), 0.72, 0.92)
	elif arch == "lost_kid":
		shirt_col = Color(1.0, 0.85, 0.22)
	pants_col = cfg.get("pants", Color(0.18, 0.22, 0.34))
	scale_f = 0.66 if arch == "lost_kid" else float(cfg.get("scale", 1.0))
	speed = float(cfg.get("speed", 3.0)) * 38.0
	budget = int(cfg.get("budget", 45000))

	match arch:
		"preman":
			state = State.PREMAN_BLOCK
			target_x = gate_x + randf_range(90.0, 220.0)
			say("Woy! Uang keamanan mana?!", 4.5, Color(1.0, 0.45, 0.25))
		"copet":
			state = State.COPET_STALK
			state_timer = randf_range(5.0, 8.5)
			target_x = randf_range(500.0, 2400.0)
		"lost_kid":
			state = State.LOST_KID
			target_x = gate_x + randf_range(120.0, 240.0)
			say("HUAAA! MAMA DIMANA?!", 99.0, Color(1.0, 0.9, 0.3))
		_:
			state = State.WANDER
			target_x = randf_range(450.0, 2600.0)

func say(txt: String, dur: float = 2.6, col: Color = Color.WHITE) -> void:
	speech = txt
	speech_timer = dur
	speech_col = col

func assign_ride(ride: Ride2D) -> void:
	target_ride = ride
	if archetype == "bocil" and bool(ride.info.get("has_throttle", false)) and randf() < 0.5:
		state = State.SABOTAGE
		target_x = ride.world_x
		say("Hehehe tarik tuas 150% ah!", 2.5, Color(1.0, 0.38, 0.28))
	else:
		state = State.TO_RIDE
		target_x = ride.world_x + randf_range(-42.0, 42.0)

func start_dizzy_vomit() -> void:
	state = State.DIZZY_VOMIT
	state_timer = randf_range(1.8, 3.2)
	say("Aduh puyeng... uwekk!", 3.0, Color(0.55, 1.0, 0.35))

func launch_ragdoll(vel_x: float, vel_y: float, shout: String = "AMPUN BANGGG!!") -> void:
	if state == State.RAGDOLL:
		return
	state = State.RAGDOLL
	vx = vel_x
	vy = vel_y
	ragdoll_spin = randf_range(-13.0, 13.0)
	if absf(ragdoll_spin) < 5.0:
		ragdoll_spin = 8.0
	ragdoll_timer = 2.7
	bounced = false
	GameManager.daily_stats["ragdolls"] = int(GameManager.daily_stats["ragdolls"]) + 1
	SoundFX.play("scream" if vel_y > 300.0 else "bonk")
	say(shout, 3.0, Color(1.0, 0.9, 0.25))

func stun_by_flashlight() -> void:
	if archetype == "copet" and state != State.RAGDOLL:
		stunned_timer = 2.2
		say("AAH SILAUU!!", 2.0, Color(1.0, 0.95, 0.4))

func can_player_interact() -> bool:
	if not alive or state == State.RAGDOLL or state == State.EXITING:
		return false
	return archetype in ["copet", "bocil", "preman", "lost_kid"]

func get_interaction_prompt() -> String:
	match archetype:
		"copet": return "Tangkap & Banting Copet!"
		"bocil": return "Usir Bocil Kematian!"
		"preman": return "Bayar Keamanan / Usir Preman"
		"lost_kid": return "Umumkan Anak Hilang di TOA!"
		_: return ""

func player_interact() -> void:
	match archetype:
		"copet":
			launch_ragdoll(randf_range(-240, 240), 420.0, "AMPUN PAK! DOMPET BALIK!")
			GameManager.add_income(50000, "tip_income")
			GameManager.daily_stats["copet_caught"] = int(GameManager.daily_stats["copet_caught"]) + 1
			GameManager.adjust_reputation(0.18)
			GameManager.add_viral_clout(35, {"reason": "COPET DIBANTING JURAGAN PASAR MALAM!"})
			GameManager.show_toast("COPET TERTANGKAP! Bonus +Rp 50.000!", Color(0.35, 1.0, 0.6))
		"bocil":
			launch_ragdoll(-220.0, 380.0, "AMPUN BANG GAK LAGI!")
			GameManager.show_toast("Bocil Kematian berhasil diamankan!", Color(0.45, 0.95, 0.6))
		"preman":
			if GameManager.has_staff("bouncer"):
				launch_ragdoll(-280.0, 440.0, "ADUH AMPUN BANG JAGO!")
				GameManager.show_toast("Pawang Keamanan menghajar Preman!", Color(0.4, 1.0, 0.6))
			elif GameManager.pay_preman_security():
				state = State.EXITING
				target_x = gate_x
				say("Oke aman Bos!", 2.5, Color(0.6, 1.0, 0.6))
		"lost_kid":
			SoundFX.play("jingle")
			GameManager.adjust_reputation(0.22)
			GameManager.add_income(35000, "tip_income")
			GameManager.show_toast("Anak hilang bertemu ibunya! +Rp 35.000 & Reputasi naik!", Color(0.35, 1.0, 0.65))
			say("MAKASIH OM JURAGAN!", 2.5, Color(0.4, 1.0, 0.65))
			state = State.EXITING
			target_x = gate_x

## Returns spawned hazard kind: "" | "vomit" | "trash"
func step(delta: float, max_world_x: float) -> String:
	var spawned_hazard := ""
	if speech_timer > 0.0:
		speech_timer -= delta
		if speech_timer <= 0.0:
			speech = ""

	if stunned_timer > 0.0:
		stunned_timer -= delta
		return ""

	if state == State.RAGDOLL:
		_step_ragdoll(delta, max_world_x)
		return ""

	ragdoll_angle = lerpf(ragdoll_angle, 0.0, delta * 9.0)

	if GameManager.is_blackout and randf() < delta * 0.14:
		var lines := ["WOY GELAP WOY!", "SANDAL GUE ILANG!", "NYALAIN GENSET!", "AWAS COPET!"]
		say(lines[randi() % lines.size()], 2.2, Color(1.0, 0.88, 0.42))

	match state:
		State.WANDER:
			if _walk_to(delta, speed):
				target_x = randf_range(380.0, max_world_x - 160.0)
				if randf() < 0.15:
					spawned_hazard = "trash"

		State.TO_RIDE:
			if target_ride == null or not target_ride.can_board():
				state = State.WANDER
				return ""
			if _walk_to(delta, speed):
				if archetype == "emak" and target_ride.ticket_price > int(target_ride.info["base_price"]) and randf() < 0.45:
					say("MAHAL AMAT BANG! NAWAR!", 2.8, Color(1.0, 0.45, 0.68))
					GameManager.haggle_requested.emit(null, target_ride.ticket_price)
					state = State.WANDER
					return ""
				if budget >= target_ride.ticket_price:
					budget -= target_ride.ticket_price
					target_ride.board_rider(archetype)
					alive = false
				else:
					say("Dompet tipis, pulang ah...", 2.2, Color(0.88, 0.88, 0.92))
					state = State.EXITING
					target_x = gate_x

		State.SABOTAGE:
			if target_ride == null:
				state = State.WANDER
				return ""
			if _walk_to(delta, speed * 1.18):
				if GameManager.has_staff("bouncer"):
					launch_ragdoll(-240.0, 420.0, "KEPERGOK PAWANG!!")
				else:
					target_ride.sabotage_overclock()
					state = State.EXITING
					target_x = gate_x

		State.DIZZY_VOMIT:
			state_timer -= delta
			x += sin(state_timer * 10.0) * delta * 65.0
			ragdoll_angle = sin(state_timer * 12.0) * 0.22
			if state_timer <= 0.0:
				SoundFX.play("vomit")
				spawned_hazard = "vomit"
				say("UWEKKKK!! MAAF BANG!", 2.5, Color(0.55, 1.0, 0.3))
				state = State.EXITING
				target_x = gate_x

		State.COPET_STALK:
			state_timer -= delta
			_walk_to(delta, speed * 0.72)
			if state_timer <= 0.0:
				if GameManager.has_staff("bouncer"):
					launch_ragdoll(-260.0, 450.0, "DIHAJAR PAWANG!!")
					GameManager.daily_stats["copet_caught"] = int(GameManager.daily_stats["copet_caught"]) + 1
					GameManager.show_toast("Pawang Keamanan meringkus Copet!", Color(0.4, 1.0, 0.6))
				else:
					state = State.COPET_FLEE
					target_x = gate_x
					SoundFX.play("alert")
					say("HEHE DAPET DOMPET!", 3.5, Color(1.0, 0.25, 0.25))
					GameManager.show_toast("WOY COPET! Kejar & tangkap sebelum keluar gerbang!", Color(1.0, 0.28, 0.25))

		State.COPET_FLEE:
			if _walk_to(delta, speed * 1.05):
				GameManager.adjust_reputation(-0.18)
				GameManager.show_toast("Copet kabur! Reputasi turun!", Color(1.0, 0.35, 0.3))
				alive = false

		State.PREMAN_BLOCK:
			_walk_to(delta, speed * 0.8)
			if GameManager.preman_paid_today:
				state = State.EXITING
				target_x = gate_x

		State.LOST_KID:
			_walk_to(delta, speed * 0.5)
			y_off = absf(sin(Time.get_ticks_msec() * 0.012)) * 10.0

		State.EXITING:
			if _walk_to(delta, speed * 1.15):
				alive = false

	return spawned_hazard

func _walk_to(delta: float, spd: float) -> bool:
	var diff := target_x - x
	if absf(diff) < 16.0:
		return true
	var rain_m := 0.8 if GameManager.is_raining else 1.0
	facing = signf(diff)
	x += facing * spd * rain_m * delta
	walk_phase += delta * (spd * 0.085)
	return false

func _step_ragdoll(delta: float, max_world_x: float) -> void:
	ragdoll_timer -= delta
	vy -= 1180.0 * delta
	x = clampf(x + vx * delta, 80.0, max_world_x - 80.0)
	y_off += vy * delta
	ragdoll_angle += ragdoll_spin * delta
	if y_off <= 0.0:
		y_off = 0.0
		if absf(vy) > 130.0:
			vy = -vy * (0.58 if archetype == "bocil" else 0.38)
			vx *= 0.72
			if not bounced:
				bounced = true
				SoundFX.play("bonk", 0.12, -5.0)
		else:
			vy = 0.0
			vx = lerpf(vx, 0.0, delta * 5.0)
			ragdoll_spin = lerpf(ragdoll_spin, 0.0, delta * 6.0)
	if ragdoll_timer <= 0.0:
		y_off = 0.0
		ragdoll_angle = 0.0
		state = State.EXITING
		target_x = gate_x
		say("Aduh encok... pulang ah!", 2.2, Color(0.95, 0.85, 0.6))

func draw_2d(ci: CanvasItem, screen_x: float, ground_y: float, font: Font) -> void:
	var foot := Vector2(screen_x, ground_y - y_off)
	ArtHelpers.draw_character(
		ci,
		foot,
		archetype,
		shirt_col,
		pants_col,
		facing,
		walk_phase,
		scale_f,
		state == State.DIZZY_VOMIT,
		ragdoll_angle
	)
	if not speech.is_empty():
		var bw := clampf(float(speech.length()) * 7.8 + 20.0, 96.0, 230.0)
		var bpos := foot + Vector2(-bw * 0.5, -96.0 * scale_f - 28.0)
		ArtHelpers.draw_outlined_rect(ci, Rect2(bpos, Vector2(bw, 26.0)), Color(1.0, 0.98, 0.92, 0.95), 2.0)
		ci.draw_string(font, bpos + Vector2(6, 18), speech, HORIZONTAL_ALIGNMENT_CENTER, bw - 12.0, 12, Color(0.16, 0.1, 0.08))
