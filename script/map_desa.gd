extends Node2D

const ScoreManager = preload("res://script/score_manager.gd")
const SoundFX = preload("res://script/sound_fx.gd")

@export var scene_sampah: PackedScene
@export var durasi_transisi_latar: float = 0.35
@export var ukuran_target_latar: Vector2 = Vector2.ZERO # Kosongkan (0,0) untuk ikut ukuran DesaBersih

@onready var wadah_sungai: Node2D = $WadahSungai
@onready var desa_bersih: Sprite2D = $DesaBersih
@onready var desa_kotor_50: Sprite2D = $DesaKotor50
@onready var desa_kotor_100: Sprite2D = $DesaKotor100
@onready var label_terlewat: Label = $CanvasLayer/Panel/VBoxContainer/LabelTerlewat
@onready var label_diambil: Label = $CanvasLayer/Panel/VBoxContainer/LabelDiambil
@onready var label_high_score: Label = $CanvasLayer/Panel/VBoxContainer/LabelHighScore
@onready var label_bawaan: Label = $CanvasLayer/Panel/VBoxContainer/LabelBawaan
@onready var canvas_layer: CanvasLayer = $CanvasLayer
@onready var daftar_jalur: Array[Marker2D] = [$JalurAtas, $JalurTengah, $JalurBawah]

const TEX_BERSIH: Texture2D = preload("res://assets/latar/desa bersihh.jpeg")
const TEX_KOTOR_50: Texture2D = preload("res://assets/latar/bg_kotor_50.png")
const TEX_KOTOR_100: Texture2D = preload("res://assets/latar/bg_kotor_100.png")
const TEX_PANEL_KANTONG: Texture2D = preload("res://assets/env/HUD/Panel kantong sampah.png")
const TEX_BTN_OPTION: Texture2D = preload("res://assets/env/HUD/btn_option.png")
const TEX_POPUP_SETTINGS: Texture2D = preload("res://assets/env/HUD/Popup_Settings.png")
const TEX_TOMBOL_POPUP: Texture2D = preload("res://assets/env/HUD/tombol_popup.png")

var jalur_terakhir: int = -1
var total_sampah_lewat: int = 0
var _sampah_tercatat: Dictionary = {}
var _tumpukan_sampah: Array[Node2D] = []
const MAX_TUMPUKAN_VISUAL: int = 45
const POIN_PER_SAMPAH: int = 10
const BATAS_LATAR_50: int = 5
const BATAS_LATAR_100: int = 15
const BATAS_GAME_SELESAI: int = 20
var _bg_tween: Tween
var _tahap_latar_aktif: int = -1
var _permainan_selesai: bool = false
var _panel_kantong: Panel = null
var _label_judul_kantong: Label = null
var _slot_ikon: Array[TextureRect] = []
var _slot_panel: Array[Panel] = []
var _peringatan_tween: Tween
var _pause_overlay: ColorRect = null

class _PauseKeyListener extends Node:
	var _callback: Callable

	func _init(cb: Callable) -> void:
		process_mode = Node.PROCESS_MODE_ALWAYS
		_callback = cb

	func _unhandled_input(event: InputEvent) -> void:
		if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
			_callback.call()
			get_viewport().set_input_as_handled()

func _ready() -> void:
	ScoreManager.muat_high_score()
	_siapkan_lapisan_latar()
	_siapkan_preview_kantong()
	_siapkan_pause_menu()
	if label_bawaan != null:
		label_bawaan.visible = false
	_update_visual_desa(true)
	SoundFX.play_bgm(get_tree(), "game")

func _process(_delta: float) -> void:
	_update_ui_labels()

func _siapkan_lapisan_latar() -> void:
	if desa_bersih != null:
		if desa_bersih.texture == null:
			desa_bersih.texture = TEX_BERSIH
		desa_bersih.modulate = Color(1.0, 1.0, 1.0, 1.0)
		desa_bersih.visible = true

	if desa_kotor_50 != null:
		if desa_kotor_50.texture == null:
			desa_kotor_50.texture = TEX_KOTOR_50
		desa_kotor_50.modulate = Color(1.0, 1.0, 1.0, 0.0)

	if desa_kotor_100 != null:
		if desa_kotor_100.texture == null:
			desa_kotor_100.texture = TEX_KOTOR_100
		desa_kotor_100.modulate = Color(1.0, 1.0, 1.0, 0.0)

	_samakan_ukuran_lapisan_latar()

func _samakan_ukuran_lapisan_latar() -> void:
	if desa_bersih == null or desa_bersih.texture == null:
		return

	var ukuran_acuan: Vector2 = ukuran_target_latar
	if ukuran_acuan == Vector2.ZERO:
		var base_tex_size: Vector2 = TEX_BERSIH.get_size()
		ukuran_acuan = Vector2(
			base_tex_size.x * desa_bersih.scale.x,
			base_tex_size.y * desa_bersih.scale.y
		)

	for layer in [desa_bersih, desa_kotor_50, desa_kotor_100]:
		if layer != null and layer.texture != null:
			layer.centered = desa_bersih.centered
			layer.position = desa_bersih.position
			layer.rotation = desa_bersih.rotation
			var tex_size: Vector2 = layer.texture.get_size()
			if tex_size.x > 0.0 and tex_size.y > 0.0:
				layer.scale = Vector2(ukuran_acuan.x / tex_size.x, ukuran_acuan.y / tex_size.y)

func catat_sampah_lewat(sampah: Node = null) -> void:
	if sampah != null:
		var id: int = sampah.get_instance_id()
		if _sampah_tercatat.has(id):
			return
		_sampah_tercatat[id] = true

	total_sampah_lewat += 1
	SoundFX.play_sfx(get_tree(), "sampah_lewat", -4.0, 0.05)
	_update_visual_desa()
	_cek_akhir_permainan()

func daftarkan_tumpukan_sampah(sampah: Node2D, indeks_jalur: int = 1) -> Dictionary:
	if sampah != null and not _tumpukan_sampah.has(sampah):
		_tumpukan_sampah.append(sampah)
		while _tumpukan_sampah.size() > MAX_TUMPUKAN_VISUAL:
			var lama: Node2D = _tumpukan_sampah.pop_front()
			if is_instance_valid(lama):
				lama.queue_free()

	var idx: int = maxi(0, _tumpukan_sampah.size() - 1)
	var kolom: int = idx % 5
	var lapis: int = int(idx / 5) % 4
	var base_y: float = 470.0
	if indeks_jalur >= 0 and indeks_jalur < daftar_jalur.size() and daftar_jalur[indeks_jalur] != null:
		base_y = daftar_jalur[indeks_jalur].position.y

	var pos_x: float = 118.0 + float(kolom) * 18.0 + randf_range(-8.0, 8.0)
	var pos_y: float = clampf(base_y - float(lapis) * 9.0 + randf_range(-12.0, 12.0), 355.0, 585.0)
	var z_tumpuk: int = 2 + (idx % 8)
	return {
		"posisi": Vector2(pos_x, pos_y),
		"z_index": z_tumpuk
	}

func tambah_sampah_lewat() -> void:
	total_sampah_lewat += 1
	SoundFX.play_sfx(get_tree(), "sampah_lewat", -4.0, 0.05)
	_update_visual_desa()
	_cek_akhir_permainan()

func _update_visual_desa(instan: bool = false) -> void:
	_update_ui_labels()
	_update_background_transition(instan)

func _update_ui_labels() -> void:
	var jumlah_sampah_disortir: int = 0
	var skor_saat_ini: int = 0
	var combo_saat_ini: int = 0
	var jumlah_dibawa: int = 0
	var kategori_aktif: String = ""
	var player := get_tree().get_first_node_in_group("player")
	if player != null:
		if "total_sampah_disortir" in player:
			jumlah_sampah_disortir = int(player.total_sampah_disortir)
		if "total_skor" in player:
			skor_saat_ini = int(player.total_skor)
		else:
			skor_saat_ini = jumlah_sampah_disortir * POIN_PER_SAMPAH
		if "combo_sortir" in player:
			combo_saat_ini = int(player.combo_sortir)
		if "jumlah_sampah_terkumpul" in player:
			jumlah_dibawa = int(player.jumlah_sampah_terkumpul)
		if player.has_method("ambil_kategori_aktif"):
			kategori_aktif = str(player.ambil_kategori_aktif())

	if label_terlewat != null:
		label_terlewat.text = "Sampah Terlewat: %d / %d" % [total_sampah_lewat, BATAS_GAME_SELESAI]
		if total_sampah_lewat >= BATAS_LATAR_100:
			label_terlewat.add_theme_color_override("font_color", Color(0.75, 0.1, 0.1))
		elif total_sampah_lewat >= BATAS_LATAR_50:
			label_terlewat.add_theme_color_override("font_color", Color(0.76, 0.36, 0.0))
		else:
			label_terlewat.add_theme_color_override("font_color", Color(0.24, 0.14, 0.07))
	if label_diambil != null:
		var teks_combo: String = " | Combo x%d" % combo_saat_ini if combo_saat_ini >= 2 else ""
		label_diambil.text = "Skor: %d (%d sortir)%s" % [skor_saat_ini, jumlah_sampah_disortir, teks_combo]
	if label_high_score != null:
		label_high_score.text = "High Score: %d" % ScoreManager.muat_high_score()

	_perbarui_preview_kantong(player)

func _buat_font_hud() -> SystemFont:
	var font := SystemFont.new()
	font.font_names = PackedStringArray(["Segoe UI", "Arial", "Verdana", "Sans-Serif"])
	font.font_weight = 800
	return font

func _siapkan_preview_kantong() -> void:
	if canvas_layer == null:
		return

	_panel_kantong = Panel.new()
	_panel_kantong.anchor_left = 1.0
	_panel_kantong.anchor_right = 1.0
	_panel_kantong.offset_left = -480.0
	_panel_kantong.offset_top = 14.0
	_panel_kantong.offset_right = -20.0
	_panel_kantong.offset_bottom = 192.0
	var style_kantong := StyleBoxTexture.new()
	style_kantong.texture = TEX_PANEL_KANTONG
	_panel_kantong.add_theme_stylebox_override("panel", style_kantong)
	canvas_layer.add_child(_panel_kantong)

	var font_hud := _buat_font_hud()

	_label_judul_kantong = Label.new()
	_label_judul_kantong.anchor_right = 1.0
	_label_judul_kantong.offset_left = 115.0
	_label_judul_kantong.offset_top = 38.0
	_label_judul_kantong.offset_right = -115.0
	_label_judul_kantong.offset_bottom = 72.0
	_label_judul_kantong.text = "Sampah Dibawa (0)"
	_label_judul_kantong.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label_judul_kantong.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_label_judul_kantong.add_theme_font_override("font", font_hud)
	_label_judul_kantong.add_theme_font_size_override("font_size", 15)
	_label_judul_kantong.add_theme_color_override("font_color", Color(0.24, 0.14, 0.07))
	_panel_kantong.add_child(_label_judul_kantong)

	var hbox := HBoxContainer.new()
	hbox.anchor_right = 1.0
	hbox.offset_left = 47.0
	hbox.offset_top = 86.0
	hbox.offset_right = -43.0
	hbox.offset_bottom = 142.0
	hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	hbox.add_theme_constant_override("separation", 20)
	_panel_kantong.add_child(hbox)

	_slot_ikon.clear()
	_slot_panel.clear()

	for i in range(5):
		var slot := Panel.new()
		slot.custom_minimum_size = Vector2(58.0, 56.0)

		var style := StyleBoxFlat.new()
		style.bg_color = Color(0.0, 0.0, 0.0, 0.0)
		style.set_corner_radius_all(8)
		if i == 0:
			style.border_color = Color(0.35, 0.72, 0.24, 0.95)
			style.set_border_width_all(3)
		else:
			style.set_border_width_all(0)
		slot.add_theme_stylebox_override("panel", style)
		hbox.add_child(slot)

		var tex_rect := TextureRect.new()
		tex_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
		tex_rect.offset_left = 6.0
		tex_rect.offset_top = 6.0
		tex_rect.offset_right = -6.0
		tex_rect.offset_bottom = -6.0
		tex_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tex_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		slot.add_child(tex_rect)

		_slot_panel.append(slot)
		_slot_ikon.append(tex_rect)

func _perbarui_preview_kantong(player: Node) -> void:
	if _slot_ikon.is_empty():
		return

	var antrian: Array = []
	var max_kapasitas: int = 5
	if player != null:
		if player.has_method("ambil_antrian_sampah"):
			antrian = player.ambil_antrian_sampah()
		if "MAX_KANTONG" in player:
			max_kapasitas = int(player.MAX_KANTONG)

	var jumlah: int = antrian.size()
	if _label_judul_kantong != null:
		if jumlah >= max_kapasitas:
			_label_judul_kantong.text = "PENUH (%d/%d)! Sortir!" % [jumlah, max_kapasitas]
			_label_judul_kantong.add_theme_color_override("font_color", Color(0.75, 0.1, 0.1))
		else:
			_label_judul_kantong.text = "Kantong Sampah (%d/%d)" % [jumlah, max_kapasitas]
			_label_judul_kantong.add_theme_color_override("font_color", Color(0.24, 0.14, 0.07))

	for i in range(_slot_ikon.size()):
		var tex_rect: TextureRect = _slot_ikon[i]
		if i < jumlah:
			var item: Dictionary = antrian[i]
			tex_rect.texture = item.get("tekstur", null) as Texture2D
			tex_rect.visible = true
		else:
			tex_rect.texture = null
			tex_rect.visible = false

func tampilkan_peringatan_kantong() -> void:
	if _panel_kantong == null:
		return
	if _peringatan_tween != null and _peringatan_tween.is_valid():
		_peringatan_tween.kill()
	_panel_kantong.modulate = Color(1.0, 0.45, 0.45)
	_peringatan_tween = create_tween()
	_peringatan_tween.tween_property(_panel_kantong, "modulate", Color.WHITE, 0.35)

func _hitung_tahap_latar() -> int:
	if total_sampah_lewat >= BATAS_LATAR_100:
		return 2
	if total_sampah_lewat >= BATAS_LATAR_50:
		return 1
	return 0

func _cek_akhir_permainan() -> void:
	if _permainan_selesai or total_sampah_lewat < BATAS_GAME_SELESAI:
		return
	_permainan_selesai = true

	var timer_sampah := get_node_or_null("TimerSampah") as Timer
	if timer_sampah != null:
		timer_sampah.stop()

	var skor_akhir: int = 0
	var player := get_tree().get_first_node_in_group("player")
	if player != null:
		if "total_skor" in player:
			skor_akhir = int(player.total_skor)
		elif "total_sampah_disortir" in player:
			skor_akhir = int(player.total_sampah_disortir) * POIN_PER_SAMPAH
	var hs: int = ScoreManager.muat_high_score()
	ScoreManager.last_score = skor_akhir
	var berhasil: bool = skor_akhir > hs
	if berhasil:
		ScoreManager.simpan_high_score(skor_akhir)

	await get_tree().create_timer(0.8).timeout
	if not is_inside_tree():
		return
	var path_hasil: String = "res://tscn/scene_berhasil.tscn" if berhasil else "res://tscn/scene_gagal.tscn"
	var scene_hasil := load(path_hasil) as PackedScene
	if scene_hasil != null and canvas_layer != null:
		get_tree().paused = true
		var popup_hasil := scene_hasil.instantiate()
		popup_hasil.process_mode = Node.PROCESS_MODE_ALWAYS
		canvas_layer.add_child(popup_hasil)
	else:
		get_tree().change_scene_to_file(path_hasil)

func _update_background_transition(instan: bool = false) -> void:
	var tahap_baru: int = _hitung_tahap_latar()
	if not instan and tahap_baru == _tahap_latar_aktif:
		return

	var tahap_lama: int = _tahap_latar_aktif
	_tahap_latar_aktif = tahap_baru

	if _bg_tween != null and _bg_tween.is_valid():
		_bg_tween.kill()

	var target_50: float = 1.0 if tahap_baru == 1 else 0.0
	var target_100: float = 1.0 if tahap_baru == 2 else 0.0

	if instan:
		if desa_kotor_50 != null:
			desa_kotor_50.modulate.a = target_50
			desa_kotor_50.visible = target_50 > 0.001
		if desa_kotor_100 != null:
			desa_kotor_100.modulate.a = target_100
			desa_kotor_100.visible = target_100 > 0.001
		return

	_bg_tween = create_tween()
	_bg_tween.set_trans(Tween.TRANS_SINE)
	_bg_tween.set_ease(Tween.EASE_IN_OUT)

	# Transisi hanya antara 2 lapisan aktif agar tidak menumpuk lapisan setengah transparan
	if tahap_baru == 2:
		if desa_kotor_100 != null:
			desa_kotor_100.visible = true
			_bg_tween.tween_property(desa_kotor_100, "modulate:a", 1.0, durasi_transisi_latar)
	elif tahap_baru == 1:
		if desa_kotor_50 != null:
			desa_kotor_50.visible = true
			if tahap_lama == 2 and desa_kotor_100 != null and desa_kotor_100.visible:
				desa_kotor_50.modulate.a = 1.0
				_bg_tween.tween_property(desa_kotor_100, "modulate:a", 0.0, durasi_transisi_latar)
			else:
				_bg_tween.tween_property(desa_kotor_50, "modulate:a", 1.0, durasi_transisi_latar)
	else:
		if desa_kotor_100 != null and desa_kotor_100.visible and desa_kotor_100.modulate.a > 0.001:
			if desa_kotor_50 != null:
				desa_kotor_50.modulate.a = 0.0
				desa_kotor_50.visible = false
			_bg_tween.tween_property(desa_kotor_100, "modulate:a", 0.0, durasi_transisi_latar)
		elif desa_kotor_50 != null and desa_kotor_50.visible and desa_kotor_50.modulate.a > 0.001:
			_bg_tween.tween_property(desa_kotor_50, "modulate:a", 0.0, durasi_transisi_latar)

	_bg_tween.finished.connect(func() -> void:
		if desa_kotor_50 != null:
			desa_kotor_50.modulate.a = target_50
			desa_kotor_50.visible = target_50 > 0.001
		if desa_kotor_100 != null:
			desa_kotor_100.modulate.a = target_100
			desa_kotor_100.visible = target_100 > 0.001
	, CONNECT_ONE_SHOT)

func _on_timer_sampah_timeout() -> void:
	if scene_sampah == null or daftar_jalur.is_empty():
		return

	var indeks_jalur: int = randi() % daftar_jalur.size()
	if daftar_jalur.size() > 1:
		while indeks_jalur == jalur_terakhir:
			indeks_jalur = randi() % daftar_jalur.size()
	jalur_terakhir = indeks_jalur

	var jalur_node: Marker2D = daftar_jalur[indeks_jalur]
	if jalur_node == null:
		return

	var sampah := scene_sampah.instantiate()
	sampah.position = jalur_node.position

	var jumlah_sortir: int = 0
	var player := get_tree().get_first_node_in_group("player")
	if player != null and "total_sampah_disortir" in player:
		jumlah_sortir = int(player.total_sampah_disortir)

	var timer_sampah := get_node_or_null("TimerSampah") as Timer
	if timer_sampah != null:
		timer_sampah.wait_time = maxf(1.25, 2.2 - float(jumlah_sortir) * 0.04)

	var kecepatan_arus: float = 75.0 + (float(indeks_jalur) * 15.0) + minf(float(jumlah_sortir) * 2.0, 45.0)

	wadah_sungai.add_child(sampah)
	if sampah.has_method("siapkan_sampah"):
		sampah.siapkan_sampah(kecepatan_arus, indeks_jalur)

func _siapkan_pause_menu() -> void:
	if canvas_layer == null:
		return

	canvas_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_PauseKeyListener.new(_toggle_pause))

	var btn_pause := TextureButton.new()
	btn_pause.texture_normal = TEX_BTN_OPTION
	btn_pause.ignore_texture_size = true
	btn_pause.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
	btn_pause.tooltip_text = "Pengaturan (ESC)"
	btn_pause.anchor_left = 0.5
	btn_pause.anchor_right = 0.5
	btn_pause.offset_left = -36.0
	btn_pause.offset_top = 16.0
	btn_pause.offset_right = 36.0
	btn_pause.offset_bottom = 88.0
	btn_pause.process_mode = Node.PROCESS_MODE_ALWAYS
	btn_pause.pressed.connect(_toggle_pause)
	canvas_layer.add_child(btn_pause)

	_pause_overlay = ColorRect.new()
	_pause_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_pause_overlay.color = Color(0.0, 0.0, 0.0, 0.65)
	_pause_overlay.visible = false
	_pause_overlay.process_mode = Node.PROCESS_MODE_ALWAYS
	canvas_layer.add_child(_pause_overlay)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_pause_overlay.add_child(center)

	var panel := Panel.new()
	panel.custom_minimum_size = Vector2(460.0, 550.0)
	var style_popup := StyleBoxTexture.new()
	style_popup.texture = TEX_POPUP_SETTINGS
	panel.add_theme_stylebox_override("panel", style_popup)
	center.add_child(panel)

	var font_hud := _buat_font_hud()

	var judul := Label.new()
	judul.anchor_right = 1.0
	judul.offset_left = 95.0
	judul.offset_top = 72.0
	judul.offset_right = -95.0
	judul.offset_bottom = 132.0
	judul.text = "PENGATURAN"
	judul.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	judul.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	judul.add_theme_font_override("font", font_hud)
	judul.add_theme_font_size_override("font_size", 28)
	judul.add_theme_color_override("font_color", Color.WHITE)
	judul.add_theme_color_override("font_outline_color", Color(0.24, 0.14, 0.07))
	judul.add_theme_constant_override("outline_size", 5)
	panel.add_child(judul)

	var vbox := VBoxContainer.new()
	vbox.set_anchors_preset(Control.PRESET_FULL_RECT)
	vbox.offset_left = 92.0
	vbox.offset_top = 185.0
	vbox.offset_right = -92.0
	vbox.offset_bottom = -95.0
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 18)
	panel.add_child(vbox)

	var btn_lanjut := _buat_tombol_popup("Lanjutkan", font_hud)
	btn_lanjut.pressed.connect(_toggle_pause)
	vbox.add_child(btn_lanjut)

	var btn_restart := _buat_tombol_popup("Restart", font_hud)
	btn_restart.pressed.connect(func() -> void:
		get_tree().paused = false
		get_tree().change_scene_to_file("res://map_desa.tscn")
	)
	vbox.add_child(btn_restart)

	var btn_menu := _buat_tombol_popup("Menu Utama", font_hud)
	btn_menu.pressed.connect(func() -> void:
		get_tree().paused = false
		get_tree().change_scene_to_file("res://tscn/MainMenu.tscn")
	)
	vbox.add_child(btn_menu)

func _buat_tombol_popup(teks: String, font_hud: Font) -> Button:
	var btn := Button.new()
	btn.text = teks
	btn.custom_minimum_size = Vector2(240.0, 58.0)
	btn.add_theme_font_override("font", font_hud)
	btn.add_theme_font_size_override("font_size", 20)
	btn.add_theme_color_override("font_color", Color.WHITE)
	btn.add_theme_color_override("font_hover_color", Color.WHITE)
	btn.add_theme_color_override("font_pressed_color", Color(0.95, 0.9, 0.8))
	btn.add_theme_color_override("font_outline_color", Color(0.24, 0.14, 0.07))
	btn.add_theme_constant_override("outline_size", 4)

	var style_normal := StyleBoxTexture.new()
	style_normal.texture = TEX_TOMBOL_POPUP
	btn.add_theme_stylebox_override("normal", style_normal)

	var style_hover := StyleBoxTexture.new()
	style_hover.texture = TEX_TOMBOL_POPUP
	style_hover.modulate_color = Color(1.08, 1.05, 0.98, 1.0)
	btn.add_theme_stylebox_override("hover", style_hover)

	var style_pressed := StyleBoxTexture.new()
	style_pressed.texture = TEX_TOMBOL_POPUP
	style_pressed.modulate_color = Color(0.88, 0.84, 0.8, 1.0)
	btn.add_theme_stylebox_override("pressed", style_pressed)

	btn.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	return btn

func _toggle_pause() -> void:
	if _permainan_selesai or _pause_overlay == null:
		return
	var jadi_pause: bool = not get_tree().paused
	get_tree().paused = jadi_pause
	_pause_overlay.visible = jadi_pause
