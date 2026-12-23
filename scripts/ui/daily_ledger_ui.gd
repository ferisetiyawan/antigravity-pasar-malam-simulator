class_name DailyLedgerUI
extends Control

## End-of-Night Financial Receipt ("Laporan Keuangan Juragan")

var _title_lbl: Label
var _body_lbl: Label

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	visible = false
	_build_ui()
	GameManager.day_summary_ready.connect(_show_summary)

func _build_ui() -> void:
	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.02, 0.02, 0.06, 0.82)
	add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(560, 440)
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.11, 0.09, 0.2, 0.98)
	st.border_color = Color(1.0, 0.78, 0.24)
	st.set_border_width_all(3)
	st.set_corner_radius_all(18)
	st.content_margin_left = 26
	st.content_margin_right = 26
	st.content_margin_top = 20
	st.content_margin_bottom = 20
	panel.add_theme_stylebox_override("panel", st)
	center.add_child(panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 14)
	panel.add_child(vb)

	_title_lbl = Label.new()
	_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_lbl.add_theme_font_size_override("font_size", 26)
	_title_lbl.add_theme_color_override("font_color", Color(1.0, 0.88, 0.35))
	vb.add_child(_title_lbl)

	_body_lbl = Label.new()
	_body_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body_lbl.add_theme_font_size_override("font_size", 18)
	_body_lbl.add_theme_color_override("font_color", Color(0.95, 0.95, 0.98))
	vb.add_child(_body_lbl)

	var btn := Button.new()
	btn.text = "SIMPAN & LANJUT HARI BERIKUTNYA"
	btn.custom_minimum_size = Vector2(0, 56)
	btn.add_theme_font_size_override("font_size", 20)
	var bst := StyleBoxFlat.new()
	bst.bg_color = Color(0.18, 0.76, 0.44)
	bst.set_corner_radius_all(12)
	btn.add_theme_stylebox_override("normal", bst)
	btn.pressed.connect(func():
		visible = false
		GameManager.start_next_day()
	)
	vb.add_child(btn)

func _show_summary(s: Dictionary) -> void:
	_title_lbl.text = "LAPORAN KEUANGAN HARI KE-%d" % int(s.get("day", 1))
	_body_lbl.text = (
		"Tiket Wahana & Game  :  %s\n"
		+ "Penjualan Kuliner    :  %s\n"
		+ "Saweran & Tip Warga  :  %s\n"
		+ "Bonus Viral Kocak    :  %s\n"
		+ "Pengeluaran & Gaji   : -%s\n"
		+ "----------------------------------------\n"
		+ "LABA BERSIH MALAM    :  %s\n"
		+ "SALDO JURAGAN        :  %s\n\n"
		+ "Pengunjung Dilayani: %d | Ragdoll Kocak: %d | Copet Ditangkap: %d\n"
		+ "Reputasi: ★%.1f   |   Keviralan: %d"
	) % [
		GameData.format_rp(int(s.get("ticket_income", 0))),
		GameData.format_rp(int(s.get("food_income", 0))),
		GameData.format_rp(int(s.get("tip_income", 0))),
		GameData.format_rp(int(s.get("viral_income", 0))),
		GameData.format_rp(int(s.get("expenses", 0))),
		GameData.format_rp(int(s.get("net_profit", 0))),
		GameData.format_rp(int(s.get("ending_money", 0))),
		int(s.get("visitors_served", 0)),
		int(s.get("ragdolls", 0)),
		int(s.get("copet_caught", 0)),
		float(s.get("reputation", 2.0)),
		int(s.get("viral_clout", 0)),
	]
	visible = true
