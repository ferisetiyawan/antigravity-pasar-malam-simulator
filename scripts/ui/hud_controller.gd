class_name HUDController
extends CanvasLayer

## Full Android Landscape Touch HUD for Pasar Malam Simulator:
## - Live Top Status Strip (Clock, Phase, Cash, Reputation, Viral Clout, Watt Meter, Fuel)
## - Floating Multi-Touch Left Joystick & Right Camera Swipe Look
## - Context-Sensitive Smart Action Button + 5-Slot Tool Hotbar
## - Ride Throttle (0-150% Overclock) & Ticket Price Drawer
## - Emak-Emak Haggle Quick Popup, Event Banner, Toasts & Viral Photo Trigger

var world: CarnivalWorld

# Top HUD labels & bars
var _clock_lbl: Label
var _money_lbl: Label
var _stats_lbl: Label
var _watt_bar: ProgressBar
var _watt_lbl: Label
var _fuel_lbl: Label
var _stamina_bar: ProgressBar

# Banners & Alerts
var _event_panel: PanelContainer
var _event_lbl: Label
var _toast_lbl: Label
var _toast_timer := 0.0

# Right & Bottom Touch Controls
var _action_btn: Button
var _open_gate_btn: Button
var _photo_btn: Button
var _tool_buttons: Array[Button] = []
var _current_target: Dictionary = {}

# Virtual Joystick Visuals
var _joy_base: Panel
var _joy_knob: Panel
var _joy_center := Vector2(148, 560)
var _joy_radius := 76.0
var _joy_touch_idx := -1
var _look_touch_idx := -1

# Ride Control Drawer
var _ride_drawer: PanelContainer
var _active_ride: RideEntity = null
var _ride_title_lbl: Label
var _ride_info_lbl: Label
var _throttle_slider: HSlider
var _throttle_val_lbl: Label
var _price_lbl: Label

# Emak-Emak Haggle Popup
var _haggle_panel: PanelContainer
var _haggle_lbl: Label
var _haggle_npc: Node = null
var _haggle_base_price := 5000

# Sub-overlays
var tablet_ui: TabletJuraganUI
var ledger_ui: DailyLedgerUI
var meme_ui: MemePhotoUI

func setup(target_world: CarnivalWorld) -> void:
	world = target_world
	world.ride_panel_requested.connect(_open_ride_drawer)

func _ready() -> void:
	layer = 10
	_build_hud()
	GameManager.state_changed.connect(_refresh_hud)
	GameManager.toast_requested.connect(_show_toast)
	GameManager.event_triggered.connect(_show_event_banner)
	GameManager.haggle_requested.connect(_show_haggle_popup)
	_refresh_hud()

func _pill_style(bg: Color, border: Color = Color(1, 1, 1, 0.2), radius: int = 12) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(2)
	s.set_corner_radius_all(radius)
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

	# --- TOP STATUS BAR ---
	var top_panel := PanelContainer.new()
	top_panel.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top_panel.offset_left = 14
	top_panel.offset_right = -14
	top_panel.offset_top = 10
	top_panel.offset_bottom = 76
	top_panel.add_theme_stylebox_override("panel", _pill_style(Color(0.08, 0.06, 0.16, 0.86), Color(1.0, 0.72, 0.22, 0.6), 14))
	root.add_child(top_panel)

	var top_row := HBoxContainer.new()
	top_row.add_theme_constant_override("separation", 16)
	top_panel.add_child(top_row)

	_clock_lbl = Label.new()
	_clock_lbl.add_theme_font_size_override("font_size", 18)
	_clock_lbl.add_theme_color_override("font_color", Color(1.0, 0.9, 0.42))
	top_row.add_child(_clock_lbl)

	_money_lbl = Label.new()
	_money_lbl.add_theme_font_size_override("font_size", 20)
	_money_lbl.add_theme_color_override("font_color", Color(0.4, 1.0, 0.6))
	top_row.add_child(_money_lbl)

	_stats_lbl = Label.new()
	_stats_lbl.add_theme_font_size_override("font_size", 16)
	_stats_lbl.add_theme_color_override("font_color", Color(0.95, 0.82, 1.0))
	top_row.add_child(_stats_lbl)

	# Watt meter block
	var watt_box := VBoxContainer.new()
	watt_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_row.add_child(watt_box)

	_watt_lbl = Label.new()
	_watt_lbl.add_theme_font_size_override("font_size", 14)
	watt_box.add_child(_watt_lbl)

	_watt_bar = ProgressBar.new()
	_watt_bar.max_value = 100.0
	_watt_bar.show_percentage = false
	_watt_bar.custom_minimum_size = Vector2(150, 14)
	watt_box.add_child(_watt_bar)

	_fuel_lbl = Label.new()
	_fuel_lbl.add_theme_font_size_override("font_size", 15)
	_fuel_lbl.add_theme_color_override("font_color", Color(1.0, 0.72, 0.25))
	top_row.add_child(_fuel_lbl)

	# Quick Tablet Button on top-right
	var tab_btn := Button.new()
	tab_btn.text = "TABLET"
	tab_btn.custom_minimum_size = Vector2(108, 44)
	tab_btn.add_theme_font_size_override("font_size", 16)
	tab_btn.add_theme_stylebox_override("normal", _pill_style(Color(0.92, 0.24, 0.56), Color(1, 0.85, 0.35), 10))
	tab_btn.pressed.connect(func(): tablet_ui.open_tablet())
	top_row.add_child(tab_btn)

	# --- EVENT BANNER ---
	_event_panel = PanelContainer.new()
	_event_panel.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_event_panel.offset_left = 220
	_event_panel.offset_right = -220
	_event_panel.offset_top = 84
	_event_panel.offset_bottom = 132
	_event_panel.visible = false
	_event_panel.add_theme_stylebox_override("panel", _pill_style(Color(0.75, 0.14, 0.22, 0.92), Color(1, 0.85, 0.25), 12))
	root.add_child(_event_panel)

	_event_lbl = Label.new()
	_event_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_event_lbl.add_theme_font_size_override("font_size", 16)
	_event_lbl.add_theme_color_override("font_color", Color.WHITE)
	_event_panel.add_child(_event_lbl)

	# --- TOAST NOTIFICATION ---
	_toast_lbl = Label.new()
	_toast_lbl.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_toast_lbl.offset_left = 140
	_toast_lbl.offset_right = -140
	_toast_lbl.offset_top = 138
	_toast_lbl.offset_bottom = 176
	_toast_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast_lbl.add_theme_font_size_override("font_size", 18)
	_toast_lbl.add_theme_constant_override("outline_size", 6)
	_toast_lbl.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	_toast_lbl.visible = false
	root.add_child(_toast_lbl)

	# --- RIGHT-SIDE QUICK ACTION BUTTONS ---
	var right_col := VBoxContainer.new()
	right_col.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
	right_col.offset_left = -168
	right_col.offset_right = -16
	right_col.offset_top = -140
	right_col.offset_bottom = 140
	right_col.add_theme_constant_override("separation", 10)
	root.add_child(right_col)

	_open_gate_btn = Button.new()
	_open_gate_btn.text = "BUKA GERBANG >>"
	_open_gate_btn.custom_minimum_size = Vector2(150, 44)
	_open_gate_btn.add_theme_font_size_override("font_size", 14)
	_open_gate_btn.add_theme_stylebox_override("normal", _pill_style(Color(0.18, 0.72, 0.42), Color(0.75, 1, 0.8), 10))
	_open_gate_btn.pressed.connect(func(): GameManager.skip_to_night_opening())
	right_col.add_child(_open_gate_btn)

	var cam_btn := Button.new()
	cam_btn.text = "KAMERA 1P/3P"
	cam_btn.custom_minimum_size = Vector2(150, 40)
	cam_btn.add_theme_font_size_override("font_size", 14)
	cam_btn.add_theme_stylebox_override("normal", _pill_style(Color(0.18, 0.16, 0.34, 0.88), Color(0.55, 0.75, 1.0), 10))
	cam_btn.pressed.connect(func():
		GameManager.third_person_camera = not GameManager.third_person_camera
		SoundFX.play("click")
		GameManager.state_changed.emit()
	)
	right_col.add_child(cam_btn)

	var senter_btn := Button.new()
	senter_btn.text = "SENTER ON/OFF"
	senter_btn.custom_minimum_size = Vector2(150, 40)
	senter_btn.add_theme_font_size_override("font_size", 14)
	senter_btn.add_theme_stylebox_override("normal", _pill_style(Color(0.28, 0.25, 0.12, 0.9), Color(1.0, 0.92, 0.45), 10))
	senter_btn.pressed.connect(func():
		GameManager.flashlight_on = not GameManager.flashlight_on
		if GameManager.flashlight_on:
			GameManager.active_tool = GameData.ToolType.FLASHLIGHT
		SoundFX.play("click")
		GameManager.state_changed.emit()
	)
	right_col.add_child(senter_btn)

	_photo_btn = Button.new()
	_photo_btn.text = "FOTO KOCAK!"
	_photo_btn.custom_minimum_size = Vector2(150, 46)
	_photo_btn.add_theme_font_size_override("font_size", 15)
	_photo_btn.add_theme_stylebox_override("normal", _pill_style(Color(0.95, 0.24, 0.56), Color(1.0, 0.92, 0.35), 12))
	_photo_btn.pressed.connect(func(): meme_ui.capture_moment())
	right_col.add_child(_photo_btn)

	# --- SMART CONTEXT ACTION BUTTON (Bottom-Right Thumb) ---
	_action_btn = Button.new()
	_action_btn.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_action_btn.offset_left = -265
	_action_btn.offset_right = -18
	_action_btn.offset_top = -126
	_action_btn.offset_bottom = -22
	_action_btn.add_theme_font_size_override("font_size", 18)
	_action_btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_action_btn.add_theme_stylebox_override("normal", _pill_style(Color(0.95, 0.52, 0.12, 0.94), Color(1.0, 0.92, 0.45), 22))
	_action_btn.pressed.connect(_on_action_pressed)
	root.add_child(_action_btn)

	# --- BOTTOM CENTER TOOL HOTBAR + STAMINA ---
	var bot_box := VBoxContainer.new()
	bot_box.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	bot_box.offset_left = 300
	bot_box.offset_right = -290
	bot_box.offset_top = -98
	bot_box.offset_bottom = -12
	bot_box.add_theme_constant_override("separation", 6)
	root.add_child(bot_box)

	_stamina_bar = ProgressBar.new()
	_stamina_bar.max_value = 100.0
	_stamina_bar.show_percentage = false
	_stamina_bar.custom_minimum_size = Vector2(0, 10)
	bot_box.add_child(_stamina_bar)

	var hotbar := HBoxContainer.new()
	hotbar.add_theme_constant_override("separation", 8)
	bot_box.add_child(hotbar)

	for tool_id in range(5):
		var tinfo: Dictionary = GameData.TOOL_INFO[tool_id]
		var tb := Button.new()
		tb.text = String(tinfo["short"])
		tb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tb.custom_minimum_size = Vector2(0, 56)
		tb.add_theme_font_size_override("font_size", 15)
		var tid := tool_id
		tb.pressed.connect(func():
			GameManager.active_tool = tid
			if tid == GameData.ToolType.FLASHLIGHT:
				GameManager.flashlight_on = not GameManager.flashlight_on
			SoundFX.play("click")
			GameManager.state_changed.emit()
		)
		hotbar.add_child(tb)
		_tool_buttons.append(tb)

	# --- LEFT VIRTUAL JOYSTICK VISUAL ---
	_joy_base = Panel.new()
	_joy_base.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_joy_base.size = Vector2(_joy_radius * 2.0, _joy_radius * 2.0)
	_joy_base.add_theme_stylebox_override("panel", _pill_style(Color(1, 1, 1, 0.14), Color(1, 1, 1, 0.42), int(_joy_radius)))
	root.add_child(_joy_base)

	_joy_knob = Panel.new()
	_joy_knob.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_joy_knob.size = Vector2(64, 64)
	_joy_knob.add_theme_stylebox_override("panel", _pill_style(Color(1.0, 0.78, 0.25, 0.85), Color.WHITE, 32))
	root.add_child(_joy_knob)
	_position_joystick_idle()

	# --- RIDE THROTTLE & PRICE DRAWER ---
	_build_ride_drawer(root)

	# --- EMAK-EMAK HAGGLE POPUP ---
	_build_haggle_popup(root)

	# --- FULL-SCREEN SUB-OVERLAYS ---
	tablet_ui = TabletJuraganUI.new()
	add_child(tablet_ui)

	ledger_ui = DailyLedgerUI.new()
	add_child(ledger_ui)

	meme_ui = MemePhotoUI.new()
	add_child(meme_ui)

func _build_ride_drawer(parent: Control) -> void:
	_ride_drawer = PanelContainer.new()
	_ride_drawer.set_anchors_preset(Control.PRESET_CENTER)
	_ride_drawer.offset_left = -245
	_ride_drawer.offset_right = 245
	_ride_drawer.offset_top = -175
	_ride_drawer.offset_bottom = 175
	_ride_drawer.visible = false
	_ride_drawer.add_theme_stylebox_override("panel", _pill_style(Color(0.1, 0.08, 0.22, 0.96), Color(1.0, 0.72, 0.22), 18))
	parent.add_child(_ride_drawer)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	_ride_drawer.add_child(vb)

	_ride_title_lbl = Label.new()
	_ride_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_ride_title_lbl.add_theme_font_size_override("font_size", 22)
	_ride_title_lbl.add_theme_color_override("font_color", Color(1.0, 0.88, 0.35))
	vb.add_child(_ride_title_lbl)

	_ride_info_lbl = Label.new()
	_ride_info_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_ride_info_lbl.add_theme_font_size_override("font_size", 15)
	vb.add_child(_ride_info_lbl)

	_throttle_val_lbl = Label.new()
	_throttle_val_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_throttle_val_lbl.add_theme_font_size_override("font_size", 18)
	vb.add_child(_throttle_val_lbl)

	_throttle_slider = HSlider.new()
	_throttle_slider.min_value = 0.0
	_throttle_slider.max_value = 1.5
	_throttle_slider.step = 0.05
	_throttle_slider.custom_minimum_size = Vector2(0, 36)
	_throttle_slider.value_changed.connect(func(v: float):
		if is_instance_valid(_active_ride):
			_active_ride.set_throttle(v)
			_update_ride_drawer_text()
	)
	vb.add_child(_throttle_slider)

	# Ticket price adjust row
	var prow := HBoxContainer.new()
	prow.add_theme_constant_override("separation", 10)
	vb.add_child(prow)

	var minus_btn := Button.new()
	minus_btn.text = " - Rp 2.000 "
	minus_btn.custom_minimum_size = Vector2(120, 44)
	minus_btn.pressed.connect(func():
		if is_instance_valid(_active_ride):
			_active_ride.set_ticket_price(_active_ride.ticket_price - 2000)
			SoundFX.play("click")
			_update_ride_drawer_text()
	)
	prow.add_child(minus_btn)

	_price_lbl = Label.new()
	_price_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_price_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_price_lbl.add_theme_font_size_override("font_size", 18)
	prow.add_child(_price_lbl)

	var plus_btn := Button.new()
	plus_btn.text = " + Rp 2.000 "
	plus_btn.custom_minimum_size = Vector2(120, 44)
	plus_btn.pressed.connect(func():
		if is_instance_valid(_active_ride):
			_active_ride.set_ticket_price(_active_ride.ticket_price + 2000)
			SoundFX.play("click")
			_update_ride_drawer_text()
	)
	prow.add_child(plus_btn)

	# Bottom actions: Repair & Close
	var brow := HBoxContainer.new()
	brow.add_theme_constant_override("separation", 10)
	vb.add_child(brow)

	var rep_btn := Button.new()
	rep_btn.text = "SERVIS (KUNCI INGGRIS)"
	rep_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rep_btn.custom_minimum_size = Vector2(0, 48)
	rep_btn.add_theme_stylebox_override("normal", _pill_style(Color(0.2, 0.74, 0.42), Color(0.7, 1, 0.8), 10))
	rep_btn.pressed.connect(func():
		if is_instance_valid(_active_ride):
			_active_ride.repair_ride()
			_update_ride_drawer_text()
	)
	brow.add_child(rep_btn)

	var cls_btn := Button.new()
	cls_btn.text = "TUTUP"
	cls_btn.custom_minimum_size = Vector2(110, 48)
	cls_btn.add_theme_stylebox_override("normal", _pill_style(Color(0.8, 0.22, 0.26), Color(1, 0.65, 0.65), 10))
	cls_btn.pressed.connect(func():
		_ride_drawer.visible = false
		_active_ride = null
	)
	brow.add_child(cls_btn)

func _build_haggle_popup(parent: Control) -> void:
	_haggle_panel = PanelContainer.new()
	_haggle_panel.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_haggle_panel.offset_left = -220
	_haggle_panel.offset_right = 220
	_haggle_panel.offset_top = 178
	_haggle_panel.offset_bottom = 290
	_haggle_panel.visible = false
	_haggle_panel.add_theme_stylebox_override("panel", _pill_style(Color(0.28, 0.08, 0.26, 0.96), Color(1.0, 0.45, 0.8), 14))
	parent.add_child(_haggle_panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	_haggle_panel.add_child(vb)

	_haggle_lbl = Label.new()
	_haggle_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_haggle_lbl.add_theme_font_size_override("font_size", 15)
	vb.add_child(_haggle_lbl)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	vb.add_child(row)

	var acc := Button.new()
	acc.text = "KASIH DISKON 25%"
	acc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	acc.custom_minimum_size = Vector2(0, 40)
	acc.pressed.connect(func():
		var disc := int(_haggle_base_price * 0.75)
		GameManager.add_income(disc, "ticket_income")
		GameManager.adjust_reputation(0.05)
		SoundFX.play("coin")
		GameManager.show_toast("Emak-emak senang dapat diskon (%s)!" % GameData.format_rp(disc), Color(0.5, 1.0, 0.7))
		_haggle_panel.visible = false
	)
	row.add_child(acc)

	var ref := Button.new()
	ref.text = "TOLAK (HARGA PAS)"
	ref.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ref.custom_minimum_size = Vector2(0, 40)
	ref.pressed.connect(func():
		GameManager.adjust_reputation(-0.04)
		SoundFX.play("bonk")
		GameManager.show_toast("Emak-emak ngomel & pergi!", Color(1.0, 0.45, 0.4))
		_haggle_panel.visible = false
	)
	row.add_child(ref)

func _show_haggle_popup(npc_node: Node, base_price: int) -> void:
	if _haggle_panel.visible:
		return
	_haggle_npc = npc_node
	_haggle_base_price = base_price
	_haggle_lbl.text = "EMAK-EMAK NAWAR: \"Bang kurangin dong dari %s!\"" % GameData.format_rp(base_price)
	_haggle_panel.visible = true

func _open_ride_drawer(ride: RideEntity) -> void:
	_active_ride = ride
	_throttle_slider.set_value_no_signal(ride.throttle)
	_update_ride_drawer_text()
	_ride_drawer.visible = true
	SoundFX.play("click")

func _update_ride_drawer_text() -> void:
	if not is_instance_valid(_active_ride):
		return
	var r := _active_ride
	_ride_title_lbl.text = String(r.info["name"]).to_upper()
	_ride_info_lbl.text = "Kondisi: %d%% | Daya: %dW | Penumpang: %d/%d" % [
		int(r.durability), r.get_current_watt_draw(), r.riders_onboard.size(), int(r.info["capacity"])
	]
	var pct := int(r.throttle * 100)
	var zone := "MATI (OFF)"
	var zcol := Color(0.75, 0.75, 0.8)
	if pct > 105:
		zone = "OVERCLOCK %d%%!! (BAHAYA RAGDOLL!)" % pct
		zcol = Color(1.0, 0.25, 0.22)
	elif pct > 75:
		zone = "ZONA SERU %d%%" % pct
		zcol = Color(1.0, 0.85, 0.25)
	elif pct > 5:
		zone = "AMAN %d%%" % pct
		zcol = Color(0.4, 1.0, 0.58)
	_throttle_val_lbl.text = "TUAS KECEPATAN: " + zone
	_throttle_val_lbl.add_theme_color_override("font_color", zcol)
	_price_lbl.text = "Tiket: " + GameData.format_rp(r.ticket_price)

func _position_joystick_idle() -> void:
	var vp := get_viewport().get_visible_rect().size
	_joy_center = Vector2(124.0, vp.y - 124.0)
	_joy_base.position = _joy_center - Vector2(_joy_radius, _joy_radius)
	_joy_knob.position = _joy_center - Vector2(32, 32)

func _unhandled_input(event: InputEvent) -> void:
	if GameManager.is_paused or not is_instance_valid(world):
		return
	var vp := get_viewport().get_visible_rect().size

	if event is InputEventScreenTouch:
		var e := event as InputEventScreenTouch
		if e.pressed:
			if e.position.x < vp.x * 0.42 and e.position.y > vp.y * 0.30 and _joy_touch_idx == -1:
				_joy_touch_idx = e.index
				_joy_center = e.position
				_joy_base.position = _joy_center - Vector2(_joy_radius, _joy_radius)
				_update_joystick(e.position)
			elif e.position.x >= vp.x * 0.42 and _look_touch_idx == -1:
				_look_touch_idx = e.index
		else:
			if e.index == _joy_touch_idx:
				_joy_touch_idx = -1
				world.player.move_input = Vector2.ZERO
				_position_joystick_idle()
			elif e.index == _look_touch_idx:
				_look_touch_idx = -1

	elif event is InputEventScreenDrag:
		var d := event as InputEventScreenDrag
		if d.index == _joy_touch_idx:
			_update_joystick(d.position)
		elif d.index == _look_touch_idx:
			world.player.apply_look(d.relative)

	elif event is InputEventMouseMotion and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
		world.player.apply_look((event as InputEventMouseMotion).relative)

	elif event.is_action_pressed("interact"):
		_on_action_pressed()

func _update_joystick(pos: Vector2) -> void:
	var delta := pos - _joy_center
	var dist := delta.length()
	if dist > _joy_radius:
		delta = delta.normalized() * _joy_radius
	_joy_knob.position = _joy_center + delta - Vector2(32, 32)
	var norm := delta / _joy_radius
	world.player.move_input = Vector2(norm.x, -norm.y)

func _on_action_pressed() -> void:
	if not is_instance_valid(world):
		return
	if not _current_target.is_empty():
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
	_clock_lbl.text = "Hari %d | %s | %s" % [GameManager.day_number, GameManager.get_formatted_clock(), GameManager.get_phase_label()]
	_money_lbl.text = GameData.format_rp(GameManager.money)
	_stats_lbl.text = "★%.1f  |  Viral: %d  |  Hype: %d%%" % [GameManager.reputation, GameManager.viral_clout, int(GameManager.night_hype)]
	_open_gate_btn.visible = (GameManager.current_phase == GameManager.Phase.DAYTIME)

	var max_w := int(GameManager.get_generator_info()["max_watt"])
	var pct := clampf(float(GameManager.current_watt_load) / float(max(1, max_w)) * 100.0, 0.0, 100.0)
	_watt_bar.value = pct
	if GameManager.is_blackout:
		_watt_lbl.text = "MATI LAMPU TOTAL!!"
		_watt_lbl.add_theme_color_override("font_color", Color(1.0, 0.25, 0.22))
	else:
		_watt_lbl.text = "Watt: %d / %dW" % [GameManager.current_watt_load, max_w]
		var wcol := Color(1.0, 0.3, 0.25) if pct > 90.0 else (Color(1.0, 0.85, 0.28) if pct > 70.0 else Color(0.45, 1.0, 0.6))
		_watt_lbl.add_theme_color_override("font_color", wcol)

	var carry_txt := " (+%d%%)" % int(GameManager.carried_fuel_liters) if GameManager.carried_fuel_liters > 0.5 else ""
	_fuel_lbl.text = "Solar: %d%%%s | Tiket: %d" % [int(GameManager.genset_fuel), carry_txt, GameManager.ticket_rolls]
	_stamina_bar.value = GameManager.player_stamina

	for i in range(_tool_buttons.size()):
		var active := (i == GameManager.active_tool)
		var col: Color = GameData.TOOL_INFO[i]["color"]
		var bg := col.darkened(0.25) if active else Color(0.14, 0.12, 0.24, 0.88)
		_tool_buttons[i].add_theme_stylebox_override("normal", _pill_style(bg, Color.WHITE if active else Color(0.45, 0.45, 0.6), 10))

func _process(delta: float) -> void:
	_refresh_hud()

	if _toast_timer > 0.0:
		_toast_timer -= delta
		if _toast_timer <= 0.0:
			_toast_lbl.visible = false

	if GameManager.active_event_timer <= 0.0:
		_event_panel.visible = false

	# Pulse viral camera button when a funny ragdoll just occurred!
	if GameManager.viral_window_timer > 0.0:
		var pulse := 1.0 + sin(Time.get_ticks_msec() * 0.014) * 0.08
		_photo_btn.scale = Vector2(pulse, pulse)
		_photo_btn.text = "FOTO KOCAK! ★"
	else:
		_photo_btn.scale = Vector2.ONE
		_photo_btn.text = "FOTO KOCAK"

	# Update live context action button from 3D proximity
	if is_instance_valid(world) and not GameManager.is_paused:
		_current_target = world.find_nearest_interactable()
		if _current_target.is_empty():
			_action_btn.text = "DEKATI OBJEK"
			_action_btn.modulate = Color(1, 1, 1, 0.42)
		else:
			_action_btn.text = String(_current_target["prompt"]).to_upper()
			_action_btn.modulate = Color(1, 1, 1, 1.0)

	if _ride_drawer.visible and is_instance_valid(_active_ride):
		_update_ride_drawer_text()
