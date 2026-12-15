extends Control

const SoundFX = preload("res://script/sound_fx.gd")
const ScoreManager = preload("res://script/score_manager.gd")

const TEX_POPUP_PANEL: Texture2D = preload("res://assets/env/HUD/Popup_Settings.png")
const TEX_TOMBOL_POPUP: Texture2D = preload("res://assets/env/HUD/tombol_popup.png")
const TEX_PREVIEW_DESA: Texture2D = preload("res://assets/latar/desa bersihh.jpeg")
const TEX_PREVIEW_KOTA: Texture2D = preload("res://assets/latar/Background_Perkotaan_Bersih.png")

@export_file("*.tscn") var gameplay_scene: String

const POPUP_OPEN_DURATION := 0.3
const POPUP_CLOSE_DURATION := 0.18
const POPUP_START_SCALE := Vector2(0.7, 0.7)
const POPUP_END_SCALE := Vector2(0.75, 0.75)

const BTN_HOVER_SCALE := Vector2(1.06, 1.06)
const BTN_PRESS_SCALE := Vector2(0.92, 0.92)

@onready var popup_cara_bermain: Control = get_node_or_null("PopupCaraBermain")
@onready var popup_cara_bermain_content: Control = get_node_or_null("PopupCaraBermain/MarginContainer")
@onready var popup_option: Control = get_node_or_null("PopupOption")
@onready var popup_option_content: Control = get_node_or_null("PopupOption/PanelOption")

var _popup_tweens: Dictionary = {}
var _button_tweens: Dictionary = {}
var _is_transitioning: bool = false
var _popup_lokasi: ColorRect = null
var _panel_lokasi: Control = null

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if popup_cara_bermain:
		popup_cara_bermain.visible = false
	if popup_option:
		popup_option.visible = false
	_setup_all_buttons()
	_siapkan_popup_lokasi()
	SoundFX.play_bgm(get_tree(), "menu")

func _siapkan_popup_lokasi() -> void:
	_popup_lokasi = ColorRect.new()
	_popup_lokasi.set_anchors_preset(Control.PRESET_FULL_RECT)
	_popup_lokasi.color = Color(0.0, 0.0, 0.0, 0.58)
	_popup_lokasi.visible = false
	add_child(_popup_lokasi)

	var font_ui := SystemFont.new()
	font_ui.font_names = PackedStringArray(["Segoe UI", "Arial", "Verdana", "Sans-Serif"])
	font_ui.font_weight = 800

	_panel_lokasi = Panel.new()
	_panel_lokasi.set_anchors_preset(Control.PRESET_CENTER)
	_panel_lokasi.offset_left = -530.0
	_panel_lokasi.offset_top = -360.0
	_panel_lokasi.offset_right = 530.0
	_panel_lokasi.offset_bottom = 360.0
	var style_panel := StyleBoxTexture.new()
	style_panel.texture = TEX_POPUP_PANEL
	_panel_lokasi.add_theme_stylebox_override("panel", style_panel)
	_popup_lokasi.add_child(_panel_lokasi)

	var lbl_judul := Label.new()
	lbl_judul.anchor_right = 1.0
	lbl_judul.offset_left = 140.0
	lbl_judul.offset_top = 82.0
	lbl_judul.offset_right = -140.0
	lbl_judul.offset_bottom = 148.0
	lbl_judul.text = "PILIH LOKASI"
	lbl_judul.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_judul.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl_judul.add_theme_font_override("font", font_ui)
	lbl_judul.add_theme_font_size_override("font_size", 38)
	lbl_judul.add_theme_color_override("font_color", Color.WHITE)
	lbl_judul.add_theme_color_override("font_outline_color", Color(0.24, 0.14, 0.07))
	lbl_judul.add_theme_constant_override("outline_size", 6)
	_panel_lokasi.add_child(lbl_judul)

	var vbox_utama := VBoxContainer.new()
	vbox_utama.set_anchors_preset(Control.PRESET_FULL_RECT)
	vbox_utama.offset_left = 145.0
	vbox_utama.offset_top = 195.0
	vbox_utama.offset_right = -145.0
	vbox_utama.offset_bottom = -85.0
	vbox_utama.add_theme_constant_override("separation", 24)
	vbox_utama.alignment = BoxContainer.ALIGNMENT_CENTER
	_panel_lokasi.add_child(vbox_utama)

	var hbox_kartu := HBoxContainer.new()
	hbox_kartu.add_theme_constant_override("separation", 32)
	hbox_kartu.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox_utama.add_child(hbox_kartu)

	_tambah_kartu_lokasi(hbox_kartu, "DESA", "Sungai Pedesaan", TEX_PREVIEW_DESA, "desa", font_ui, false)
	_tambah_kartu_lokasi(hbox_kartu, "KOTA", "To Be Continued", TEX_PREVIEW_KOTA, "kota", font_ui, true)

	var btn_tutup := _buat_tombol_lokasi("TUTUP", Vector2(240, 60), 24, font_ui)
	btn_tutup.pressed.connect(func() -> void: _close_popup(_popup_lokasi, _panel_lokasi))
	vbox_utama.add_child(btn_tutup)

func _tambah_kartu_lokasi(parent_box: HBoxContainer, judul: String, subjudul: String, tex: Texture2D, mode_id: String, font_ui: Font, terkunci: bool = false) -> void:
	var kartu := PanelContainer.new()
	kartu.custom_minimum_size = Vector2(360, 320)
	var style_kartu := StyleBoxFlat.new()
	style_kartu.bg_color = Color(0.75, 0.71, 0.64, 0.95) if terkunci else Color(0.97, 0.91, 0.78, 0.98)
	style_kartu.border_color = Color(0.28, 0.24, 0.2, 1.0) if terkunci else Color(0.36, 0.22, 0.1, 1.0)
	style_kartu.set_border_width_all(4)
	style_kartu.set_corner_radius_all(16)
	style_kartu.content_margin_left = 16
	style_kartu.content_margin_right = 16
	style_kartu.content_margin_top = 16
	style_kartu.content_margin_bottom = 16
	kartu.add_theme_stylebox_override("panel", style_kartu)
	parent_box.add_child(kartu)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 12)
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	kartu.add_child(vbox)

	var preview := TextureRect.new()
	preview.custom_minimum_size = Vector2(324, 180)
	preview.texture = tex
	preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	if terkunci:
		preview.modulate = Color(0.38, 0.38, 0.42, 0.9)
		var overlay := ColorRect.new()
		overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
		overlay.color = Color(0.0, 0.0, 0.0, 0.58)
		preview.add_child(overlay)
		var lbl_kunci := Label.new()
		lbl_kunci.set_anchors_preset(Control.PRESET_FULL_RECT)
		lbl_kunci.text = "TERKUNCI\nTO BE CONTINUED"
		lbl_kunci.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl_kunci.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		lbl_kunci.add_theme_font_override("font", font_ui)
		lbl_kunci.add_theme_font_size_override("font_size", 24)
		lbl_kunci.add_theme_color_override("font_color", Color(1.0, 0.88, 0.45))
		lbl_kunci.add_theme_color_override("font_outline_color", Color(0.12, 0.08, 0.04))
		lbl_kunci.add_theme_constant_override("outline_size", 5)
		preview.add_child(lbl_kunci)
	vbox.add_child(preview)

	var lbl := Label.new()
	lbl.text = subjudul
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.add_theme_font_override("font", font_ui)
	lbl.add_theme_font_size_override("font_size", 22)
	lbl.add_theme_color_override("font_color", Color(0.32, 0.28, 0.24) if terkunci else Color(0.24, 0.14, 0.07))
	vbox.add_child(lbl)

	var teks_tombol := "TERKUNCI" if terkunci else "PILIH " + judul
	var btn := _buat_tombol_lokasi(teks_tombol, Vector2(260, 56), 22, font_ui, terkunci)
	if not terkunci:
		btn.pressed.connect(func() -> void: _mulai_game_dengan_lokasi(mode_id))
	vbox.add_child(btn)

func _buat_tombol_lokasi(teks: String, ukuran: Vector2, font_size: int, font_ui: Font, terkunci: bool = false) -> Button:
	var btn := Button.new()
	btn.text = teks
	btn.disabled = terkunci
	btn.custom_minimum_size = ukuran
	btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	btn.add_theme_font_override("font", font_ui)
	btn.add_theme_font_size_override("font_size", font_size)
	btn.add_theme_color_override("font_color", Color.WHITE)
	btn.add_theme_color_override("font_disabled_color", Color(0.85, 0.85, 0.85, 0.85))
	btn.add_theme_color_override("font_outline_color", Color(0.24, 0.14, 0.07))
	btn.add_theme_constant_override("outline_size", 4)
	for st_name in ["normal", "hover", "pressed", "disabled"]:
		var st := StyleBoxTexture.new()
		st.texture = TEX_TOMBOL_POPUP
		if st_name == "disabled":
			st.modulate_color = Color(0.55, 0.55, 0.55, 0.8)
		elif st_name == "hover":
			st.modulate_color = Color(1.08, 1.05, 0.98)
		elif st_name == "pressed":
			st.modulate_color = Color(0.88, 0.84, 0.8)
		btn.add_theme_stylebox_override(st_name, st)
	btn.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	if not terkunci:
		_setup_button_animation(btn)
	return btn

func _mulai_game_dengan_lokasi(mode_id: String) -> void:
	if _is_transitioning:
		return
	_is_transitioning = true
	ScoreManager.mode_lokasi = mode_id
	await get_tree().create_timer(0.12).timeout
	var target_scene: String = gameplay_scene if gameplay_scene != "" else "res://map_desa.tscn"
	get_tree().change_scene_to_file(target_scene)

func _setup_all_buttons() -> void:
	var button_paths := [
		"MarginContainer/VBoxContainer/BtnMulai",
		"MarginContainer/VBoxContainer/BtnCaraBermain",
		"MarginContainer/VBoxContainer/BtnKeluar",
		"BtnOption",
		"PopupOption/PanelOption/MarginContainer/VBoxContainer/BtnTutupOption",
		"PopupCaraBermain/BtnTutupCaraBermain",
	]
	for path in button_paths:
		var btn := get_node_or_null(path) as BaseButton
		if btn:
			_setup_button_animation(btn)

func _setup_button_animation(btn: BaseButton) -> void:
	btn.pivot_offset = btn.size / 2.0
	btn.resized.connect(func() -> void: btn.pivot_offset = btn.size / 2.0)
	btn.mouse_entered.connect(func() -> void:
		if not btn.button_pressed:
			_tween_button_scale(btn, BTN_HOVER_SCALE, 0.12, Tween.TRANS_BACK)
			SoundFX.play_sfx(get_tree(), "btn_hover", -8.0, 0.04)
	)
	btn.mouse_exited.connect(func() -> void:
		_tween_button_scale(btn, Vector2.ONE, 0.12, Tween.TRANS_QUAD)
	)
	btn.button_down.connect(func() -> void:
		_tween_button_scale(btn, BTN_PRESS_SCALE, 0.07, Tween.TRANS_QUAD)
		SoundFX.play_sfx(get_tree(), "btn_click", -3.0, 0.03)
	)
	btn.button_up.connect(func() -> void:
		var target := BTN_HOVER_SCALE if btn.is_hovered() else Vector2.ONE
		_tween_button_scale(btn, target, 0.16, Tween.TRANS_BACK)
	)

func _tween_button_scale(btn: BaseButton, target_scale: Vector2, duration: float, trans: Tween.TransitionType) -> void:
	if _button_tweens.has(btn):
		var old_tween: Tween = _button_tweens[btn]
		if is_instance_valid(old_tween):
			old_tween.kill()
	btn.pivot_offset = btn.size / 2.0
	var tween := create_tween()
	tween.set_ease(Tween.EASE_OUT)
	tween.set_trans(trans)
	tween.tween_property(btn, "scale", target_scale, duration)
	_button_tweens[btn] = tween

func _open_popup(popup: Control, content: Control) -> void:
	if not popup:
		return
	SoundFX.play_sfx(get_tree(), "popup_open", -4.0)
	_kill_popup_tween(popup)
	popup.modulate.a = 0.0
	popup.visible = true
	await get_tree().process_frame
	if not is_instance_valid(popup):
		return

	var target_content := content if content else popup
	target_content.pivot_offset = target_content.size / 2.0
	target_content.scale = POPUP_START_SCALE

	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(popup, "modulate:a", 1.0, 0.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(target_content, "scale", Vector2.ONE, POPUP_OPEN_DURATION).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_popup_tweens[popup] = tween

func _close_popup(popup: Control, content: Control) -> void:
	if not popup or not popup.visible:
		return
	SoundFX.play_sfx(get_tree(), "popup_close", -5.0)
	_kill_popup_tween(popup)

	var target_content := content if content else popup
	target_content.pivot_offset = target_content.size / 2.0

	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(popup, "modulate:a", 0.0, POPUP_CLOSE_DURATION).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_property(target_content, "scale", POPUP_END_SCALE, POPUP_CLOSE_DURATION).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tween.chain().tween_callback(func() -> void:
		if is_instance_valid(popup):
			popup.visible = false
			popup.modulate.a = 1.0
		if is_instance_valid(target_content):
			target_content.scale = Vector2.ONE
	)
	_popup_tweens[popup] = tween

func _kill_popup_tween(popup: Control) -> void:
	if _popup_tweens.has(popup):
		var old_tween: Tween = _popup_tweens[popup]
		if is_instance_valid(old_tween):
			old_tween.kill()

func _on_btn_mulai_pressed() -> void:
	if _is_transitioning:
		return
	_open_popup(_popup_lokasi, _panel_lokasi)

func _on_btn_cara_bermain_pressed() -> void:
	_open_popup(popup_cara_bermain, popup_cara_bermain_content)

func _on_btn_tutup_cara_bermain_pressed() -> void:
	_close_popup(popup_cara_bermain, popup_cara_bermain_content)

func _on_btn_option_pressed() -> void:
	_open_popup(popup_option, popup_option_content)

func _on_btn_tutup_option_pressed() -> void:
	_close_popup(popup_option, popup_option_content)

func _on_volume_slider_value_changed(value: float) -> void:
	var bus_idx := AudioServer.get_bus_index("Master")
	AudioServer.set_bus_mute(bus_idx, value <= 0.001)
	if value > 0.001:
		AudioServer.set_bus_volume_db(bus_idx, linear_to_db(value))

func _on_btn_keluar_pressed() -> void:
	if _is_transitioning:
		return
	_is_transitioning = true
	await get_tree().create_timer(0.12).timeout
	get_tree().quit()


func _on_btn_mute_toggled(toggled_on: bool) -> void:
	pass # Replace with function body.
