extends Control

const ScoreManager = preload("res://script/score_manager.gd")

@export var adalah_berhasil: bool = true

@onready var label_judul: Label = $CenterContainer/Panel/VBoxContainer/LabelJudul
@onready var label_pesan: Label = $CenterContainer/Panel/VBoxContainer/LabelPesan
@onready var label_skor: Label = $CenterContainer/Panel/VBoxContainer/LabelSkor
@onready var label_high_score: Label = $CenterContainer/Panel/VBoxContainer/LabelHighScore
@onready var tombol_restart: Button = $CenterContainer/Panel/VBoxContainer/HBoxButtons/TombolRestart
@onready var tombol_reset: Button = $CenterContainer/Panel/VBoxContainer/HBoxButtons/TombolReset

func _ready() -> void:
	var hs: int = ScoreManager.muat_high_score()
	var skor: int = ScoreManager.last_score

	if label_judul != null:
		if adalah_berhasil:
			label_judul.text = "BERHASIL!"
			label_judul.add_theme_color_override("font_color", Color(0.4, 1.0, 0.45))
		else:
			label_judul.text = "GAGAL!"
			label_judul.add_theme_color_override("font_color", Color(1.0, 0.35, 0.35))

	if label_pesan != null:
		if adalah_berhasil:
			label_pesan.text = "Hebat! Skormu melampaui High Score!"
		else:
			label_pesan.text = "Sungai terlalu kotor dan skormu belum melampaui High Score."

	if label_skor != null:
		label_skor.text = "Skor Akhir: %d" % skor

	if label_high_score != null:
		label_high_score.text = "High Score: %d" % hs

	if tombol_restart != null and not tombol_restart.pressed.is_connected(_on_restart_pressed):
		tombol_restart.pressed.connect(_on_restart_pressed)
	if tombol_reset != null and not tombol_reset.pressed.is_connected(_on_reset_pressed):
		tombol_reset.pressed.connect(_on_reset_pressed)

func _on_restart_pressed() -> void:
	get_tree().change_scene_to_file("res://map_desa.tscn")

func _on_reset_pressed() -> void:
	var hs_baru: int = ScoreManager.reset_high_score()
	if label_high_score != null:
		label_high_score.text = "High Score: %d (Direset)" % hs_baru
