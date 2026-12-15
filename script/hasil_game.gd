extends Control

const ScoreManager = preload("res://script/score_manager.gd")
const SoundFX = preload("res://script/sound_fx.gd")

@export var adalah_berhasil: bool = true

@onready var bg_overlay: ColorRect = get_node_or_null("ColorRect")
@onready var panel_hasil: Control = get_node_or_null("CenterContainer/Panel")
@onready var label_judul: Label = $CenterContainer/Panel/VBoxContainer/LabelJudul
@onready var label_pesan: Label = $CenterContainer/Panel/VBoxContainer/LabelPesan
@onready var label_skor: Label = $CenterContainer/Panel/VBoxContainer/LabelSkor
@onready var label_high_score: Label = $CenterContainer/Panel/VBoxContainer/LabelHighScore
@onready var tombol_restart: Button = $CenterContainer/Panel/VBoxContainer/HBoxButtons/TombolRestart
@onready var tombol_reset: Button = $CenterContainer/Panel/VBoxContainer/HBoxButtons/TombolReset
@onready var tombol_menu: Button = get_node_or_null("CenterContainer/Panel/VBoxContainer/HBoxButtons/TombolMenu")

const BLUR_SHADER_CODE: String = """
shader_type canvas_item;

uniform sampler2D screen_tex : hint_screen_texture, repeat_disable, filter_linear_mipmap;
uniform float blur_amount : hint_range(0.0, 6.0) = 0.0;
uniform vec4 tint_color : source_color = vec4(0.14, 0.04, 0.04, 0.45);

void fragment() {
	vec4 bg = textureLod(screen_tex, SCREEN_UV, blur_amount);
	COLOR = mix(bg, vec4(tint_color.rgb, 1.0), tint_color.a);
}
"""

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var hs: int = ScoreManager.muat_high_score()
	var skor: int = ScoreManager.last_score

	if label_judul != null:
		if adalah_berhasil:
			label_judul.text = "BERHASIL!"
			label_judul.add_theme_color_override("font_color", Color(0.11, 0.52, 0.18))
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
	if tombol_menu != null and not tombol_menu.pressed.is_connected(_on_menu_pressed):
		tombol_menu.pressed.connect(_on_menu_pressed)

	_jalankan_animasi_popup()
	SoundFX.stop_bgm(get_tree())
	SoundFX.play_sfx(get_tree(), "menang" if adalah_berhasil else "kalah", -2.0)

func _jalankan_animasi_popup() -> void:
	var blur_mat: ShaderMaterial = null
	if bg_overlay != null:
		var shader := Shader.new()
		shader.code = BLUR_SHADER_CODE
		blur_mat = ShaderMaterial.new()
		blur_mat.shader = shader
		blur_mat.set_shader_parameter("blur_amount", 0.0)
		var warna_tint := Color(0.05, 0.14, 0.08, 0.35) if adalah_berhasil else Color(0.14, 0.04, 0.04, 0.45)
		blur_mat.set_shader_parameter("tint_color", warna_tint)
		bg_overlay.color = Color.WHITE
		bg_overlay.material = blur_mat

	if panel_hasil != null:
		panel_hasil.modulate.a = 0.0
		await get_tree().process_frame
		if not is_inside_tree():
			return
		panel_hasil.pivot_offset = panel_hasil.size * 0.5
		panel_hasil.scale = Vector2(0.45, 0.45)

	var tween := create_tween()
	tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tween.set_parallel(true)

	if blur_mat != null:
		tween.tween_method(
			func(val: float) -> void:
				blur_mat.set_shader_parameter("blur_amount", val),
			0.0, 3.5, 0.35
		).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

	if panel_hasil != null:
		tween.tween_property(panel_hasil, "modulate:a", 1.0, 0.22).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		tween.tween_property(panel_hasil, "scale", Vector2.ONE, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _on_restart_pressed() -> void:
	SoundFX.play_sfx(get_tree(), "btn_click", -3.0)
	get_tree().paused = false
	get_tree().change_scene_to_file("res://map_desa.tscn")

func _on_menu_pressed() -> void:
	SoundFX.play_sfx(get_tree(), "btn_click", -3.0)
	get_tree().paused = false
	get_tree().change_scene_to_file("res://tscn/MainMenu.tscn")

func _on_reset_pressed() -> void:
	SoundFX.play_sfx(get_tree(), "btn_click", -3.0)
	var hs_baru: int = ScoreManager.reset_high_score()
	if label_high_score != null:
		label_high_score.text = "High Score: %d (Direset)" % hs_baru
