extends Control

@export_file("*.tscn") var gameplay_scene: String

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS

func _on_btn_mulai_pressed() -> void:
	if gameplay_scene != "":
		get_tree().change_scene_to_file(gameplay_scene)
	else:
		push_warning("File map_desa.tscn belum dipilih di Inspector MainMenu!")

func _on_btn_cara_bermain_pressed() -> void:
	print("Tombol Cara Bermain diklik")

func _on_btn_keluar_pressed() -> void:
	get_tree().quit()

func _on_btn_option_pressed() -> void:
	print("Tombol Option diklik (scene menyusul)")
