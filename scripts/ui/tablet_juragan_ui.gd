class_name TabletJuraganUI
extends Control

## Mobile-friendly tabbed management overlay ("Tablet Juragan")
## Tabs: Wahana & Stall | Genset & Stok | Staf & Izin | Lokasi & Skill

var _panel: PanelContainer
var _money_lbl: Label
var _list_box: VBoxContainer
var _current_tab := 0
var _tab_buttons: Array[Button] = []

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	visible = false
	_build_ui()
	GameManager.state_changed.connect(_refresh_if_open)

func _make_style(bg: Color, border: Color = Color(1, 1, 1, 0.15), radius: int = 14) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(2)
	s.set_corner_radius_all(radius)
	s.content_margin_left = 14
	s.content_margin_right = 14
	s.content_margin_top = 10
	s.content_margin_bottom = 10
	return s

func _build_ui() -> void:
	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.03, 0.02, 0.08, 0.72)
	add_child(dim)

	_panel = PanelContainer.new()
	_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	_panel.offset_left = 60
	_panel.offset_right = -60
	_panel.offset_top = 36
	_panel.offset_bottom = -36
	_panel.add_theme_stylebox_override("panel", _make_style(Color(0.11, 0.09, 0.21, 0.97), Color(1.0, 0.72, 0.22, 0.8), 18))
	add_child(_panel)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 10)
	_panel.add_child(root)

	# Header
	var hdr := HBoxContainer.new()
	root.add_child(hdr)
	var title := Label.new()
	title.text = "TABLET JURAGAN PASAR MALAM"
	title.add_theme_font_size_override("font_size", 24)
	title.add_theme_color_override("font_color", Color(1.0, 0.88, 0.35))
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr.add_child(title)

	_money_lbl = Label.new()
	_money_lbl.add_theme_font_size_override("font_size", 22)
	_money_lbl.add_theme_color_override("font_color", Color(0.4, 1.0, 0.6))
	hdr.add_child(_money_lbl)

	var close_btn := Button.new()
	close_btn.text = " TUTUP "
	close_btn.custom_minimum_size = Vector2(110, 44)
	close_btn.add_theme_font_size_override("font_size", 18)
	close_btn.add_theme_stylebox_override("normal", _make_style(Color(0.85, 0.2, 0.25), Color(1, 0.6, 0.6), 10))
	close_btn.pressed.connect(close_tablet)
	hdr.add_child(close_btn)

	# Tab bar
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 8)
	root.add_child(tabs)
	var tab_names := ["Wahana & Stall", "Genset & Stok", "Staf & Izin", "Lokasi & Upgrade"]
	for i in range(tab_names.size()):
		var tb := Button.new()
		tb.text = tab_names[i]
		tb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tb.custom_minimum_size = Vector2(0, 44)
		tb.add_theme_font_size_override("font_size", 17)
		var idx := i
		tb.pressed.connect(func(): _select_tab(idx))
		tabs.add_child(tb)
		_tab_buttons.append(tb)

	# Scroll area
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(scroll)

	_list_box = VBoxContainer.new()
	_list_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list_box.add_theme_constant_override("separation", 8)
	scroll.add_child(_list_box)

func open_tablet() -> void:
	visible = true
	GameManager.is_paused = true
	SoundFX.play("click")
	_select_tab(_current_tab)

func close_tablet() -> void:
	visible = false
	GameManager.is_paused = false
	SoundFX.play("click")

func _refresh_if_open() -> void:
	if visible:
		_render_tab()

func _select_tab(idx: int) -> void:
	_current_tab = idx
	SoundFX.play("click")
	_render_tab()

func _render_tab() -> void:
	_money_lbl.text = "  %s  |  ★%.1f  " % [GameData.format_rp(GameManager.money), GameManager.reputation]
	for i in range(_tab_buttons.size()):
		var active := (i == _current_tab)
		var bg := Color(0.95, 0.35, 0.58) if active else Color(0.2, 0.17, 0.34)
		_tab_buttons[i].add_theme_stylebox_override("normal", _make_style(bg, Color(1, 0.85, 0.35) if active else Color(0.4, 0.4, 0.55), 10))

	for c in _list_box.get_children():
		c.queue_free()

	match _current_tab:
		0:
			_render_rides_tab()
		1:
			_render_genset_stock_tab()
		2:
			_render_staff_tab()
		3:
			_render_venue_upgrades_tab()

func _add_card(title_txt: String, sub_txt: String, btn_txt: String, enabled: bool, on_press: Callable, badge_col: Color = Color(1, 0.82, 0.3)) -> void:
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", _make_style(Color(0.16, 0.14, 0.28), Color(0.38, 0.34, 0.55), 12))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	card.add_child(row)

	var left := VBoxContainer.new()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(left)

	var t := Label.new()
	t.text = title_txt
	t.add_theme_font_size_override("font_size", 19)
	t.add_theme_color_override("font_color", badge_col)
	left.add_child(t)

	var sub := Label.new()
	sub.text = sub_txt
	sub.add_theme_font_size_override("font_size", 15)
	sub.add_theme_color_override("font_color", Color(0.86, 0.86, 0.94))
	sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	left.add_child(sub)

	var btn := Button.new()
	btn.text = btn_txt
	btn.disabled = not enabled
	btn.custom_minimum_size = Vector2(210, 50)
	btn.add_theme_font_size_override("font_size", 16)
	var bcol := Color(0.18, 0.72, 0.42) if enabled else Color(0.32, 0.32, 0.38)
	btn.add_theme_stylebox_override("normal", _make_style(bcol, Color(0.7, 1, 0.8) if enabled else Color(0.45, 0.45, 0.5), 10))
	btn.pressed.connect(on_press)
	row.add_child(btn)

	_list_box.add_child(card)

func _render_rides_tab() -> void:
	var v_info := GameManager.get_venue_info()
	var header := Label.new()
	header.text = "Slot Lahan Terpakai: %d / %d (%s)" % [GameManager.built_rides.size(), int(v_info["max_plots"]), String(v_info["name"])]
	header.add_theme_font_size_override("font_size", 16)
	header.add_theme_color_override("font_color", Color(0.65, 0.92, 1.0))
	_list_box.add_child(header)

	for ride_id in GameData.RIDE_BUILD_ORDER:
		var info: Dictionary = GameData.RIDES_CATALOG[ride_id]
		var owned := GameManager.has_ride(ride_id)
		var tier_req := int(info["tier"])
		var locked := tier_req > GameManager.venue_tier
		var cost := int(info["cost"])
		var sub := "Tier %d | Daya: %dW | Kapasitas: %d | Tiket Dasar: %s" % [
			tier_req, int(info["watt"]), int(info["capacity"]), GameData.format_rp(int(info["base_price"]))
		]
		var btn_txt := "TERPASANG" if owned else ("BUTUH LOKASI TIER %d" % tier_req if locked else "BELI %s" % GameData.format_rp(cost))
		var can_buy := (not owned) and (not locked) and GameManager.money >= cost and GameManager.get_next_free_plot_index() >= 0
		var rid: String = str(ride_id)
		_add_card(String(info["name"]), sub, btn_txt, can_buy, func(): GameManager.buy_ride(rid), info["color"])

func _render_genset_stock_tab() -> void:
	var cur_g := GameManager.get_generator_info()
	if GameManager.genset_tier < GameData.GENERATOR_TIERS.size():
		var next_g: Dictionary = GameData.GENERATOR_TIERS[GameManager.genset_tier]
		var cost := int(next_g["cost"])
		_add_card(
			"Upgrade: %s" % String(next_g["name"]),
			"Saat ini: %s (%dW) -> Naik ke %dW (hemat solar!)" % [String(cur_g["name"]), int(cur_g["max_watt"]), int(next_g["max_watt"])],
			"UPGRADE %s" % GameData.format_rp(cost),
			GameManager.money >= cost,
			func(): GameManager.upgrade_generator(),
			Color(0.35, 0.92, 1.0)
		)
	else:
		_add_card("Genset Industri Silent 25000W", "Kapasitas listrik maksimal sudah terpasang!", "MAKSIMAL", false, func(): pass)

	_add_card(
		"Pesan Antar Solar Penuh (+100% Tangki)",
		"Isi penuh tangki Genset langsung tanpa angkut jeriken. (Tangki: %d%%)" % int(GameManager.genset_fuel),
		"BELI Rp 45.000",
		GameManager.money >= 45000 and GameManager.genset_fuel < 98.0,
		func():
			if GameManager.spend_money(45000):
				GameManager.genset_fuel = 100.0
				SoundFX.play("fuel")
				GameManager.restore_power_if_ready()
				GameManager.show_toast("Solar Genset penuh 100%!", Color(0.4, 1.0, 0.6))
	)
	_add_card(
		"Sekring Cadangan (+3 pcs)",
		"Penting untuk ganti sekring meledak saat overload. (Stok: %d)" % GameManager.spare_fuses,
		"BELI Rp 35.000",
		GameManager.money >= 35000,
		func():
			if GameManager.spend_money(35000):
				GameManager.spare_fuses += 3
				SoundFX.play("buy")
				GameManager.show_toast("Stok Sekring +3!", Color(0.4, 1.0, 0.6))
	)
	_add_card(
		"Roll Tiket Grosir (+80 lembar)",
		"Stok roll tiket untuk loket wahana. (Stok: %d)" % GameManager.ticket_rolls,
		"BELI Rp 25.000",
		GameManager.money >= 25000,
		func():
			if GameManager.spend_money(25000):
				GameManager.ticket_rolls += 80
				SoundFX.play("buy")
				GameManager.show_toast("Roll Tiket +80!", Color(0.4, 1.0, 0.6))
	)
	_add_card(
		"Kopi Sachet + Gorengan Hangat",
		"Pulihkan Stamina 100% & aktifkan buff regenerasi stamina cepat 3 menit!",
		"BELI Rp 15.000",
		GameManager.money >= 15000,
		func():
			if GameManager.spend_money(15000):
				GameManager.player_stamina = 100.0
				GameManager.coffee_buff_timer = 180.0
				SoundFX.play("coin")
				GameManager.show_toast("Mantap! Kopi & Gorengan bikin stamina full!", Color(1.0, 0.85, 0.35))
	)

func _render_staff_tab() -> void:
	for sid in GameData.STAFF_CATALOG.keys():
		var info: Dictionary = GameData.STAFF_CATALOG[sid]
		var hired := GameManager.has_staff(sid)
		var cost := int(info["hire_cost"])
		var wage := int(info["daily_wage"])
		var sub := "%s | Gaji Harian: %s" % [String(info["desc"]), GameData.format_rp(wage)]
		var staff_id := String(sid)
		_add_card(
			String(info["name"]),
			sub,
			"SUDAH DIREKRUT" if hired else "REKRUT %s" % GameData.format_rp(cost),
			(not hired) and GameManager.money >= cost,
			func(): GameManager.hire_staff(staff_id),
			Color(0.45, 0.95, 0.72)
		)

	_add_card(
		"Perpanjang Surat Izin Pak RT (+5 Hari)",
		"Sisa izin saat ini: %d hari. Mencegah denda inspeksi Satpol PP!" % GameManager.permit_days_left,
		"BAYAR %s" % GameData.format_rp(75000 * GameManager.venue_tier),
		GameManager.money >= 75000 * GameManager.venue_tier,
		func(): GameManager.pay_pak_rt_permit()
	)
	_add_card(
		"Negosiasi Uang Keamanan Preman",
		"Bayar lebih murah saat Siang agar Preman tidak bikin ribut di gerbang.",
		"AMAN HARI INI" if GameManager.preman_paid_today else "BAYAR KEAMANAN",
		not GameManager.preman_paid_today,
		func(): GameManager.pay_preman_security()
	)

func _render_venue_upgrades_tab() -> void:
	if GameManager.venue_tier < GameData.VENUE_TIERS.size():
		var nv: Dictionary = GameData.VENUE_TIERS[GameManager.venue_tier]
		var cost := int(nv["unlock_cost"])
		var req_rep := float(nv["unlock_rep"])
		_add_card(
			"Ekspansi Lokasi: %s" % String(nv["name"]),
			"%s | Plot: %d | Syarat: ★%.1f (Saat ini ★%.1f)" % [String(nv["subtitle"]), int(nv["max_plots"]), req_rep, GameManager.reputation],
			"PINDAH %s" % GameData.format_rp(cost),
			GameManager.money >= cost and GameManager.reputation >= req_rep,
			func(): GameManager.upgrade_venue(),
			Color(1.0, 0.55, 0.88)
		)
	else:
		_add_card("Alun-Alun Kota / Sekaten", "Anda sudah menguasai festival pasar malam terbesar di kota!", "LOKASI MAKSIMAL", false, func(): pass)

	for uid in GameData.MC_UPGRADES.keys():
		var info: Dictionary = GameData.MC_UPGRADES[uid]
		var owned := GameManager.has_upgrade(uid)
		var cost := int(info["cost"])
		var upg_id := String(uid)
		_add_card(
			String(info["name"]),
			String(info["desc"]),
			"AKTIF" if owned else "BELI %s" % GameData.format_rp(cost),
			(not owned) and GameManager.money >= cost,
			func(): GameManager.buy_mc_upgrade(upg_id),
			Color(1.0, 0.85, 0.35)
		)
