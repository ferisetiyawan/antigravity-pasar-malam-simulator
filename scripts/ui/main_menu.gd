extends Control

## Stylized Main Menu for Pasar Malam Simulator (Android & Desktop)

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_build_menu()

func _make_btn_style(bg: Color, border: Color) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(3)
	s.set_corner_radius_all(16)
	s.content_margin_left = 24
	s.content_margin_right = 24
	s.content_margin_top = 12
	s.content_margin_bottom = 12
	return s

func _build_menu() -> void:
	# Vibrant Indonesian Night Sky Gradient Background
	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.08, 0.05, 0.18)
	add_child(bg)

	# Decorative Glowing Carnival Bulb Strip at Top
	var bulb_row := HBoxContainer.new()
	bulb_row.set_anchors_preset(Control.PRESET_TOP_WIDE)
	bulb_row.offset_top = 18
	bulb_row.offset_bottom = 44
	bulb_row.alignment = BoxContainer.ALIGNMENT_CENTER
	bulb_row.add_theme_constant_override("separation", 26)
	add_child(bulb_row)

	var cols := [Color(1, 0.22, 0.5), Color(1, 0.85, 0.2), Color(0.15, 0.9, 1.0), Color(0.35, 1.0, 0.45), Color(1, 0.5, 0.15)]
	for i in range(15):
		var dot := Panel.new()
		dot.custom_minimum_size = Vector2(20, 20)
		var ds := StyleBoxFlat.new()
		ds.bg_color = cols[i % cols.size()]
		ds.set_corner_radius_all(10)
		dot.add_theme_stylebox_override("panel", ds)
		bulb_row.add_child(dot)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(680, 480)
	var cst := StyleBoxFlat.new()
	cst.bg_color = Color(0.13, 0.09, 0.25, 0.96)
	cst.border_color = Color(1.0, 0.78, 0.24)
	cst.set_border_width_all(4)
	cst.set_corner_radius_all(24)
	cst.content_margin_left = 34
	cst.content_margin_right = 34
	cst.content_margin_top = 28
	cst.content_margin_bottom = 28
	card.add_theme_stylebox_override("panel", cst)
	center.add_child(card)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 16)
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	card.add_child(vb)

	var title := Label.new()
	title.text = "PASAR MALAM SIMULATOR"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 40)
	title.add_theme_color_override("font_color", Color(1.0, 0.88, 0.28))
	vb.add_child(title)

	var sub := Label.new()
	sub.text = "3D Indonesian Night Market Tycoon & Physics Comedy (Android)"
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_font_size_override("font_size", 18)
	sub.add_theme_color_override("font_color", Color(0.55, 0.94, 1.0))
	vb.add_child(sub)

	var tips := Label.new()
	tips.text = (
		"• SIANG: Isi Solar di Pertamini, servis wahana, promosi TOA & bangun wahana di Tablet\n"
		+ "• MALAM: Atur Tuas Wahana (Hati-hati OVERCLOCK 150% bikin warga terbang!), jaga Watt Genset\n"
		+ "• WASPADA: Bocil Kematian, Emak-Emak Nawar, Preman Palak, Copet & Mati Lampu Total!"
	)
	tips.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tips.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tips.add_theme_font_size_override("font_size", 15)
	tips.add_theme_color_override("font_color", Color(0.92, 0.9, 0.98))
	vb.add_child(tips)

	if SaveManager.has_save():
		var cont_btn := Button.new()
		cont_btn.text = "LANJUTKAN PERMAINAN"
		cont_btn.custom_minimum_size = Vector2(0, 60)
		cont_btn.add_theme_font_size_override("font_size", 22)
		cont_btn.add_theme_stylebox_override("normal", _make_btn_style(Color(0.16, 0.74, 0.44), Color(0.75, 1.0, 0.82)))
		cont_btn.pressed.connect(func():
			SoundFX.play("jingle")
			SaveManager.load_game()
			get_tree().change_scene_to_file("res://scenes/main.tscn")
		)
		vb.add_child(cont_btn)

	var play_btn := Button.new()
	play_btn.text = "MULAI BARU (TANAH LAPANG DESA)"
	play_btn.custom_minimum_size = Vector2(0, 60)
	play_btn.add_theme_font_size_override("font_size", 22)
	play_btn.add_theme_stylebox_override("normal", _make_btn_style(Color(0.95, 0.24, 0.56), Color(1.0, 0.88, 0.35)))
	play_btn.pressed.connect(func():
		SoundFX.play("jingle")
		GameManager.reset_new_game(true)
		get_tree().change_scene_to_file("res://scenes/main.tscn")
	)
	vb.add_child(play_btn)

	var footer := Label.new()
	footer.text = "Kontrol Android: Jempol Kiri = Jalan | Geser Kanan = Kamera | Tombol Oranye = Aksi"
	footer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	footer.add_theme_font_size_override("font_size", 14)
	footer.add_theme_color_override("font_color", Color(0.7, 0.72, 0.86))
	vb.add_child(footer)
