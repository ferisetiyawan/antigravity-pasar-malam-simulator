class_name MemePhotoUI
extends Control

## "Foto Momen Kocak" — Instant Freeze-Frame Viral Meme Capture Mode!
## Captures the live 3D viewport, wraps it in Indonesian viral meme borders, awards Viral Cash,
## and saves PNG to user:// storage on Android.

var _photo_rect: TextureRect
var _top_lbl: Label
var _bot_lbl: Label
var _sub_lbl: Label
var _captured_img: Image = null
var _caption_idx := 0

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	visible = false
	_build_ui()

func _build_ui() -> void:
	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.02, 0.01, 0.05, 0.85)
	add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(680, 500)
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.08, 0.08, 0.12)
	st.border_color = Color(1.0, 0.25, 0.58)
	st.set_border_width_all(4)
	st.set_corner_radius_all(16)
	st.content_margin_left = 18
	st.content_margin_right = 18
	st.content_margin_top = 14
	st.content_margin_bottom = 14
	panel.add_theme_stylebox_override("panel", st)
	center.add_child(panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	panel.add_child(vb)

	_top_lbl = Label.new()
	_top_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_top_lbl.add_theme_font_size_override("font_size", 24)
	_top_lbl.add_theme_color_override("font_color", Color(1.0, 0.92, 0.2))
	vb.add_child(_top_lbl)

	_photo_rect = TextureRect.new()
	_photo_rect.custom_minimum_size = Vector2(620, 310)
	_photo_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_photo_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	vb.add_child(_photo_rect)

	_bot_lbl = Label.new()
	_bot_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_bot_lbl.add_theme_font_size_override("font_size", 20)
	_bot_lbl.add_theme_color_override("font_color", Color.WHITE)
	vb.add_child(_bot_lbl)

	_sub_lbl = Label.new()
	_sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_sub_lbl.add_theme_font_size_override("font_size", 15)
	_sub_lbl.add_theme_color_override("font_color", Color(0.4, 1.0, 0.65))
	vb.add_child(_sub_lbl)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	vb.add_child(row)

	var swap_btn := Button.new()
	swap_btn.text = "GANTI CAPTION"
	swap_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	swap_btn.custom_minimum_size = Vector2(0, 48)
	swap_btn.pressed.connect(_next_caption)
	row.add_child(swap_btn)

	var save_btn := Button.new()
	save_btn.text = "SIMPAN & POSTING (+Rp 25.000)"
	save_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	save_btn.custom_minimum_size = Vector2(0, 48)
	var sbt := StyleBoxFlat.new()
	sbt.bg_color = Color(0.95, 0.25, 0.56)
	sbt.set_corner_radius_all(10)
	save_btn.add_theme_stylebox_override("normal", sbt)
	save_btn.pressed.connect(_save_and_post)
	row.add_child(save_btn)

	var close_btn := Button.new()
	close_btn.text = "TUTUP"
	close_btn.custom_minimum_size = Vector2(110, 48)
	close_btn.pressed.connect(_close)
	row.add_child(close_btn)

func capture_moment() -> void:
	SoundFX.play("camera")
	var tex := get_viewport().get_texture()
	if tex:
		_captured_img = tex.get_image()
		if _captured_img:
			_photo_rect.texture = ImageTexture.create_from_image(_captured_img)
	_caption_idx = randi() % GameData.MEME_CAPTIONS.size()
	_apply_caption()
	var ctx_reason := String(GameManager.viral_context.get("reason", "MOMEN PASAR MALAM VIRAL!"))
	_sub_lbl.text = "Momen: %s | #PasarMalamSimulator" % ctx_reason
	GameManager.is_paused = true
	visible = true

func _next_caption() -> void:
	_caption_idx = (_caption_idx + 1) % GameData.MEME_CAPTIONS.size()
	SoundFX.play("click")
	_apply_caption()

func _apply_caption() -> void:
	var cap: Dictionary = GameData.MEME_CAPTIONS[_caption_idx]
	_top_lbl.text = String(cap["top"])
	_bot_lbl.text = String(cap["bottom"])

func _save_and_post() -> void:
	if _captured_img:
		var fname := "user://foto_kocak_%d.png" % Time.get_unix_time_from_system()
		_captured_img.save_png(fname)
	GameManager.add_income(25000, "viral_income")
	GameManager.add_viral_clout(35)
	GameManager.night_hype = minf(100.0, GameManager.night_hype + 8.0)
	SoundFX.play("coin")
	GameManager.show_toast("Foto Kocak VIRAL! Bonus +Rp 25.000 & Hype naik!", Color(1.0, 0.45, 0.82))
	_close()

func _close() -> void:
	visible = false
	GameManager.is_paused = false
