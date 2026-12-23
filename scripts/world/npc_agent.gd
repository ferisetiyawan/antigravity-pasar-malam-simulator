class_name NpcAgent
extends Node3D

## Indonesian Pasar Malam NPC AI + Stylized 3D Character + Slapstick Ragdoll Physics!
## Archetypes: warga, bocil, emak, bucin, preman, copet, lost_kid.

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

signal vomit_spawned(pos: Vector3)
signal trash_spawned(pos: Vector3)
signal removed_from_world(npc: NpcAgent)

var archetype := "warga"
var state: int = State.WANDER
var speed := 3.0
var budget := 45000
var target_pos := Vector3.ZERO
var target_ride: RideEntity = null
var gate_pos := Vector3(0, 0, 22.0)

var _visual_root: Node3D
var _head_mesh: MeshInstance3D
var _head_mat: StandardMaterial3D
var _speech_label: Label3D
var _speech_timer := 0.0
var _state_timer := 0.0
var _walk_bob := 0.0

# Ragdoll physics state
var _ragdoll_vel := Vector3.ZERO
var _ragdoll_ang_vel := Vector3.ZERO
var _ragdoll_timer := 0.0
var _bounced := false
var _stunned_timer := 0.0

func setup(arch: String, spawn_pos: Vector3, exit_gate: Vector3) -> void:
	archetype = arch
	global_position = spawn_pos
	gate_pos = exit_gate
	var cfg: Dictionary = GameData.NPC_ARCHETYPES.get(arch, GameData.NPC_ARCHETYPES["warga"])
	speed = float(cfg.get("speed", 3.0))
	budget = int(cfg.get("budget", 45000))
	if arch == "lost_kid":
		speed = 1.6
	_build_character_mesh(cfg)

	match arch:
		"preman":
			state = State.PREMAN_BLOCK
			target_pos = gate_pos + Vector3(randf_range(-2.8, 2.8), 0, -2.5)
			say("Woy! Uang keamanan mana?!", 4.5, Color(1.0, 0.45, 0.25))
		"copet":
			state = State.COPET_STALK
			_state_timer = randf_range(5.0, 9.0)
			target_pos = Vector3(randf_range(-10.0, 10.0), 0, randf_range(-6.0, 10.0))
		"lost_kid":
			state = State.LOST_KID
			target_pos = gate_pos + Vector3(randf_range(-3.0, 3.0), 0, -4.0)
			say("HUAAA! MAMA DIMANA?!", 99.0, Color(1.0, 0.9, 0.3))
		_:
			state = State.WANDER
			target_pos = Vector3(randf_range(-12.0, 12.0), 0, randf_range(-10.0, 12.0))

func _build_character_mesh(cfg: Dictionary) -> void:
	_visual_root = Node3D.new()
	var sc: float = 0.62 if archetype == "lost_kid" else float(cfg.get("scale", 1.0))
	_visual_root.scale = Vector3.ONE * sc
	add_child(_visual_root)

	var shirt_col: Color = cfg.get("shirt", Color(0.3, 0.6, 0.9))
	if archetype == "warga":
		shirt_col = Color.from_hsv(randf(), 0.7, 0.92)
	elif archetype == "lost_kid":
		shirt_col = Color(1.0, 0.85, 0.2)
	var pants_col: Color = cfg.get("pants", Color(0.18, 0.2, 0.3))

	# Legs
	_add_part(Vector3(0.36, 0.65, 0.28), Vector3(0, 0.33, 0), pants_col)
	# Torso
	_add_part(Vector3(0.52, 0.68, 0.32), Vector3(0, 0.98, 0), shirt_col)
	# Head
	_head_mat = StandardMaterial3D.new()
	_head_mat.albedo_color = Color(0.88, 0.71, 0.56)
	_head_mesh = MeshInstance3D.new()
	var hbox := BoxMesh.new()
	hbox.size = Vector3(0.4, 0.4, 0.4)
	_head_mesh.mesh = hbox
	_head_mesh.position = Vector3(0, 1.54, 0)
	_head_mesh.material_override = _head_mat
	_visual_root.add_child(_head_mesh)

	# Archetype signature headgear / accessory
	match archetype:
		"bocil":
			_add_part(Vector3(0.44, 0.14, 0.52), Vector3(0, 1.78, -0.06), Color(1.0, 0.18, 0.18))
		"emak":
			_add_part(Vector3(0.48, 0.24, 0.48), Vector3(0, 1.72, 0), Color(0.95, 0.25, 0.68))
			_add_part(Vector3(0.32, 0.38, 0.22), Vector3(0.42, 0.72, 0), Color(1.0, 0.82, 0.2))
		"bucin":
			var heart := _add_part(Vector3(0.28, 0.28, 0.14), Vector3(0, 2.15, 0), Color(1.0, 0.22, 0.58), true)
			heart.rotation_degrees.z = 45
		"preman":
			_add_part(Vector3(0.68, 0.22, 0.4), Vector3(0, 1.24, 0), Color(0.12, 0.12, 0.14))
			_add_part(Vector3(0.46, 0.12, 0.46), Vector3(0, 1.76, 0), Color(0.85, 0.18, 0.15))
		"copet":
			_add_part(Vector3(0.48, 0.26, 0.48), Vector3(0, 1.75, 0.04), Color(0.12, 0.12, 0.15))
		"lost_kid":
			_add_part(Vector3(0.34, 0.34, 0.34), Vector3(0, 2.1, 0), Color(0.25, 0.75, 1.0), true)

	# Floating 3D Speech Bubble
	_speech_label = Label3D.new()
	_speech_label.position = Vector3(0, 2.4 * sc + 0.35, 0)
	_speech_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_speech_label.font_size = 34
	_speech_label.outline_size = 7
	_speech_label.pixel_size = 0.0075
	_speech_label.visible = false
	add_child(_speech_label)

func _add_part(sz: Vector3, pos: Vector3, col: Color, emissive: bool = false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.position = pos
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	if emissive:
		m.emission_enabled = true
		m.emission = col
		m.emission_energy_multiplier = 1.6
	mi.material_override = m
	_visual_root.add_child(mi)
	return mi

func say(text: String, duration: float = 2.6, col: Color = Color.WHITE) -> void:
	_speech_label.text = text
	_speech_label.modulate = col
	_speech_label.visible = true
	_speech_timer = duration

func assign_ride(ride: RideEntity) -> void:
	target_ride = ride
	if archetype == "bocil" and bool(ride.info.get("has_throttle", false)) and randf() < 0.48:
		state = State.SABOTAGE
		target_pos = ride.global_position + Vector3(0, 0, 2.6)
		say("Hehehe tarik tuas ah!", 2.4, Color(1.0, 0.35, 0.25))
	else:
		state = State.TO_RIDE
		target_pos = ride.get_queue_position() + Vector3(randf_range(-1.2, 1.2), 0, randf_range(-1.0, 1.0))

func start_dizzy_vomit() -> void:
	state = State.DIZZY_VOMIT
	_state_timer = randf_range(2.0, 3.6)
	_head_mat.albedo_color = Color(0.55, 0.92, 0.42)
	say("Aduh puyeng bgt... uwekk!", 3.2, Color(0.55, 1.0, 0.35))

func launch_ragdoll(impulse: Vector3, shout: String = "AMPUN BANGGG!!") -> void:
	if state == State.RAGDOLL:
		return
	state = State.RAGDOLL
	_ragdoll_vel = impulse
	_ragdoll_ang_vel = Vector3(randf_range(-10.0, 10.0), randf_range(-8.0, 8.0), randf_range(-10.0, 10.0))
	_ragdoll_timer = 2.8
	_bounced = false
	GameManager.daily_stats["ragdolls"] = int(GameManager.daily_stats["ragdolls"]) + 1
	SoundFX.play("scream" if impulse.y > 5.0 else "bonk")
	say(shout, 3.0, Color(1.0, 0.85, 0.2))

func stun_by_flashlight() -> void:
	if archetype == "copet" and state != State.RAGDOLL:
		_stunned_timer = 2.2
		say("AAH SILAUU!!", 2.0, Color(1.0, 0.95, 0.4))

func get_interaction_prompt() -> String:
	match archetype:
		"copet":
			return "Tangkap & Banting Copet!"
		"bocil":
			return "Usir Bocil Kematian!"
		"preman":
			return "Bayar Keamanan / Usir Preman"
		"lost_kid":
			return "Umumkan Anak Hilang di TOA!"
		_:
			return ""

func can_player_interact() -> bool:
	if state == State.RAGDOLL or state == State.EXITING:
		return false
	return archetype in ["copet", "bocil", "preman", "lost_kid"]

func player_interact() -> void:
	match archetype:
		"copet":
			launch_ragdoll(Vector3(randf_range(-5, 5), 6.8, randf_range(-5, 5)), "AMPUN PAK! DOMPET BALIK!")
			GameManager.add_income(50000, "tip_income")
			GameManager.daily_stats["copet_caught"] = int(GameManager.daily_stats["copet_caught"]) + 1
			GameManager.adjust_reputation(0.18)
			GameManager.add_viral_clout(30, {"reason": "COPET DIBANTING JURAGAN PASAR MALAM!"})
			GameManager.show_toast("COPET TERTANGKAP! Bonus Pahlawan +Rp 50.000!", Color(0.35, 1.0, 0.6))
		"bocil":
			launch_ragdoll(Vector3(0, 5.5, 7.5), "AMPUN BANG GAK LAGI!")
			GameManager.show_toast("Bocil Kematian berhasil diamankan!", Color(0.45, 0.95, 0.6))
		"preman":
			if GameManager.has_staff("bouncer"):
				launch_ragdoll(Vector3(0, 6.2, 8.5), "ADUH AMPUN BANG JAGO!")
				GameManager.show_toast("Pawang Keamanan menghajar Preman!", Color(0.4, 1.0, 0.6))
			elif GameManager.pay_preman_security():
				state = State.EXITING
				target_pos = gate_pos
				say("Oke aman Bos!", 2.5, Color(0.6, 1.0, 0.6))
		"lost_kid":
			SoundFX.play("jingle")
			GameManager.adjust_reputation(0.22)
			GameManager.add_income(35000, "tip_income")
			GameManager.show_toast("Anak hilang bertemu ibunya! +Rp 35.000 & Reputasi naik!", Color(0.35, 1.0, 0.65))
			say("MAKASIH OM JURAGAN!", 2.5, Color(0.4, 1.0, 0.65))
			state = State.EXITING
			target_pos = gate_pos

func _process(delta: float) -> void:
	if GameManager.is_paused:
		return

	if _speech_timer > 0.0:
		_speech_timer -= delta
		if _speech_timer <= 0.0:
			_speech_label.visible = false

	if _stunned_timer > 0.0:
		_stunned_timer -= delta
		return

	if state == State.RAGDOLL:
		_process_ragdoll(delta)
		return

	# Reset upright orientation when not ragdolling
	_visual_root.rotation = _visual_root.rotation.lerp(Vector3.ZERO, delta * 8.0)

	# Blackout panic bark
	if GameManager.is_blackout and randf() < delta * 0.14:
		var lines := ["WOY GELAP WOY!", "SANDAL GUE ILANG!", "NYALAIN GENSET!", "AWAS COPET!"]
		say(lines[randi() % lines.size()], 2.2, Color(1.0, 0.85, 0.45))

	match state:
		State.WANDER:
			if _move_toward_target(delta, speed):
				target_pos = Vector3(randf_range(-13.0, 13.0), 0, randf_range(-11.0, 13.0))
				if randf() < 0.16:
					trash_spawned.emit(global_position)

		State.TO_RIDE:
			if not is_instance_valid(target_ride) or not target_ride.can_board():
				state = State.WANDER
				return
			if _move_toward_target(delta, speed):
				# Emak-emak haggle check!
				if archetype == "emak" and target_ride.ticket_price > int(target_ride.info["base_price"]) and randf() < 0.45:
					say("MAHAL AMAT BANG! NAWAR!", 2.8, Color(1.0, 0.4, 0.6))
					GameManager.haggle_requested.emit(self, target_ride.ticket_price)
					state = State.WANDER
					return
				if budget >= target_ride.ticket_price:
					budget -= target_ride.ticket_price
					target_ride.board_rider(archetype)
					removed_from_world.emit(self)
					queue_free()
				else:
					say("Dompet tipis, pulang ah...", 2.2, Color(0.85, 0.85, 0.9))
					state = State.EXITING
					target_pos = gate_pos

		State.SABOTAGE:
			if not is_instance_valid(target_ride):
				state = State.WANDER
				return
			if _move_toward_target(delta, speed * 1.15):
				if GameManager.has_staff("bouncer"):
					launch_ragdoll(Vector3(0, 6.0, 7.0), "KEPERGOK PAWANG!!")
				else:
					target_ride.sabotage_overclock()
					state = State.EXITING
					target_pos = gate_pos

		State.DIZZY_VOMIT:
			_state_timer -= delta
			global_position.x += sin(_state_timer * 9.0) * delta * 1.8
			_visual_root.rotation.z = sin(_state_timer * 10.0) * 0.25
			if _state_timer <= 0.0:
				SoundFX.play("vomit")
				vomit_spawned.emit(global_position)
				say("UWEKKKK!! MAAF BANG!", 2.5, Color(0.55, 1.0, 0.3))
				state = State.EXITING
				target_pos = gate_pos

		State.COPET_STALK:
			_state_timer -= delta
			_move_toward_target(delta, speed * 0.65)
			if _state_timer <= 0.0:
				if GameManager.has_staff("bouncer"):
					launch_ragdoll(Vector3(randf_range(-4, 4), 7.0, 6.0), "DIHAJAR PAWANG!!")
					GameManager.daily_stats["copet_caught"] = int(GameManager.daily_stats["copet_caught"]) + 1
					GameManager.show_toast("Pawang Keamanan meringkus Copet!", Color(0.4, 1.0, 0.6))
				else:
					state = State.COPET_FLEE
					target_pos = gate_pos
					SoundFX.play("alert")
					say("HEHE DAPET DOMPET!", 3.5, Color(1.0, 0.25, 0.25))
					GameManager.show_toast("WOY COPET! Kejar & tangkap sebelum keluar gerbang!", Color(1.0, 0.25, 0.25))

		State.COPET_FLEE:
			if _move_toward_target(delta, speed * 1.05):
				GameManager.adjust_reputation(-0.18)
				GameManager.show_toast("Copet kabur! Reputasi turun!", Color(1.0, 0.35, 0.3))
				removed_from_world.emit(self)
				queue_free()

		State.PREMAN_BLOCK:
			_move_toward_target(delta, speed * 0.8)
			if GameManager.preman_paid_today:
				state = State.EXITING
				target_pos = gate_pos

		State.LOST_KID:
			_move_toward_target(delta, speed)
			_visual_root.position.y = absf(sin(Time.get_ticks_msec() * 0.012)) * 0.18

		State.EXITING:
			if _move_toward_target(delta, speed * 1.1):
				removed_from_world.emit(self)
				queue_free()

func _move_toward_target(delta: float, move_spd: float) -> bool:
	var flat_target := Vector3(target_pos.x, 0.0, target_pos.z)
	var flat_pos := Vector3(global_position.x, 0.0, global_position.z)
	var diff := flat_target - flat_pos
	var dist := diff.length()
	if dist < 0.65:
		return true
	var rain_mult := 0.78 if GameManager.is_raining else 1.0
	var dir := diff / dist
	global_position += dir * move_spd * rain_mult * delta
	global_position.y = 0.0
	rotation.y = atan2(dir.x, dir.z)
	_walk_bob += delta * move_spd * 3.8
	_visual_root.position.y = absf(sin(_walk_bob)) * 0.11
	return false

func _process_ragdoll(delta: float) -> void:
	_ragdoll_timer -= delta
	_ragdoll_vel.y -= 24.0 * delta
	global_position += _ragdoll_vel * delta
	_visual_root.rotation += _ragdoll_ang_vel * delta

	if global_position.y <= 0.25:
		global_position.y = 0.25
		if absf(_ragdoll_vel.y) > 2.2:
			_ragdoll_vel.y = -_ragdoll_vel.y * (0.58 if archetype == "bocil" else 0.38)
			_ragdoll_vel.x *= 0.72
			_ragdoll_vel.z *= 0.72
			if not _bounced:
				_bounced = true
				SoundFX.play("bonk", 0.12, -5.0)
		else:
			_ragdoll_vel.y = 0.0
			_ragdoll_vel.x = lerpf(_ragdoll_vel.x, 0.0, delta * 5.0)
			_ragdoll_vel.z = lerpf(_ragdoll_vel.z, 0.0, delta * 5.0)
			_ragdoll_ang_vel = _ragdoll_ang_vel.lerp(Vector3.ZERO, delta * 6.0)

	# Keep inside world bounds
	global_position.x = clampf(global_position.x, -21.0, 21.0)
	global_position.z = clampf(global_position.z, -21.0, 23.0)

	if _ragdoll_timer <= 0.0:
		global_position.y = 0.0
		state = State.EXITING
		target_pos = gate_pos
		say("Aduh encok... pulang ah!", 2.2, Color(0.95, 0.85, 0.6))
