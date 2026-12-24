class_name Ride2D
extends RefCounted

## Richly illustrated 2D side-view Indonesian Pasar Malam Ride / Stall
## Supports all 12 Tier 1-3 attractions, live 0-150% Overclock Throttle, Watt draw,
## glowing fairy lights, blackout deflation, Saweran cash, and 2D Ragdoll Ejections!

var ride_id := "odong_odong"
var plot_index := 0
var world_x := 600.0
var record_ref: Dictionary = {}
var info: Dictionary = {}

var durability := 100.0
var throttle := 0.70
var ticket_price := 5000

var riders_onboard: Array[String] = []
var cycle_progress := 0.0
var anim_phase := 0.0
var balloon_scale := 1.0
var _eject_timer := 0.0
var _saweran_timer := 0.0
var _spark_t := 0.0

func setup(rec: Dictionary, x_pos: float) -> void:
	record_ref = rec
	ride_id = String(rec.get("id", "odong_odong"))
	plot_index = int(rec.get("plot_index", 0))
	world_x = x_pos
	info = GameData.RIDES_CATALOG.get(ride_id, GameData.RIDES_CATALOG["odong_odong"])
	durability = float(rec.get("durability", 100.0))
	throttle = float(rec.get("throttle", 0.72))
	ticket_price = int(rec.get("ticket_price", int(info["base_price"])))

func _sync_record() -> void:
	record_ref["durability"] = durability
	record_ref["throttle"] = throttle
	record_ref["ticket_price"] = ticket_price

func is_operational() -> bool:
	if durability <= 2.0:
		return false
	if GameManager.is_blackout or not GameManager.genset_on:
		return false
	if ride_id == "tong_setan" and not GameManager.has_staff("joki"):
		return false
	return throttle > 0.05

func get_current_watt_draw() -> int:
	if durability <= 2.0 or throttle <= 0.05:
		return 0
	if GameManager.current_phase == GameManager.Phase.DAYTIME and not GameManager.genset_on:
		return 0
	var base_w: float = float(info["watt"])
	var mult := 1.0 + maxf(0.0, throttle - 1.0) * 0.85
	return int(base_w * mult)

func can_board() -> bool:
	return is_operational() and riders_onboard.size() < int(info["capacity"])

func board_rider(archetype: String, custom_price: int = -1) -> int:
	var paid := custom_price if custom_price >= 0 else ticket_price
	if GameManager.ticket_rolls > 0:
		GameManager.ticket_rolls -= 1
	riders_onboard.append(archetype)
	var cat := "food_income" if String(info["category"]) == "food" else "ticket_income"
	GameManager.add_income(paid, cat)
	GameManager.daily_stats["visitors_served"] = int(GameManager.daily_stats["visitors_served"]) + 1
	if archetype == "bucin" and ride_id in ["bianglala", "arumanis", "rumah_hantu"]:
		GameManager.add_income(15000, "tip_income")
	SoundFX.play("coin", 0.08, -9.0)
	return paid

func set_throttle(val: float) -> void:
	throttle = clampf(val, 0.0, 1.5)
	_sync_record()

func set_ticket_price(p: int) -> void:
	ticket_price = clampi(p, 2000, 100000)
	_sync_record()

func repair_ride() -> void:
	var gain := 55.0 if GameManager.has_upgrade("impact_wrench") else 28.0
	durability = minf(100.0, durability + gain)
	_sync_record()
	SoundFX.play("wrench")
	GameManager.active_tool = GameData.ToolType.WRENCH
	GameManager.show_toast("%s diservis! Kondisi: %d%%" % [String(info["name"]), int(durability)], Color(0.4, 1.0, 0.6))

func sabotage_overclock() -> void:
	if not bool(info.get("has_throttle", false)):
		return
	throttle = 1.5
	_sync_record()
	SoundFX.play("alert")
	GameManager.show_toast("BOCIL SABOTASE! %s di-OVERCLOCK 150%%!" % String(info["name"]), Color(1.0, 0.28, 0.25))

## Returns dictionary of events spawned this frame: {"ejects": [...], "unloads": [...]}
func step(delta: float) -> Dictionary:
	var out := {"ejects": [], "unloads": []}

	# Passive Technician auto-repair
	if GameManager.has_staff("technician") and durability < 95.0:
		durability = minf(100.0, durability + delta * 1.4)

	# Istana Balon deflates on Blackout!
	var target_b := 1.0 if is_operational() else 0.18
	balloon_scale = lerpf(balloon_scale, target_b, delta * 2.5)

	if is_operational():
		var spd := throttle * (1.85 if throttle > 1.0 else 1.0)
		anim_phase += delta * 2.2 * spd
		_spark_t += delta

		if GameManager.current_phase == GameManager.Phase.NIGHTTIME:
			var base_wear := float(info["wear_rate"])
			var oc_mult := 1.0 + 4.5 * pow(maxf(0.0, throttle - 1.0), 2.0)
			durability = maxf(0.0, durability - base_wear * oc_mult * delta * 0.65)
			if durability <= 1.0:
				SoundFX.play("blackout", 0.1, -6.0)
				GameManager.show_toast("%s MOGOK! Servis pakai Kunci Inggris!" % String(info["name"]), Color(1.0, 0.35, 0.25))

		# Tong Setan Saweran cash shower
		if ride_id == "tong_setan" and riders_onboard.size() > 0:
			_saweran_timer += delta
			if _saweran_timer >= 4.2:
				_saweran_timer = 0.0
				var sawer := int(randi_range(15000, 45000) * throttle)
				GameManager.add_income(sawer, "tip_income")
				SoundFX.play("coin", 0.12, -8.0)

		if riders_onboard.size() > 0:
			var cycle_t := float(info["cycle_time"]) / maxf(0.45, throttle)
			cycle_progress += delta

			if bool(info.get("has_throttle", false)) and (throttle > 1.15 or durability < 22.0):
				_eject_timer += delta
				if _eject_timer >= 2.0:
					_eject_timer = 0.0
					var chance := 0.35 + maxf(0.0, throttle - 1.15) * 1.2
					if randf() < chance and riders_onboard.size() > 0:
						var victim: String = str(riders_onboard.pop_back())
						out["ejects"].append({
							"x": world_x,
							"y_off": 150.0,
							"vx": randf_range(-340.0, 340.0),
							"vy": randf_range(440.0, 620.0),
							"arch": victim,
						})
						GameManager.adjust_reputation(-0.07)
						GameManager.add_viral_clout(45, {
							"reason": "TERLEMPAR DARI %s (TUAS %d%%)!" % [String(info["name"]).to_upper(), int(throttle * 100)]
						})

			if cycle_progress >= cycle_t:
				cycle_progress = 0.0
				var nausea := clampf(float(info["nausea"]) * pow(maxf(0.4, throttle), 1.8), 0.0, 1.5)
				for arch in riders_onboard:
					out["unloads"].append({"x": world_x + randf_range(-55, 55), "nausea": nausea, "arch": arch})
				riders_onboard.clear()

	_sync_record()
	return out

func get_interaction_prompt() -> String:
	if GameManager.active_tool == GameData.ToolType.WRENCH and durability < 98.0:
		return "Servis %s (%d%%)" % [String(info["name"]), int(durability)]
	return "Atur %s (Tuas %d%%)" % [String(info["name"]), int(throttle * 100)]

func draw_2d(ci: CanvasItem, screen_x: float, ground_y: float, lit: bool, night_tint: float, font: Font) -> void:
	var accent: Color = info["color"]
	var dark_accent := accent.darkened(night_tint * 0.35 if not lit else 0.0)
	var base := Vector2(screen_x, ground_y)

	# Ground wooden/stone platform
	ArtHelpers.draw_outlined_rect(ci, Rect2(base.x - 105, base.y - 10, 210, 14), Color(0.36, 0.26, 0.18).darkened(night_tint * 0.4), 2.0)

	match ride_id:
		"bianglala":
			var hub := base + Vector2(0, -172)
			# Twin A-frame legs
			ci.draw_line(base + Vector2(-70, -6), hub, Color(0.95, 0.78, 0.25), 11.0)
			ci.draw_line(base + Vector2(70, -6), hub, Color(0.95, 0.78, 0.25), 11.0)
			ci.draw_line(base + Vector2(-70, -6), hub, ArtHelpers.INK, 2.2)
			ci.draw_line(base + Vector2(70, -6), hub, ArtHelpers.INK, 2.2)
			# Double glowing Ferris wheel rim
			var rad := 112.0
			ci.draw_arc(hub, rad, 0, TAU, 36, Color(1.0, 0.85, 0.3), 6.0)
			ci.draw_arc(hub, rad * 0.62, 0, TAU, 28, dark_accent, 4.0)
			for i in range(8):
				var a := anim_phase * 0.65 + float(i) * TAU / 8.0
				var gp := hub + Vector2(cos(a) * rad, sin(a) * rad)
				ci.draw_line(hub, gp, Color(1.0, 0.9, 0.48), 3.0)
				var gcol := Color.from_hsv(float(i) / 8.0, 0.82, 0.96)
				# Gondola hangs straight unless Overclocked!
				var spin_off := sin(anim_phase * 5.0 + float(i)) * 12.0 if throttle > 1.15 else 0.0
				ArtHelpers.draw_outlined_rect(ci, Rect2(gp.x - 16 + spin_off, gp.y - 6, 32, 26), gcol, 2.2)
				ci.draw_rect(Rect2(gp.x - 11 + spin_off, gp.y - 2, 22, 10), Color(0.95, 0.96, 1.0, 0.85))
				ArtHelpers.draw_glow_bulb(ci, gp, gcol, 4.5, lit)
			ci.draw_circle(hub, 18.0, accent)
			ci.draw_arc(hub, 18.0, 0, TAU, 16, ArtHelpers.INK, 2.5)
			ArtHelpers.draw_glow_bulb(ci, hub, Color(1.0, 0.9, 0.3), 7.0, lit)

		"kora_kora":
			var pivot := base + Vector2(0, -190)
			# Tall red-gold carnival support legs
			ci.draw_line(base + Vector2(-88, -6), pivot, Color(0.88, 0.24, 0.2), 11.0)
			ci.draw_line(base + Vector2(88, -6), pivot, Color(0.88, 0.24, 0.2), 11.0)
			ci.draw_circle(pivot, 14.0, Color(1.0, 0.84, 0.22))
			# Swinging Pirate Ship!
			var amp := deg_to_rad(clampf(44.0 * throttle * (1.35 if throttle > 1.0 else 1.0), 14.0, 118.0))
			var ang := sin(anim_phase * 1.15) * amp
			var arm_len := 134.0
			var ship_c := pivot + Vector2(sin(ang) * arm_len, cos(ang) * arm_len)
			var tangent := Vector2(cos(ang), -sin(ang))
			var normal := Vector2(-sin(ang), -cos(ang))
			ci.draw_line(pivot, ship_c - tangent * 36.0, Color(0.95, 0.88, 0.72), 5.0)
			ci.draw_line(pivot, ship_c + tangent * 36.0, Color(0.95, 0.88, 0.72), 5.0)
			# Curved pirate hull polygon
			var hull := PackedVector2Array([
				ship_c - tangent * 82.0 + normal * 26.0,
				ship_c - tangent * 56.0 - normal * 18.0,
				ship_c + tangent * 56.0 - normal * 18.0,
				ship_c + tangent * 82.0 + normal * 26.0,
				ship_c + tangent * 52.0 + normal * 14.0,
				ship_c - tangent * 52.0 + normal * 14.0,
			])
			ci.draw_colored_polygon(hull, Color(0.54, 0.22, 0.12))
			ci.draw_polyline(PackedVector2Array([hull[0], hull[1], hull[2], hull[3], hull[4], hull[5], hull[0]]), ArtHelpers.INK, 2.5)
			# Dragon prow & stern lights
			ArtHelpers.draw_glow_bulb(ci, ship_c - tangent * 76.0 + normal * 26.0, Color(1.0, 0.86, 0.2), 6.0, lit)
			ArtHelpers.draw_glow_bulb(ci, ship_c + tangent * 76.0 + normal * 26.0, Color(1.0, 0.25, 0.45), 6.0, lit)

		"tong_setan":
			# Slatted wooden Wall of Death barrel
			ArtHelpers.draw_outlined_rect(ci, Rect2(base.x - 86, base.y - 122, 172, 114), Color(0.58, 0.36, 0.18), 2.8)
			for i in range(1, 8):
				var sx := base.x - 86.0 + float(i) * 21.5
				ci.draw_line(Vector2(sx, base.y - 122), Vector2(sx, base.y - 8), Color(0.36, 0.2, 0.08), 2.2)
			# Glowing Marquee Top Rim
			ArtHelpers.draw_outlined_rect(ci, Rect2(base.x - 94, base.y - 146, 188, 28), accent, 2.5)
			for i in range(6):
				ArtHelpers.draw_glow_bulb(ci, Vector2(base.x - 75 + i * 30, base.y - 132), Color(1.0, 0.92, 0.3), 4.5, lit)
			# Circling Joki Stunt Motorbike peeking over wall!
			if GameManager.has_staff("joki"):
				var bx := base.x + sin(anim_phase * 2.8) * 68.0
				var by := base.y - 150.0 + cos(anim_phase * 2.8) * 8.0
				ArtHelpers.draw_outlined_rect(ci, Rect2(bx - 18, by - 12, 36, 16), Color(0.95, 0.2, 0.16), 2.0)
				ci.draw_circle(Vector2(bx, by - 18), 9.0, Color(1.0, 0.88, 0.25))
				if is_operational() and riders_onboard.size() > 0:
					# Floating green saweran money bills!
					var my := base.y - 172.0 - fmod(anim_phase * 24.0, 32.0)
					ArtHelpers.draw_outlined_rect(ci, Rect2(base.x - 24, my, 18, 9), Color(0.3, 0.88, 0.42), 1.4)
					ArtHelpers.draw_outlined_rect(ci, Rect2(base.x + 12, my + 8, 18, 9), Color(0.3, 0.88, 0.42), 1.4)

		"komedi_putar":
			# Striped fairytale canopy
			ArtHelpers.draw_outlined_rect(ci, Rect2(base.x - 84, base.y - 116, 168, 108), Color(0.26, 0.16, 0.32, 0.35), 2.0)
			var roof := PackedVector2Array([base + Vector2(-98, -112), base + Vector2(0, -172), base + Vector2(98, -112)])
			ci.draw_colored_polygon(roof, dark_accent)
			ci.draw_polyline(PackedVector2Array([roof[0], roof[1], roof[2], roof[0]]), ArtHelpers.INK, 2.5)
			for i in range(4):
				var hx := base.x + sin(anim_phase * 1.1 + float(i) * PI * 0.5) * 66.0
				var hy := base.y - 46.0 + sin(anim_phase * 2.4 + float(i)) * 12.0
				ci.draw_line(Vector2(hx, base.y - 112), Vector2(hx, base.y - 10), Color(1.0, 0.88, 0.35), 3.0)
				ArtHelpers.draw_outlined_rect(ci, Rect2(hx - 16, hy - 12, 32, 20), Color.from_hsv(float(i) * 0.25, 0.78, 0.96), 2.0)
			for i in range(5):
				ArtHelpers.draw_glow_bulb(ci, Vector2(base.x - 72 + i * 36, base.y - 112), Color(1.0, 0.88, 0.3), 4.5, lit)

		"rumah_hantu":
			# Spooky Haunted Tent with glowing eyes & hopping Pocong!
			ArtHelpers.draw_outlined_rect(ci, Rect2(base.x - 88, base.y - 134, 176, 126), Color(0.18, 0.1, 0.28), 2.8)
			var roof := PackedVector2Array([base + Vector2(-96, -134), base + Vector2(0, -176), base + Vector2(96, -134)])
			ci.draw_colored_polygon(roof, Color(0.38, 0.14, 0.58))
			ci.draw_polyline(PackedVector2Array([roof[0], roof[1], roof[2], roof[0]]), ArtHelpers.INK, 2.5)
			ArtHelpers.draw_outlined_rect(ci, Rect2(base.x - 28, base.y - 84, 56, 76), Color(0.05, 0.03, 0.09), 2.2)
			# Hopping Pocong outside entrance!
			var hop := absf(sin(anim_phase * 2.4)) * 16.0
			var pc := base + Vector2(54, -42 - hop)
			ArtHelpers.draw_outlined_rect(ci, Rect2(pc.x - 10, pc.y - 24, 20, 44), Color(0.92, 0.98, 0.92), 2.0)
			ci.draw_circle(pc + Vector2(-3, -14), 2.2, Color(0.1, 0.1, 0.1))
			ci.draw_circle(pc + Vector2(3, -14), 2.2, Color(0.1, 0.1, 0.1))
			ArtHelpers.draw_glow_bulb(ci, base + Vector2(-46, -110), Color(0.32, 1.0, 0.42), 5.5, lit)
			ArtHelpers.draw_glow_bulb(ci, base + Vector2(46, -110), Color(0.32, 1.0, 0.42), 5.5, lit)

		"istana_balon":
			var bh := 124.0 * balloon_scale
			ArtHelpers.draw_outlined_rect(ci, Rect2(base.x - 86, base.y - bh * 0.45, 172, bh * 0.45), Color(1.0, 0.82, 0.18), 2.4)
			ArtHelpers.draw_outlined_rect(ci, Rect2(base.x - 86, base.y - bh, 42, bh), Color(1.0, 0.26, 0.48), 2.4)
			ArtHelpers.draw_outlined_rect(ci, Rect2(base.x + 44, base.y - bh, 42, bh), Color(0.18, 0.78, 1.0), 2.4)
			ArtHelpers.draw_outlined_rect(ci, Rect2(base.x - 26, base.y - bh * 0.86, 52, bh * 0.86), Color(0.28, 0.9, 0.44), 2.4)
			ArtHelpers.draw_glow_bulb(ci, base + Vector2(-65, -bh), Color(1.0, 0.9, 0.3), 4.5, lit)
			ArtHelpers.draw_glow_bulb(ci, base + Vector2(65, -bh), Color(0.2, 0.92, 1.0), 4.5, lit)

		"ombak_banyu":
			ArtHelpers.draw_outlined_rect(ci, Rect2(base.x - 20, base.y - 70, 40, 62), Color(0.88, 0.72, 0.22), 2.2)
			var tilt := sin(anim_phase * 1.6) * 18.0
			ci.draw_line(base + Vector2(-84, -66 + tilt), base + Vector2(84, -66 - tilt), accent, 14.0)
			for i in range(4):
				var u := float(i) / 3.0
				var p := (base + Vector2(-72, -80 + tilt)).lerp(base + Vector2(72, -80 - tilt), u)
				ArtHelpers.draw_outlined_rect(ci, Rect2(p.x - 14, p.y - 12, 28, 22), Color.from_hsv(u, 0.82, 0.95), 2.0)
				ArtHelpers.draw_glow_bulb(ci, p, Color(0.2, 0.95, 1.0), 4.2, lit)

		"odong_odong":
			ci.draw_line(base + Vector2(0, -10), base + Vector2(0, -122), Color(0.95, 0.8, 0.22), 9.0)
			var umb := PackedVector2Array([base + Vector2(-86, -106), base + Vector2(0, -146), base + Vector2(86, -106)])
			ci.draw_colored_polygon(umb, dark_accent)
			ci.draw_polyline(PackedVector2Array([umb[0], umb[1], umb[2], umb[0]]), ArtHelpers.INK, 2.4)
			for i in range(3):
				var cx := base.x + sin(anim_phase * 1.3 + float(i) * TAU / 3.0) * 64.0
				var ccol := Color.from_hsv(float(i) / 3.0, 0.85, 0.96)
				ArtHelpers.draw_outlined_rect(ci, Rect2(cx - 22, base.y - 42, 44, 24), ccol, 2.2)
				ci.draw_circle(Vector2(cx - 12, base.y - 16), 7.0, Color(0.18, 0.18, 0.22))
				ci.draw_circle(Vector2(cx + 12, base.y - 16), 7.0, Color(0.18, 0.18, 0.22))
			ArtHelpers.draw_glow_bulb(ci, base + Vector2(-60, -106), Color(1, 0.9, 0.25), 4.5, lit)
			ArtHelpers.draw_glow_bulb(ci, base + Vector2(60, -106), Color(0.25, 0.92, 1), 4.5, lit)

		"pancing_bebek":
			ArtHelpers.draw_outlined_rect(ci, Rect2(base.x - 82, base.y - 54, 164, 46), Color(0.14, 0.62, 0.94), 2.5)
			for i in range(5):
				var dx := base.x - 58.0 + fmod(float(i) * 32.0 + anim_phase * 18.0, 116.0)
				var dy := base.y - 52.0 + sin(anim_phase * 3.0 + float(i)) * 4.0
				ci.draw_circle(Vector2(dx, dy), 9.0, Color(1.0, 0.88, 0.16))
				ci.draw_arc(Vector2(dx, dy), 9.0, 0, TAU, 12, ArtHelpers.INK, 1.8)
			# Booth canopy
			ci.draw_line(base + Vector2(-78, -54), base + Vector2(-78, -124), Color(0.62, 0.42, 0.22), 6.0)
			ci.draw_line(base + Vector2(78, -54), base + Vector2(78, -124), Color(0.62, 0.42, 0.22), 6.0)
			ArtHelpers.draw_outlined_rect(ci, Rect2(base.x - 90, base.y - 140, 180, 22), dark_accent, 2.4)
			ArtHelpers.draw_glow_bulb(ci, base + Vector2(0, -118), Color(1.0, 0.92, 0.45), 5.5, lit)

		_:
			# Cozy Indonesian Gerobak / Booth (Telur Gulung, Arumanis, Lempar Gelang)
			ArtHelpers.draw_outlined_rect(ci, Rect2(base.x - 74, base.y - 68, 148, 56), Color(0.68, 0.44, 0.22), 2.4)
			ArtHelpers.draw_outlined_rect(ci, Rect2(base.x - 66, base.y - 110, 132, 42), Color(0.72, 0.9, 0.98, 0.35), 2.0)
			# Colorful snacks / prize bottles inside glass case
			for i in range(5):
				var bx := base.x - 50.0 + float(i) * 24.0
				ArtHelpers.draw_outlined_rect(ci, Rect2(bx - 6, base.y - 92, 12, 22), Color.from_hsv(float(i) * 0.2, 0.8, 0.96), 1.6)
			# Striped Awning
			var aw_x := base.x - 86.0
			for i in range(6):
				var sc := dark_accent if i % 2 == 0 else Color(0.98, 0.94, 0.84)
				ArtHelpers.draw_outlined_rect(ci, Rect2(aw_x + float(i) * 28.6, base.y - 134, 29.0, 24), sc, 1.8)
			# Warm hanging market lamp
			ArtHelpers.draw_glow_bulb(ci, base + Vector2(0, -104), Color(1.0, 0.88, 0.38), 6.0, lit)

	# Overclock Sparks & Smoke!
	if is_operational() and (throttle > 1.12 or durability < 25.0) and fmod(_spark_t, 0.26) < 0.13:
		ArtHelpers.draw_glow_bulb(ci, base + Vector2(randf_range(-28, 28), -110), Color(1.0, 0.55, 0.1), 10.0, true, 1.6)

	# Cozy Wooden Signboard Label above Ride
	var sign_y := base.y - (216.0 if ride_id in ["bianglala", "kora_kora"] else 172.0)
	var status := "ON %d%% (%d/%d)" % [int(throttle * 100), riders_onboard.size(), int(info["capacity"])]
	var s_col := Color(0.95, 0.98, 0.85)
	if ride_id == "tong_setan" and not GameManager.has_staff("joki"):
		status = "BUTUH JOKI!"
		s_col = Color(1.0, 0.45, 0.35)
	elif durability <= 2.0:
		status = "RUSAK! SERVIS!"
		s_col = Color(1.0, 0.35, 0.3)
	elif throttle > 1.08:
		status = "OVERCLOCK %d%%!!" % int(throttle * 100)
		s_col = Color(1.0, 0.38, 0.3)
	elif not is_operational():
		status = "MATI / OFF"
		s_col = Color(0.75, 0.78, 0.85)

	ArtHelpers.draw_outlined_rect(ci, Rect2(base.x - 96, sign_y - 38, 192, 42), Color(0.14, 0.1, 0.08, 0.86), 2.0, Color(1.0, 0.82, 0.32))
	ci.draw_string(font, Vector2(base.x - 90, sign_y - 20), String(info["name"]), HORIZONTAL_ALIGNMENT_CENTER, 180, 14, Color(1.0, 0.92, 0.42))
	ci.draw_string(font, Vector2(base.x - 90, sign_y - 3), "%s | %d%%" % [status, int(durability)], HORIZONTAL_ALIGNMENT_CENTER, 180, 12, s_col)
