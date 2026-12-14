extends Control

@export_file("*.tscn") var gameplay_scene: String

@onready var popup_cara_bermain: Control = get_node_or_null("PopupCaraBermain")
@onready var popup_option: Control = get_node_or_null("PopupOption")

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if popup_cara_bermain:
		popup_cara_bermain.visible = false
	if popup_option:
		popup_option.visible = false

func _on_btn_mulai_pressed() -> void:
	var target_scene: String = gameplay_scene if gameplay_scene != "" else "res://map_desa.tscn"
	get_tree().change_scene_to_file(target_scene)

func _on_btn_cara_bermain_pressed() -> void:
	if popup_cara_bermain:
		popup_cara_bermain.visible = true

func _on_btn_tutup_cara_bermain_pressed() -> void:
	if popup_cara_bermain:
		popup_cara_bermain.visible = false

func _on_btn_option_pressed() -> void:
	if popup_option:
		popup_option.visible = true

func _on_btn_tutup_option_pressed() -> void:
	if popup_option:
		popup_option.visible = false

func _on_volume_slider_value_changed(value: float) -> void:
	var bus_idx := AudioServer.get_bus_index("Master")
	AudioServer.set_bus_mute(bus_idx, value <= 0.001)
	if value > 0.001:
		AudioServer.set_bus_volume_db(bus_idx, linear_to_db(value))
	var btn_opt := get_node_or_null("BtnOption") as TextureButton
	if btn_opt != null:
		var path_ikon: String = "res://assets/env/HUD/icon_volume_off.png" if value <= 0.001 else "res://assets/env/HUD/icon_volume_on.png"
		btn_opt.texture_normal = load(path_ikon)

func _on_btn_keluar_pressed() -> void:
	get_tree().quit()


func _on_btn_mute_toggled(toggled_on: bool) -> void:
	pass # Replace with function body.
