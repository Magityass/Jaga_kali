extends Control

const SoundFX = preload("res://script/sound_fx.gd")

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

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if popup_cara_bermain:
		popup_cara_bermain.visible = false
	if popup_option:
		popup_option.visible = false
	_setup_all_buttons()
	SoundFX.play_bgm(get_tree(), "menu")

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
	_is_transitioning = true
	await get_tree().create_timer(0.12).timeout
	var target_scene: String = gameplay_scene if gameplay_scene != "" else "res://map_desa.tscn"
	get_tree().change_scene_to_file(target_scene)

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
