extends Control

## Cozy Illustrated 2D Main Menu for Pasar Malam Simulator (Warung Life visual aesthetic!)

var _anim_t := 0.0

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_build_menu()

func _process(delta: float) -> void:
	_anim_t += delta
	queue_redraw()

func _draw() -> void:
	var w := size.x
	var h := size.y
	if w < 10.0 or h < 10.0:
		return
	# Warm twilight Pasar Malam sky gradient
	ArtHelpers.draw_vertical_gradient(self, Rect2(0, 0, w, h), Color(0.11, 0.08, 0.26), Color(0.42, 0.18, 0.34), 14)
	# Distant glowing hills & silhouette Ferris wheel
	draw_circle(Vector2(w * 0.2, h * 0.96), w * 0.3, Color(0.12, 0.22, 0.18))
	draw_circle(Vector2(w * 0.8, h * 0.96), w * 0.32, Color(0.1, 0.19, 0.16))
	# Animated Bianglala silhouette on left!
	var hub := Vector2(w * 0.14, h * 0.6)
	draw_line(hub, Vector2(hub.x - 56, h), Color(0.95, 0.78, 0.25), 7.0)
	draw_line(hub, Vector2(hub.x + 56, h), Color(0.95, 0.78, 0.25), 7.0)
	draw_arc(hub, 92.0, 0, TAU, 32, Color(1.0, 0.86, 0.3), 5.0)
	for i in range(8):
		var a := _anim_t * 0.6 + float(i) * TAU / 8.0
		var gp := hub + Vector2(cos(a) * 92.0, sin(a) * 92.0)
		draw_line(hub, gp, Color(1.0, 0.88, 0.42, 0.8), 2.5)
		ArtHelpers.draw_glow_bulb(self, gp, Color.from_hsv(float(i) / 8.0, 0.85, 0.96), 6.0, true)
	# Festive top bulb garland!
	ArtHelpers.draw_garland(self, Vector2(20, 26), Vector2(w - 20, 26), 34.0, true, _anim_t, 16)

func _make_btn_style(bg: Color, border: Color) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(3)
	s.set_corner_radius_all(18)
	s.content_margin_left = 24
	s.content_margin_right = 24
	s.content_margin_top = 12
	s.content_margin_bottom = 12
	return s

func _build_menu() -> void:
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(690, 470)
	var cst := StyleBoxFlat.new()
	cst.bg_color = Color(0.98, 0.95, 0.88, 0.96)
	cst.border_color = Color(0.55, 0.3, 0.14)
	cst.set_border_width_all(4)
	cst.set_corner_radius_all(24)
	cst.content_margin_left = 34
	cst.content_margin_right = 34
	cst.content_margin_top = 26
	cst.content_margin_bottom = 26
	card.add_theme_stylebox_override("panel", cst)
	center.add_child(card)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 14)
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	card.add_child(vb)

	var title := Label.new()
	title.text = "PASAR MALAM SIMULATOR"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 38)
	title.add_theme_color_override("font_color", Color(0.76, 0.22, 0.14))
	vb.add_child(title)

	var sub := Label.new()
	sub.text = "2D Illustrated Kampung Carnival Tycoon & Physics Comedy (v2.0)"
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_font_size_override("font_size", 17)
	sub.add_theme_color_override("font_color", Color(0.18, 0.48, 0.32))
	vb.add_child(sub)

	var tips := Label.new()
	tips.text = (
		"• SIANG: Isi Solar di Pertamini, servis wahana, promosi Motor TOA & bangun wahana di HP Juragan\n"
		+ "• MALAM: Atur Tuas Wahana (Overclock 150% bikin warga terbang ragdoll!), jaga Watt & Genset\n"
		+ "• WASPADA: Bocil Kematian, Emak-Emak Nawar, Preman Palak, Copet, Muntah Licin & Mati Lampu!"
	)
	tips.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tips.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tips.add_theme_font_size_override("font_size", 15)
	tips.add_theme_color_override("font_color", Color(0.24, 0.18, 0.14))
	vb.add_child(tips)

	if SaveManager.has_save():
		var cont_btn := Button.new()
		cont_btn.text = "LANJUTKAN PASAR MALAM"
		cont_btn.custom_minimum_size = Vector2(0, 58)
		cont_btn.add_theme_font_size_override("font_size", 21)
		cont_btn.add_theme_stylebox_override("normal", _make_btn_style(Color(0.16, 0.68, 0.38), Color(0.1, 0.42, 0.24)))
		cont_btn.pressed.connect(func():
			SoundFX.play("jingle")
			SaveManager.load_game()
			get_tree().change_scene_to_file("res://scenes/main.tscn")
		)
		vb.add_child(cont_btn)

	var play_btn := Button.new()
	play_btn.text = "MULAI BARU (TANAH LAPANG DESA)"
	play_btn.custom_minimum_size = Vector2(0, 58)
	play_btn.add_theme_font_size_override("font_size", 21)
	play_btn.add_theme_stylebox_override("normal", _make_btn_style(Color(0.88, 0.3, 0.2), Color(0.55, 0.16, 0.1)))
	play_btn.pressed.connect(func():
		SoundFX.play("jingle")
		GameManager.reset_new_game(true)
		get_tree().change_scene_to_file("res://scenes/main.tscn")
	)
	vb.add_child(play_btn)

	var footer := Label.new()
	footer.text = "Kontrol Android: ◀ KIRI / KANAN ▶ = Jalan | ▲ = Lompat | Tombol Oranye = Aksi | HP Juragan"
	footer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	footer.add_theme_font_size_override("font_size", 13)
	footer.add_theme_color_override("font_color", Color(0.45, 0.36, 0.28))
	vb.add_child(footer)
