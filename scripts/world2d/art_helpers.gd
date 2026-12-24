class_name ArtHelpers
extends RefCounted

## Cozy 2D Indonesian storybook art helpers inspired by Warung Life Simulator:
## Warm dark ink outlines, soft shading, multi-ring neon bulb halos, bunting flags,
## parallax trees/houses, and expressive Indonesian cartoon character rendering!

const INK := Color(0.18, 0.11, 0.08, 0.92)

static func draw_outlined_rect(ci: CanvasItem, rect: Rect2, fill: Color, outline_w: float = 2.5, outline_col: Color = INK) -> void:
	ci.draw_rect(rect, fill, true)
	ci.draw_rect(rect, outline_col, false, outline_w)

static func draw_vertical_gradient(ci: CanvasItem, rect: Rect2, top_col: Color, bot_col: Color, bands: int = 12) -> void:
	var bh := rect.size.y / float(bands)
	for i in range(bands):
		var t := float(i) / float(max(1, bands - 1))
		var c := top_col.lerp(bot_col, t)
		ci.draw_rect(Rect2(rect.position.x, rect.position.y + i * bh, rect.size.x, bh + 1.5), c, true)

static func draw_glow_bulb(ci: CanvasItem, pos: Vector2, col: Color, radius: float, lit: bool, intensity: float = 1.0) -> void:
	if lit:
		ci.draw_circle(pos, radius * 3.8, Color(col.r, col.g, col.b, 0.14 * intensity))
		ci.draw_circle(pos, radius * 2.2, Color(col.r, col.g, col.b, 0.30 * intensity))
		ci.draw_circle(pos, radius, col.lightened(0.28))
		ci.draw_circle(pos + Vector2(-radius * 0.25, -radius * 0.25), radius * 0.38, Color(1, 1, 1, 0.9))
	else:
		ci.draw_circle(pos, radius * 0.85, col.darkened(0.65))
		ci.draw_arc(pos, radius * 0.85, 0, TAU, 12, INK, 1.5)

static func draw_garland(ci: CanvasItem, p0: Vector2, p1: Vector2, sag: float, lit: bool, phase: float, count: int = 9) -> void:
	var pts := PackedVector2Array()
	for i in range(count + 1):
		var u := float(i) / float(count)
		var p := p0.lerp(p1, u)
		p.y += sin(u * PI) * sag
		pts.append(p)
	ci.draw_polyline(pts, Color(0.18, 0.14, 0.12, 0.85), 2.2)

	var bulb_cols := [
		Color(1.0, 0.25, 0.52),
		Color(1.0, 0.86, 0.18),
		Color(0.16, 0.9, 1.0),
		Color(0.35, 0.96, 0.45),
		Color(1.0, 0.52, 0.16),
	]
	for i in range(1, count):
		var p := pts[i]
		var col: Color = bulb_cols[i % bulb_cols.size()]
		# Little festive bunting triangle + glowing bulb
		var tri := PackedVector2Array([p + Vector2(-9, 0), p + Vector2(9, 0), p + Vector2(0, 14)])
		ci.draw_colored_polygon(tri, col.darkened(0.12))
		var pulse := 0.85 + 0.15 * sin(phase * 4.5 + float(i))
		draw_glow_bulb(ci, p + Vector2(0, 4), col, 5.2, lit, pulse)

static func draw_palm_tree(ci: CanvasItem, base: Vector2, scale_f: float, sway: float, night_tint: float) -> void:
	var trunk_top := base + Vector2(sway * 10.0, -118.0 * scale_f)
	var trunk_col := Color(0.46, 0.31, 0.19).darkened(night_tint * 0.55)
	ci.draw_line(base, trunk_top, trunk_col, 11.0 * scale_f)
	ci.draw_line(base, trunk_top, INK, 2.0)
	var leaf_col := Color(0.22, 0.56, 0.24).darkened(night_tint * 0.55)
	for i in range(5):
		var ang := -PI + 0.35 + float(i) * 0.62 + sway * 0.08
		var tip := trunk_top + Vector2(cos(ang) * 52.0 * scale_f, sin(ang) * 32.0 * scale_f + 16.0 * scale_f)
		var mid := trunk_top.lerp(tip, 0.5) + Vector2(0, -16.0 * scale_f)
		ci.draw_colored_polygon(PackedVector2Array([trunk_top, mid, tip, mid + Vector2(0, 12.0 * scale_f)]), leaf_col)

static func draw_village_house(ci: CanvasItem, base: Vector2, w: float, h: float, wall_col: Color, roof_col: Color, lit_windows: bool, night_tint: float) -> void:
	var wc := wall_col.darkened(night_tint * 0.52)
	var rc := roof_col.darkened(night_tint * 0.45)
	draw_outlined_rect(ci, Rect2(base.x - w * 0.5, base.y - h, w, h), wc, 2.0)
	var roof := PackedVector2Array([
		Vector2(base.x - w * 0.6, base.y - h + 2),
		Vector2(base.x, base.y - h - h * 0.55),
		Vector2(base.x + w * 0.6, base.y - h + 2),
	])
	ci.draw_colored_polygon(roof, rc)
	ci.draw_polyline(PackedVector2Array([roof[0], roof[1], roof[2], roof[0]]), INK, 2.2)
	var win_col := Color(1.0, 0.88, 0.42) if lit_windows else Color(0.24, 0.34, 0.44).darkened(night_tint * 0.4)
	draw_outlined_rect(ci, Rect2(base.x - w * 0.28, base.y - h * 0.68, w * 0.2, h * 0.28), win_col, 1.8)
	draw_outlined_rect(ci, Rect2(base.x + w * 0.08, base.y - h * 0.68, w * 0.2, h * 0.28), win_col, 1.8)
	if lit_windows:
		ci.draw_circle(Vector2(base.x - w * 0.18, base.y - h * 0.54), 18.0, Color(1.0, 0.82, 0.32, 0.16))

static func draw_character(
	ci: CanvasItem,
	foot_pos: Vector2,
	arch: String,
	shirt_col: Color,
	pants_col: Color,
	facing: float,
	walk_phase: float,
	scale_f: float = 1.0,
	dizzy: bool = false,
	ragdoll_angle: float = 0.0,
	held_tool: int = -1
) -> void:
	var s := scale_f
	# Ground shadow
	if absf(ragdoll_angle) < 0.05:
		ci.draw_circle(foot_pos + Vector2(0, 2), 18.0 * s, Color(0, 0, 0, 0.25))

	ci.draw_set_transform(foot_pos + Vector2(0, -34.0 * s), ragdoll_angle, Vector2(facing * s, s))

	var leg_swing := sin(walk_phase) * 9.0
	var arm_swing := -sin(walk_phase) * 8.0

	# Back arm
	ci.draw_line(Vector2(-4, -4), Vector2(-10 + arm_swing, 12), shirt_col.darkened(0.2), 7.0)
	# Legs
	ci.draw_line(Vector2(-6, 12), Vector2(-8 - leg_swing, 34), pants_col, 8.0)
	ci.draw_line(Vector2(6, 12), Vector2(8 + leg_swing, 34), pants_col, 8.0)
	# Sandals / shoes
	ci.draw_circle(Vector2(-8 - leg_swing, 34), 4.5, Color(0.22, 0.16, 0.12))
	ci.draw_circle(Vector2(8 + leg_swing, 34), 4.5, Color(0.22, 0.16, 0.12))

	# Torso (Rounded cozy outfit)
	var body_r := Rect2(-14, -14, 28, 30)
	if arch == "emak":
		# Floral daster dress skirt
		var skirt := PackedVector2Array([Vector2(-14, -12), Vector2(14, -12), Vector2(20, 26), Vector2(-20, 26)])
		ci.draw_colored_polygon(skirt, shirt_col)
		ci.draw_polyline(PackedVector2Array([skirt[0], skirt[1], skirt[2], skirt[3], skirt[0]]), INK, 2.2)
		ci.draw_circle(Vector2(-4, 4), 3.0, Color(1, 0.92, 0.55))
		ci.draw_circle(Vector2(6, 12), 3.0, Color(1, 0.92, 0.55))
	else:
		draw_outlined_rect(ci, body_r, shirt_col, 2.2)
		if arch == "juragan":
			# Warm batik sash / apron
			draw_outlined_rect(ci, Rect2(-13, 4, 26, 11), Color(0.45, 0.25, 0.12), 1.6)
		elif arch == "bocil":
			# Sporty jersey stripe
			ci.draw_rect(Rect2(-13, -4, 26, 6), Color(1.0, 0.92, 0.25))
		elif arch == "preman":
			# Open black vest over white tee
			ci.draw_rect(Rect2(-4, -13, 8, 28), Color(0.92, 0.9, 0.86))

	# Head with warm Indonesian skin tone (or greenish if dizzy Korban Kora-Kora!)
	var skin := Color(0.62, 0.9, 0.45) if dizzy else Color(0.93, 0.75, 0.58)
	var head_c := Vector2(0, -29)
	ci.draw_circle(head_c, 16.5, skin)
	ci.draw_arc(head_c, 16.5, 0, TAU, 24, INK, 2.2)

	# Expressive eyes, blush & mouth
	if dizzy or absf(ragdoll_angle) > 0.2:
		# Comedic X/O panic face!
		ci.draw_circle(head_c + Vector2(5, -2), 3.2, Color.WHITE)
		ci.draw_circle(head_c + Vector2(5, -2), 1.4, INK)
		ci.draw_circle(head_c + Vector2(11, -2), 3.2, Color.WHITE)
		ci.draw_circle(head_c + Vector2(11, -2), 1.4, INK)
		ci.draw_circle(head_c + Vector2(8, 7), 4.2, Color(0.45, 0.14, 0.14))
	elif arch == "preman":
		# Tough sunglasses
		ci.draw_rect(Rect2(1, -34, 15, 6), Color(0.08, 0.08, 0.1))
		ci.draw_line(head_c + Vector2(3, 6), head_c + Vector2(12, 5), INK, 2.2)
	else:
		# Cozy smiling eyes + warm rosy cheeks
		ci.draw_circle(head_c + Vector2(4, -2), 2.3, INK)
		ci.draw_circle(head_c + Vector2(11, -2), 2.3, INK)
		ci.draw_circle(head_c + Vector2(2, 3), 2.6, Color(0.98, 0.52, 0.48, 0.45))
		ci.draw_arc(head_c + Vector2(7.5, 4), 4.5, 0.2, PI - 0.2, 10, Color(0.52, 0.2, 0.16), 2.0)

	# Signature Indonesian Headgear / Accessories
	match arch:
		"juragan":
			# Classic Indonesian Peci Hitam + warm smile
			draw_outlined_rect(ci, Rect2(-14, -48, 28, 10), Color(0.14, 0.14, 0.18), 2.0)
		"bocil":
			# Backwards red baseball cap
			ci.draw_arc(head_c + Vector2(0, -4), 15.0, PI, TAU, 16, Color(0.95, 0.2, 0.2), 8.0)
			ci.draw_rect(Rect2(-22, -37, 12, 5), Color(0.95, 0.2, 0.2))
		"emak":
			# Colorful Hijab / headscarf + tote bag
			ci.draw_arc(head_c + Vector2(-2, -1), 17.5, PI * 0.72, TAU * 0.92, 20, shirt_col.lightened(0.15), 9.0)
			draw_outlined_rect(ci, Rect2(-22, 2, 12, 16), Color(1.0, 0.82, 0.22), 1.8)
		"bucin":
			# Cute hair + floating pink heart!
			ci.draw_arc(head_c + Vector2(0, -3), 15.0, PI, TAU, 16, Color(0.22, 0.15, 0.14), 7.0)
			ci.draw_circle(Vector2(0, -56), 5.0, Color(1.0, 0.28, 0.62))
			ci.draw_circle(Vector2(6, -56), 5.0, Color(1.0, 0.28, 0.62))
			ci.draw_colored_polygon(PackedVector2Array([Vector2(-4.5, -54), Vector2(10.5, -54), Vector2(3, -45)]), Color(1.0, 0.28, 0.62))
		"preman":
			# Red headband
			ci.draw_rect(Rect2(-15, -42, 30, 6), Color(0.88, 0.16, 0.16))
		"copet":
			# Dark sneaky hoodie & low cap
			ci.draw_arc(head_c + Vector2(-1, -2), 17.5, PI * 0.85, TAU * 0.96, 18, Color(0.14, 0.16, 0.2), 9.0)
			ci.draw_rect(Rect2(6, -39, 14, 4), Color(0.12, 0.14, 0.18))
		"lost_kid":
			# Teardrops + yellow cap
			ci.draw_arc(head_c + Vector2(0, -4), 14.5, PI, TAU, 16, Color(1.0, 0.82, 0.18), 7.0)
			ci.draw_circle(head_c + Vector2(4, 3), 2.5, Color(0.35, 0.82, 1.0))
			ci.draw_circle(head_c + Vector2(11, 3), 2.5, Color(0.35, 0.82, 1.0))
		_:
			ci.draw_arc(head_c + Vector2(0, -3), 15.0, PI, TAU, 16, Color(0.18, 0.14, 0.12), 7.0)

	# Front arm + Held Tool for MC (Juragan)
	var hand_pos := Vector2(12 - arm_swing, 8)
	ci.draw_line(Vector2(6, -4), hand_pos, shirt_col.lightened(0.08), 7.0)
	if held_tool >= 0:
		match held_tool:
			GameData.ToolType.WRENCH:
				ci.draw_line(hand_pos, hand_pos + Vector2(16, -12), Color(0.78, 0.82, 0.88), 5.0)
				ci.draw_circle(hand_pos + Vector2(17, -13), 5.5, Color(0.78, 0.82, 0.88))
			GameData.ToolType.FUEL_CAN:
				draw_outlined_rect(ci, Rect2(hand_pos.x - 4, hand_pos.y - 4, 16, 20), Color(0.92, 0.22, 0.14), 2.0)
			GameData.ToolType.BROOM:
				ci.draw_line(hand_pos + Vector2(-4, -14), hand_pos + Vector2(12, 18), Color(0.68, 0.45, 0.22), 4.0)
				draw_outlined_rect(ci, Rect2(hand_pos.x + 6, hand_pos.y + 14, 14, 10), Color(0.92, 0.78, 0.32), 1.8)
			GameData.ToolType.TICKET_ROLL:
				ci.draw_circle(hand_pos + Vector2(6, -2), 7.5, Color(0.28, 0.72, 1.0))
				ci.draw_arc(hand_pos + Vector2(6, -2), 7.5, 0, TAU, 12, INK, 1.8)
			GameData.ToolType.FLASHLIGHT:
				draw_outlined_rect(ci, Rect2(hand_pos.x, hand_pos.y - 4, 18, 8), Color(0.22, 0.24, 0.3), 1.8)
				ci.draw_circle(hand_pos + Vector2(18, 0), 4.5, Color(1.0, 0.96, 0.6))

	# Reset transform
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
