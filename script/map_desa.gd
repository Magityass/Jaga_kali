extends Node2D

const ScoreManager = preload("res://script/score_manager.gd")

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

var jalur_terakhir: int = -1
var total_sampah_lewat: int = 0
var _sampah_tercatat: Dictionary = {}
var _tumpukan_sampah: Array[Node2D] = []
const MAX_TUMPUKAN_VISUAL: int = 45
const POIN_PER_SAMPAH: int = 10
var _bg_tween: Tween
var _tahap_latar_aktif: int = -1
var _permainan_selesai: bool = false
var _panel_kantong: Panel = null
var _label_judul_kantong: Label = null
var _slot_ikon: Array[TextureRect] = []
var _slot_panel: Array[Panel] = []
var _peringatan_tween: Tween
var _pause_overlay: ColorRect = null

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	ScoreManager.muat_high_score()
	_siapkan_lapisan_latar()
	_siapkan_preview_kantong()
	_siapkan_pause_menu()
	_update_visual_desa(true)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		_toggle_pause()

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
		var base_tex_size: Vector2 = desa_bersih.texture.get_size()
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
		label_terlewat.text = "Sampah Terlewat: %d / 7" % total_sampah_lewat
		if total_sampah_lewat >= 5:
			label_terlewat.add_theme_color_override("font_color", Color(1.0, 0.35, 0.35))
		elif total_sampah_lewat >= 3:
			label_terlewat.add_theme_color_override("font_color", Color(1.0, 0.78, 0.25))
		else:
			label_terlewat.add_theme_color_override("font_color", Color.WHITE)
	if label_diambil != null:
		var teks_combo: String = " | Combo x%d" % combo_saat_ini if combo_saat_ini >= 2 else ""
		label_diambil.text = "Skor: %d (%d sortir)%s" % [skor_saat_ini, jumlah_sampah_disortir, teks_combo]
	if label_high_score != null:
		label_high_score.text = "High Score: %d" % ScoreManager.muat_high_score()
	if label_bawaan != null:
		if jumlah_dibawa > 0 and kategori_aktif != "":
			label_bawaan.text = "Kantong: %d/5 (Sortir: %s)" % [jumlah_dibawa, kategori_aktif.to_upper()]
		else:
			label_bawaan.text = "Kantong: 0/5"

	_perbarui_preview_kantong(player)

func _siapkan_preview_kantong() -> void:
	if canvas_layer == null:
		return

	_panel_kantong = Panel.new()
	_panel_kantong.anchor_left = 1.0
	_panel_kantong.anchor_right = 1.0
	_panel_kantong.offset_left = -410.0
	_panel_kantong.offset_top = 20.0
	_panel_kantong.offset_right = -20.0
	_panel_kantong.offset_bottom = 140.0
	canvas_layer.add_child(_panel_kantong)

	var vbox := VBoxContainer.new()
	vbox.set_anchors_preset(Control.PRESET_FULL_RECT)
	vbox.offset_left = 12.0
	vbox.offset_top = 8.0
	vbox.offset_right = -12.0
	vbox.offset_bottom = -8.0
	vbox.add_theme_constant_override("separation", 6)
	_panel_kantong.add_child(vbox)

	_label_judul_kantong = Label.new()
	_label_judul_kantong.text = "Kantong Sampah (0/5)"
	_label_judul_kantong.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label_judul_kantong.add_theme_font_size_override("font_size", 16)
	vbox.add_child(_label_judul_kantong)

	var hbox := HBoxContainer.new()
	hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	hbox.add_theme_constant_override("separation", 8)
	vbox.add_child(hbox)

	_slot_ikon.clear()
	_slot_panel.clear()

	for i in range(5):
		var slot := Panel.new()
		slot.custom_minimum_size = Vector2(64.0, 64.0)

		var style := StyleBoxFlat.new()
		style.bg_color = Color(0.14, 0.16, 0.2, 0.85)
		style.set_corner_radius_all(8)
		if i == 0:
			style.border_color = Color(0.95, 0.82, 0.25, 1.0)
			style.set_border_width_all(3)
		else:
			style.border_color = Color(0.45, 0.5, 0.58, 0.7)
			style.set_border_width_all(2)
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
			_label_judul_kantong.text = "KANTONG PENUH (%d/%d)! Sortir dulu!" % [jumlah, max_kapasitas]
			_label_judul_kantong.add_theme_color_override("font_color", Color(1.0, 0.45, 0.35))
		else:
			_label_judul_kantong.text = "Kantong Sampah (%d/%d)" % [jumlah, max_kapasitas]
			_label_judul_kantong.add_theme_color_override("font_color", Color.WHITE)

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
	if total_sampah_lewat >= 5:
		return 2
	if total_sampah_lewat >= 3:
		return 1
	return 0

func _cek_akhir_permainan() -> void:
	if _permainan_selesai or total_sampah_lewat < 7:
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
	if berhasil:
		get_tree().change_scene_to_file("res://tscn/scene_berhasil.tscn")
	else:
		get_tree().change_scene_to_file("res://tscn/scene_gagal.tscn")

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

	var btn_pause := Button.new()
	btn_pause.text = "Pause (ESC)"
	btn_pause.anchor_left = 0.5
	btn_pause.anchor_right = 0.5
	btn_pause.offset_left = -75.0
	btn_pause.offset_top = 20.0
	btn_pause.offset_right = 75.0
	btn_pause.offset_bottom = 58.0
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
	panel.custom_minimum_size = Vector2(420.0, 320.0)
	center.add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.set_anchors_preset(Control.PRESET_FULL_RECT)
	vbox.offset_left = 28.0
	vbox.offset_top = 24.0
	vbox.offset_right = -28.0
	vbox.offset_bottom = -24.0
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 16)
	panel.add_child(vbox)

	var judul := Label.new()
	judul.text = "JEDA"
	judul.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	judul.add_theme_font_size_override("font_size", 36)
	vbox.add_child(judul)

	var btn_lanjut := Button.new()
	btn_lanjut.text = "Lanjutkan"
	btn_lanjut.custom_minimum_size = Vector2(220.0, 48.0)
	btn_lanjut.pressed.connect(_toggle_pause)
	vbox.add_child(btn_lanjut)

	var btn_restart := Button.new()
	btn_restart.text = "Restart"
	btn_restart.custom_minimum_size = Vector2(220.0, 48.0)
	btn_restart.pressed.connect(func() -> void:
		get_tree().paused = false
		get_tree().change_scene_to_file("res://map_desa.tscn")
	)
	vbox.add_child(btn_restart)

	var btn_menu := Button.new()
	btn_menu.text = "Menu Utama"
	btn_menu.custom_minimum_size = Vector2(220.0, 48.0)
	btn_menu.pressed.connect(func() -> void:
		get_tree().paused = false
		get_tree().change_scene_to_file("res://tscn/MainMenu.tscn")
	)
	vbox.add_child(btn_menu)

func _toggle_pause() -> void:
	if _permainan_selesai or _pause_overlay == null:
		return
	var jadi_pause: bool = not get_tree().paused
	get_tree().paused = jadi_pause
	_pause_overlay.visible = jadi_pause
