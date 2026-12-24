class_name HUDController
extends CanvasLayer

## Cozy Warung-Life-style Android Touch HUD for 2D Pasar Malam Simulator:
## Warm Indonesian carnival colors, chunky Left/Right/Jump touch buttons,
## Context Action Button, 5-Tool Hotbar, Live Watt/Fuel/Clock Strip,
## Ride Overclock Throttle Drawer (0-150%), Emak-Emak Haggle Popup & HP Juragan!

var world: CarnivalWorld2D

var _clock_lbl: Label
var _money_lbl: Label
var _stats_lbl: Label
var _watt_bar: ProgressBar
var _watt_lbl: Label
var _fuel_lbl: Label

var _event_panel: PanelContainer
var _event_lbl: Label
var _toast_lbl: Label
var _toast_timer := 0.0

var _action_btn: Button
var _open_gate_btn: Button
var _photo_btn: Button
var _tool_buttons: Array[Button] = []
var _current_target: Dictionary = {}

# Ride Throttle & Price Console Drawer
var _ride_drawer: PanelContainer
var _active_ride: Ride2D = null
var _ride_title_lbl: Label
var _ride_info_lbl: Label
var _throttle_slider: HSlider
var _throttle_val_lbl: Label
var _price_lbl: Label

# Emak-Emak Haggle Popup
var _haggle_panel: PanelContainer
var _haggle_lbl: Label
var _haggle_base_price := 5000

var tablet_ui: TabletJuraganUI
var ledger_ui: DailyLedgerUI
var meme_ui: MemePhotoUI

func setup(target_world: CarnivalWorld2D) -> void:
	world = target_world
	world.ride_panel_requested.connect(_open_ride_drawer)
	if tablet_ui:
		tablet_ui.fast_travel_requested.connect(func(tx: float):
			if is_instance_valid(world):
				world.teleport_player(tx)
		)

func _ready() -> void:
	layer = 10
	_build_hud()
	GameManager.state_changed.connect(_refresh_hud)
	GameManager.toast_requested.connect(_show_toast)
	GameManager.event_triggered.connect(_show_event_banner)
	GameManager.haggle_requested.connect(_show_haggle_popup)
	_refresh_hud()

func _pill(bg: Color, border: Color = Color(1.0, 0.85, 0.4, 0.7), rad: int = 14) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(2)
	s.set_corner_radius_all(rad)
	s.content_margin_left = 12
	s.content_margin_right = 12
	s.content_margin_top = 6
	s.content_margin_bottom = 6
	return s

func _build_hud() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	# --- WARM COZY TOP BAR ---
	var top := PanelContainer.new()
	top.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top.offset_left = 12
	top.offset_right = -12
	top.offset_top = 8
	top.offset_bottom = 72
	top.add_theme_stylebox_override("panel", _pill(Color(0.16, 0.11, 0.09, 0.92), Color(1.0, 0.8, 0.32), 16))
	root.add_child(top)

	var trow := HBoxContainer.new()
	trow.add_theme_constant_override("separation", 14)
	top.add_child(trow)

	_clock_lbl = Label.new()
	_clock_lbl.add_theme_font_size_override("font_size", 17)
	_clock_lbl.add_theme_color_override("font_color", Color(1.0, 0.92, 0.45))
	trow.add_child(_clock_lbl)

	_money_lbl = Label.new()
	_money_lbl.add_theme_font_size_override("font_size", 19)
	_money_lbl.add_theme_color_override("font_color", Color(0.45, 1.0, 0.62))
	trow.add_child(_money_lbl)

	_stats_lbl = Label.new()
	_stats_lbl.add_theme_font_size_override("font_size", 15)
	_stats_lbl.add_theme_color_override("font_color", Color(1.0, 0.92, 0.82))
	trow.add_child(_stats_lbl)

	var wbox := VBoxContainer.new()
	wbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	trow.add_child(wbox)

	_watt_lbl = Label.new()
	_watt_lbl.add_theme_font_size_override("font_size", 13)
	wbox.add_child(_watt_lbl)

	_watt_bar = ProgressBar.new()
	_watt_bar.max_value = 100.0
	_watt_bar.show_percentage = false
	_watt_bar.custom_minimum_size = Vector2(130, 12)
	wbox.add_child(_watt_bar)

	_fuel_lbl = Label.new()
	_fuel_lbl.add_theme_font_size_override("font_size", 14)
	_fuel_lbl.add_theme_color_override("font_color", Color(1.0, 0.78, 0.3))
	trow.add_child(_fuel_lbl)

	var hp_btn := Button.new()
	hp_btn.text = "HP JURAGAN"
	hp_btn.custom_minimum_size = Vector2(132, 44)
	hp_btn.add_theme_font_size_override("font_size", 15)
	hp_btn.add_theme_stylebox_override("normal", _pill(Color(0.16, 0.68, 0.42), Color(0.85, 1.0, 0.85), 12))
	hp_btn.pressed.connect(func(): tablet_ui.open_tablet())
	trow.add_child(hp_btn)

	# --- EVENT BANNER ---
	_event_panel = PanelContainer.new()
	_event_panel.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_event_panel.offset_left = 200
	_event_panel.offset_right = -200
	_event_panel.offset_top = 80
	_event_panel.offset_bottom = 124
	_event_panel.visible = false
	_event_panel.add_theme_stylebox_override("panel", _pill(Color(0.82, 0.2, 0.2, 0.94), Color(1.0, 0.88, 0.35), 14))
	root.add_child(_event_panel)

	_event_lbl = Label.new()
	_event_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_event_lbl.add_theme_font_size_override("font_size", 15)
	_event_lbl.add_theme_color_override("font_color", Color.WHITE)
	_event_panel.add_child(_event_lbl)

	# --- TOAST BANNER ---
	_toast_lbl = Label.new()
	_toast_lbl.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_toast_lbl.offset_left = 120
	_toast_lbl.offset_right = -120
	_toast_lbl.offset_top = 130
	_toast_lbl.offset_bottom = 168
	_toast_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast_lbl.add_theme_font_size_override("font_size", 18)
	_toast_lbl.add_theme_constant_override("outline_size", 6)
	_toast_lbl.add_theme_color_override("font_outline_color", Color(0.12, 0.06, 0.04, 0.95))
	_toast_lbl.visible = false
	root.add_child(_toast_lbl)

	# --- RIGHT-SIDE UTILITY BUTTONS ---
	var rcol := VBoxContainer.new()
	rcol.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	rcol.offset_left = -168
	rcol.offset_right = -14
	rcol.offset_top = 84
	rcol.offset_bottom = 260
	rcol.add_theme_constant_override("separation", 8)
	root.add_child(rcol)

	_open_gate_btn = Button.new()
	_open_gate_btn.text = "BUKA GERBANG >>"
	_open_gate_btn.custom_minimum_size = Vector2(152, 44)
	_open_gate_btn.add_theme_font_size_override("font_size", 14)
	_open_gate_btn.add_theme_stylebox_override("normal", _pill(Color(0.18, 0.72, 0.42), Color(0.8, 1.0, 0.82), 12))
	_open_gate_btn.pressed.connect(func(): GameManager.skip_to_night_opening())
	rcol.add_child(_open_gate_btn)

	var senter_btn := Button.new()
	senter_btn.text = "SENTER ON/OFF"
	senter_btn.custom_minimum_size = Vector2(152, 42)
	senter_btn.add_theme_font_size_override("font_size", 14)
	senter_btn.add_theme_stylebox_override("normal", _pill(Color(0.45, 0.34, 0.14, 0.94), Color(1.0, 0.92, 0.45), 12))
	senter_btn.pressed.connect(func():
		GameManager.flashlight_on = not GameManager.flashlight_on
		if GameManager.flashlight_on:
			GameManager.active_tool = GameData.ToolType.FLASHLIGHT
		SoundFX.play("click")
		GameManager.state_changed.emit()
	)
	rcol.add_child(senter_btn)

	_photo_btn = Button.new()
	_photo_btn.text = "FOTO KOCAK"
	_photo_btn.custom_minimum_size = Vector2(152, 44)
	_photo_btn.add_theme_font_size_override("font_size", 14)
	_photo_btn.add_theme_stylebox_override("normal", _pill(Color(0.92, 0.26, 0.54), Color(1.0, 0.92, 0.4), 12))
	_photo_btn.pressed.connect(func(): meme_ui.capture_moment())
	rcol.add_child(_photo_btn)

	# --- BOTTOM-LEFT WARUNG-STYLE WALK & JUMP BUTTONS ---
	var lrow := HBoxContainer.new()
	lrow.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	lrow.offset_left = 18
	lrow.offset_right = 336
	lrow.offset_top = -98
	lrow.offset_bottom = -16
	lrow.add_theme_constant_override("separation", 10)
	root.add_child(lrow)

	var btn_l := Button.new()
	btn_l.text = "◀ KIRI"
	btn_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_l.add_theme_font_size_override("font_size", 18)
	btn_l.add_theme_stylebox_override("normal", _pill(Color(0.22, 0.16, 0.12, 0.92), Color(1.0, 0.84, 0.4), 16))
	btn_l.button_down.connect(func():
		if is_instance_valid(world): world.move_dir = -1.0
	)
	btn_l.button_up.connect(func():
		if is_instance_valid(world) and world.move_dir < 0.0: world.move_dir = 0.0
	)
	lrow.add_child(btn_l)

	var btn_r := Button.new()
	btn_r.text = "KANAN ▶"
	btn_r.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_r.add_theme_font_size_override("font_size", 18)
	btn_r.add_theme_stylebox_override("normal", _pill(Color(0.22, 0.16, 0.12, 0.92), Color(1.0, 0.84, 0.4), 16))
	btn_r.button_down.connect(func():
		if is_instance_valid(world): world.move_dir = 1.0
	)
	btn_r.button_up.connect(func():
		if is_instance_valid(world) and world.move_dir > 0.0: world.move_dir = 0.0
	)
	lrow.add_child(btn_r)

	var btn_j := Button.new()
	btn_j.text = "▲"
	btn_j.custom_minimum_size = Vector2(68, 0)
	btn_j.add_theme_font_size_override("font_size", 22)
	btn_j.add_theme_stylebox_override("normal", _pill(Color(0.2, 0.52, 0.82, 0.92), Color(0.8, 0.95, 1.0), 16))
	btn_j.pressed.connect(func():
		if is_instance_valid(world): world.jump_player()
	)
	lrow.add_child(btn_j)

	# --- BOTTOM-CENTER 5-TOOL HOTBAR ---
	var hotbar := HBoxContainer.new()
	hotbar.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	hotbar.offset_left = 354
	hotbar.offset_right = -278
	hotbar.offset_top = -80
	hotbar.offset_bottom = -16
	hotbar.add_theme_constant_override("separation", 8)
	root.add_child(hotbar)

	for tid in range(5):
		var tinfo: Dictionary = GameData.TOOL_INFO[tid]
		var tb := Button.new()
		tb.text = String(tinfo["short"])
		tb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tb.add_theme_font_size_override("font_size", 14)
		var tool_idx := tid
		tb.pressed.connect(func():
			GameManager.active_tool = tool_idx
			if tool_idx == GameData.ToolType.FLASHLIGHT:
				GameManager.flashlight_on = not GameManager.flashlight_on
			SoundFX.play("click")
			GameManager.state_changed.emit()
		)
		hotbar.add_child(tb)
		_tool_buttons.append(tb)

	# --- BOTTOM-RIGHT SMART ACTION BUTTON ---
	_action_btn = Button.new()
	_action_btn.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_action_btn.offset_left = -260
	_action_btn.offset_right = -16
	_action_btn.offset_top = -104
	_action_btn.offset_bottom = -16
	_action_btn.add_theme_font_size_override("font_size", 16)
	_action_btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_action_btn.add_theme_stylebox_override("normal", _pill(Color(0.92, 0.46, 0.12, 0.96), Color(1.0, 0.94, 0.48), 20))
	_action_btn.pressed.connect(_on_action_pressed)
	root.add_child(_action_btn)

	_build_ride_drawer(root)
	_build_haggle_popup(root)

	tablet_ui = TabletJuraganUI.new()
	add_child(tablet_ui)

	ledger_ui = DailyLedgerUI.new()
	add_child(ledger_ui)

	meme_ui = MemePhotoUI.new()
	add_child(meme_ui)

func _build_ride_drawer(parent: Control) -> void:
	_ride_drawer = PanelContainer.new()
	_ride_drawer.set_anchors_preset(Control.PRESET_CENTER)
	_ride_drawer.offset_left = -250
	_ride_drawer.offset_right = 250
	_ride_drawer.offset_top = -180
	_ride_drawer.offset_bottom = 180
	_ride_drawer.visible = false
	_ride_drawer.add_theme_stylebox_override("panel", _pill(Color(0.98, 0.95, 0.88, 0.98), Color(0.55, 0.32, 0.14), 20))
	parent.add_child(_ride_drawer)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	_ride_drawer.add_child(vb)

	_ride_title_lbl = Label.new()
	_ride_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_ride_title_lbl.add_theme_font_size_override("font_size", 22)
	_ride_title_lbl.add_theme_color_override("font_color", Color(0.42, 0.2, 0.08))
	vb.add_child(_ride_title_lbl)

	_ride_info_lbl = Label.new()
	_ride_info_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_ride_info_lbl.add_theme_font_size_override("font_size", 15)
	_ride_info_lbl.add_theme_color_override("font_color", Color(0.24, 0.2, 0.18))
	vb.add_child(_ride_info_lbl)

	_throttle_val_lbl = Label.new()
	_throttle_val_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_throttle_val_lbl.add_theme_font_size_override("font_size", 17)
	vb.add_child(_throttle_val_lbl)

	_throttle_slider = HSlider.new()
	_throttle_slider.min_value = 0.0
	_throttle_slider.max_value = 1.5
	_throttle_slider.step = 0.05
	_throttle_slider.custom_minimum_size = Vector2(0, 36)
	_throttle_slider.value_changed.connect(func(v: float):
		if _active_ride != null:
			_active_ride.set_throttle(v)
			_update_ride_drawer_text()
	)
	vb.add_child(_throttle_slider)

	var prow := HBoxContainer.new()
	prow.add_theme_constant_override("separation", 10)
	vb.add_child(prow)

	var minus_btn := Button.new()
	minus_btn.text = " - Rp 2.000 "
	minus_btn.custom_minimum_size = Vector2(120, 44)
	minus_btn.pressed.connect(func():
		if _active_ride != null:
			_active_ride.set_ticket_price(_active_ride.ticket_price - 2000)
			SoundFX.play("click")
			_update_ride_drawer_text()
	)
	prow.add_child(minus_btn)

	_price_lbl = Label.new()
	_price_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_price_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_price_lbl.add_theme_font_size_override("font_size", 18)
	_price_lbl.add_theme_color_override("font_color", Color(0.14, 0.48, 0.24))
	prow.add_child(_price_lbl)

	var plus_btn := Button.new()
	plus_btn.text = " + Rp 2.000 "
	plus_btn.custom_minimum_size = Vector2(120, 44)
	plus_btn.pressed.connect(func():
		if _active_ride != null:
			_active_ride.set_ticket_price(_active_ride.ticket_price + 2000)
			SoundFX.play("click")
			_update_ride_drawer_text()
	)
	prow.add_child(plus_btn)

	var brow := HBoxContainer.new()
	brow.add_theme_constant_override("separation", 10)
	vb.add_child(brow)

	var rep_btn := Button.new()
	rep_btn.text = "SERVIS (KUNCI INGGRIS)"
	rep_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rep_btn.custom_minimum_size = Vector2(0, 48)
	rep_btn.add_theme_stylebox_override("normal", _pill(Color(0.18, 0.72, 0.42), Color(0.8, 1, 0.85), 12))
	rep_btn.pressed.connect(func():
		if _active_ride != null:
			_active_ride.repair_ride()
			_update_ride_drawer_text()
	)
	brow.add_child(rep_btn)

	var cls_btn := Button.new()
	cls_btn.text = "TUTUP"
	cls_btn.custom_minimum_size = Vector2(110, 48)
	cls_btn.add_theme_stylebox_override("normal", _pill(Color(0.82, 0.24, 0.22), Color(1, 0.75, 0.7), 12))
	cls_btn.pressed.connect(func():
		_ride_drawer.visible = false
		_active_ride = null
	)
	brow.add_child(cls_btn)

func _build_haggle_popup(parent: Control) -> void:
	_haggle_panel = PanelContainer.new()
	_haggle_panel.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_haggle_panel.offset_left = -225
	_haggle_panel.offset_right = 225
	_haggle_panel.offset_top = 172
	_haggle_panel.offset_bottom = 282
	_haggle_panel.visible = false
	_haggle_panel.add_theme_stylebox_override("panel", _pill(Color(1.0, 0.96, 0.92, 0.97), Color(0.88, 0.28, 0.56), 16))
	parent.add_child(_haggle_panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	_haggle_panel.add_child(vb)

	_haggle_lbl = Label.new()
	_haggle_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_haggle_lbl.add_theme_font_size_override("font_size", 15)
	_haggle_lbl.add_theme_color_override("font_color", Color(0.32, 0.12, 0.2))
	vb.add_child(_haggle_lbl)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	vb.add_child(row)

	var acc := Button.new()
	acc.text = "KASIH DISKON 25%"
	acc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	acc.custom_minimum_size = Vector2(0, 40)
	acc.add_theme_stylebox_override("normal", _pill(Color(0.18, 0.68, 0.42), Color(0.8, 1, 0.85), 10))
	acc.pressed.connect(func():
		var disc := int(_haggle_base_price * 0.75)
		GameManager.add_income(disc, "ticket_income")
		GameManager.adjust_reputation(0.05)
		SoundFX.play("coin")
		GameManager.show_toast("Emak-emak senang dapat diskon (%s)!" % GameData.format_rp(disc), Color(0.45, 1.0, 0.65))
		_haggle_panel.visible = false
	)
	row.add_child(acc)

	var ref := Button.new()
	ref.text = "TOLAK (HARGA PAS)"
	ref.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ref.custom_minimum_size = Vector2(0, 40)
	ref.add_theme_stylebox_override("normal", _pill(Color(0.8, 0.26, 0.22), Color(1, 0.75, 0.7), 10))
	ref.pressed.connect(func():
		GameManager.adjust_reputation(-0.04)
		SoundFX.play("bonk")
		GameManager.show_toast("Emak-emak ngomel & pergi!", Color(1.0, 0.48, 0.38))
		_haggle_panel.visible = false
	)
	row.add_child(ref)

func _show_haggle_popup(_npc_node: Node, base_price: int) -> void:
	if _haggle_panel.visible:
		return
	_haggle_base_price = base_price
	_haggle_lbl.text = "EMAK-EMAK NAWAR: \"Bang kurangin dong dari %s!\"" % GameData.format_rp(base_price)
	_haggle_panel.visible = true

func _open_ride_drawer(ride: Ride2D) -> void:
	_active_ride = ride
	_throttle_slider.set_value_no_signal(ride.throttle)
	_update_ride_drawer_text()
	_ride_drawer.visible = true
	SoundFX.play("click")

func _update_ride_drawer_text() -> void:
	if _active_ride == null:
		return
	var r := _active_ride
	_ride_title_lbl.text = String(r.info["name"]).to_upper()
	_ride_info_lbl.text = "Kondisi: %d%% | Daya: %dW | Penumpang: %d/%d" % [
		int(r.durability), r.get_current_watt_draw(), r.riders_onboard.size(), int(r.info["capacity"])
	]
	var pct := int(r.throttle * 100)
	var zone := "MATI (OFF)"
	var zcol := Color(0.45, 0.45, 0.5)
	if pct > 105:
		zone = "OVERCLOCK %d%%!! (BAHAYA RAGDOLL!)" % pct
		zcol = Color(0.88, 0.14, 0.14)
	elif pct > 75:
		zone = "ZONA SERU %d%%" % pct
		zcol = Color(0.78, 0.48, 0.06)
	elif pct > 5:
		zone = "AMAN %d%%" % pct
		zcol = Color(0.14, 0.62, 0.28)
	_throttle_val_lbl.text = "TUAS KECEPATAN: " + zone
	_throttle_val_lbl.add_theme_color_override("font_color", zcol)
	_price_lbl.text = "Tiket: " + GameData.format_rp(r.ticket_price)

func _unhandled_input(event: InputEvent) -> void:
	if GameManager.is_paused:
		return
	if event.is_action_pressed("interact"):
		_on_action_pressed()

func _on_action_pressed() -> void:
	if is_instance_valid(world) and not _current_target.is_empty():
		world.execute_interaction(_current_target)

func _show_toast(msg: String, color: Color) -> void:
	_toast_lbl.text = msg
	_toast_lbl.add_theme_color_override("font_color", color)
	_toast_lbl.visible = true
	_toast_timer = 3.6

func _show_event_banner(ev: Dictionary) -> void:
	_event_lbl.text = "EVENT: %s — %s" % [String(ev.get("title", "")), String(ev.get("desc", ""))]
	_event_panel.visible = true

func _refresh_hud() -> void:
	_clock_lbl.text = "H-%d | %s | %s" % [GameManager.day_number, GameManager.get_formatted_clock(), GameManager.get_phase_label()]
	_money_lbl.text = GameData.format_rp(GameManager.money)
	_stats_lbl.text = "★%.1f | Viral %d | Hype %d%%" % [GameManager.reputation, GameManager.viral_clout, int(GameManager.night_hype)]
	_open_gate_btn.visible = (GameManager.current_phase == GameManager.Phase.DAYTIME)

	var max_w := int(GameManager.get_generator_info()["max_watt"])
	var pct := clampf(float(GameManager.current_watt_load) / float(max(1, max_w)) * 100.0, 0.0, 100.0)
	_watt_bar.value = pct
	if GameManager.is_blackout:
		_watt_lbl.text = "MATI LAMPU TOTAL!!"
		_watt_lbl.add_theme_color_override("font_color", Color(1.0, 0.3, 0.25))
	else:
		_watt_lbl.text = "Watt: %d / %dW" % [GameManager.current_watt_load, max_w]
		var wcol := Color(1.0, 0.35, 0.28) if pct > 90.0 else (Color(1.0, 0.86, 0.3) if pct > 70.0 else Color(0.5, 1.0, 0.65))
		_watt_lbl.add_theme_color_override("font_color", wcol)

	var carry := " (+%d%%)" % int(GameManager.carried_fuel_liters) if GameManager.carried_fuel_liters > 0.5 else ""
	_fuel_lbl.text = "Solar %d%%%s | Tiket %d" % [int(GameManager.genset_fuel), carry, GameManager.ticket_rolls]

	for i in range(_tool_buttons.size()):
		var act := (i == GameManager.active_tool)
		var col: Color = GameData.TOOL_INFO[i]["color"]
		var bg := col.darkened(0.22) if act else Color(0.2, 0.14, 0.11, 0.9)
		_tool_buttons[i].add_theme_stylebox_override("normal", _pill(bg, Color.WHITE if act else Color(0.7, 0.56, 0.38), 12))

func _process(delta: float) -> void:
	_refresh_hud()
	if _toast_timer > 0.0:
		_toast_timer -= delta
		if _toast_timer <= 0.0:
			_toast_lbl.visible = false
	if GameManager.active_event_timer <= 0.0:
		_event_panel.visible = false

	if GameManager.viral_window_timer > 0.0:
		var pulse := 1.0 + sin(Time.get_ticks_msec() * 0.014) * 0.08
		_photo_btn.scale = Vector2(pulse, pulse)
		_photo_btn.text = "FOTO KOCAK! ★"
	else:
		_photo_btn.scale = Vector2.ONE
		_photo_btn.text = "FOTO KOCAK"

	if is_instance_valid(world) and not GameManager.is_paused:
		_current_target = world.find_nearest_interactable()
		if _current_target.is_empty():
			_action_btn.text = "DEKATI WAHANA / ALAT"
			_action_btn.modulate = Color(1, 1, 1, 0.45)
		else:
			_action_btn.text = String(_current_target["prompt"]).to_upper()
			_action_btn.modulate = Color.WHITE

	if _ride_drawer.visible and _active_ride != null:
		_update_ride_drawer_text()
