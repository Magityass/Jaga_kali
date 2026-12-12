extends Node2D

@export var scene_sampah: PackedScene
@export var durasi_transisi_latar: float = 0.35
@export var ukuran_target_latar: Vector2 = Vector2.ZERO # Kosongkan (0,0) untuk ikut ukuran DesaBersih

@onready var wadah_sungai: Node2D = $WadahSungai
@onready var desa_bersih: Sprite2D = $DesaBersih
@onready var desa_kotor_50: Sprite2D = $DesaKotor50
@onready var desa_kotor_100: Sprite2D = $DesaKotor100
@onready var label_terlewat: Label = $CanvasLayer/Panel/VBoxContainer/LabelTerlewat
@onready var label_diambil: Label = $CanvasLayer/Panel/VBoxContainer/LabelDiambil
@onready var daftar_jalur: Array[Marker2D] = [$JalurAtas, $JalurTengah, $JalurBawah]

const TEX_BERSIH: Texture2D = preload("res://assets/latar/desa bersihh.jpeg")
const TEX_KOTOR_50: Texture2D = preload("res://assets/latar/bg_kotor_50.png")
const TEX_KOTOR_100: Texture2D = preload("res://assets/latar/bg_kotor_100.png")

var jalur_terakhir: int = -1
var total_sampah_lewat: int = 0
var _sampah_tercatat: Dictionary = {}
var _bg_tween: Tween

func _ready() -> void:
	_siapkan_lapisan_latar()
	_update_visual_desa(true)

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

func tambah_sampah_lewat() -> void:
	total_sampah_lewat += 1
	_update_visual_desa()

func _update_visual_desa(instan: bool = false) -> void:
	_update_ui_labels()
	_update_background_transition(instan)

func _update_ui_labels() -> void:
	var jumlah_sampah_diambil: int = 0
	var player := get_tree().get_first_node_in_group("player")
	if player != null and "jumlah_sampah_terkumpul" in player:
		jumlah_sampah_diambil = int(player.jumlah_sampah_terkumpul)

	if label_terlewat != null:
		label_terlewat.text = "Sampah Terlewat: %d" % total_sampah_lewat
	if label_diambil != null:
		label_diambil.text = "Sampah Diambil: %d" % jumlah_sampah_diambil

func _update_background_transition(instan: bool = false) -> void:
	var target_50: float = 0.0
	var target_100: float = 0.0

	if total_sampah_lewat >= 10:
		target_50 = 0.0
		target_100 = 1.0
	elif total_sampah_lewat >= 5:
		target_50 = 1.0
		target_100 = 0.0
	else:
		target_50 = 0.0
		target_100 = 0.0

	if desa_kotor_50 != null and target_50 > 0.0:
		desa_kotor_50.visible = true
	if desa_kotor_100 != null and target_100 > 0.0:
		desa_kotor_100.visible = true

	if _bg_tween != null and _bg_tween.is_valid():
		_bg_tween.kill()

	if instan:
		if desa_kotor_50 != null:
			desa_kotor_50.modulate.a = target_50
			desa_kotor_50.visible = target_50 > 0.001
		if desa_kotor_100 != null:
			desa_kotor_100.modulate.a = target_100
			desa_kotor_100.visible = target_100 > 0.001
		return

	_bg_tween = create_tween()
	_bg_tween.set_parallel(true)
	_bg_tween.set_trans(Tween.TRANS_SINE)
	_bg_tween.set_ease(Tween.EASE_IN_OUT)

	if desa_kotor_50 != null:
		_bg_tween.tween_property(desa_kotor_50, "modulate:a", target_50, durasi_transisi_latar)
	if desa_kotor_100 != null:
		_bg_tween.tween_property(desa_kotor_100, "modulate:a", target_100, durasi_transisi_latar)

	_bg_tween.finished.connect(func() -> void:
		if desa_kotor_50 != null:
			desa_kotor_50.visible = target_50 > 0.001
		if desa_kotor_100 != null:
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

	var kecepatan_arus: float = 75.0 + (float(indeks_jalur) * 15.0)

	wadah_sungai.add_child(sampah)
	if sampah.has_method("siapkan_sampah"):
		sampah.siapkan_sampah(kecepatan_arus, indeks_jalur)
