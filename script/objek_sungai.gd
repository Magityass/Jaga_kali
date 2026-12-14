extends Area2D

@export var daftar_sampah: Array[Texture2D] = []
@export var ukuran_target_px: float = 56.0
@export_range(0.1, 1.0, 0.05) var rasio_terlihat: float = 0.7 # 0.7 = 70% atas terlihat, 30% bawah tenggelam

@onready var sprite: Sprite2D = $Sprite2D

var kecepatan: float = 80.0
var jenis_sampah: String = "" # organik / anorganik / residu
var sedang_diambil: bool = false
var sedang_menumpuk: bool = false
var _indeks_jalur: int = 1
var target_player: Node2D = null
var skala_normal: Vector2 = Vector2.ONE
var kursor_di_atas: bool = false
var _y_awal: float = 0.0
var _sudah_notif_lewat: bool = false
var sudah_lewat_batas: bool = false:
	set(val):
		if sudah_lewat_batas != val:
			sudah_lewat_batas = val
			if val and not sedang_diambil:
				_notifikasi_sampah_lewat()
var batas_x: float = 380.0

func _ready() -> void:
	_y_awal = position.y
	input_pickable = true

	if sprite != null:
		sprite.region_enabled = true

	if not area_entered.is_connected(_on_area_entered):
		area_entered.connect(_on_area_entered)
	if not body_entered.is_connected(_on_body_entered):
		body_entered.connect(_on_body_entered)

	_cari_batas_x()

func _cari_batas_x() -> void:
	var root_scene := get_tree().current_scene
	if root_scene == null:
		root_scene = get_tree().root

	var papan_node := root_scene.find_child("PapanPembatas", true, false)
	if papan_node is Node2D:
		batas_x = (papan_node as Node2D).global_position.x
		return

	var batas_node := root_scene.find_child("BatasSampah", true, false)
	if batas_node is Node2D:
		var col := batas_node.find_child("CollisionShape2D", true, false)
		if col is Node2D:
			batas_x = (col as Node2D).global_position.x
		else:
			batas_x = (batas_node as Node2D).global_position.x

func _on_area_entered(area: Area2D) -> void:
	if area.name == "BatasSampah" and not sudah_lewat_batas and not sedang_diambil:
		sudah_lewat_batas = true

func _notifikasi_sampah_lewat() -> void:
	if _sudah_notif_lewat:
		return
	_sudah_notif_lewat = true

	var root_scene := get_tree().current_scene
	if root_scene != null:
		if root_scene.has_method("catat_sampah_lewat"):
			root_scene.catat_sampah_lewat(self)
		elif root_scene.has_method("tambah_sampah_lewat"):
			root_scene.tambah_sampah_lewat()
		elif root_scene.has_method("_update_visual_desa"):
			root_scene._update_visual_desa()

func siapkan_sampah(kec_baru: float, indeks_jalur: int) -> void:
	kecepatan = kec_baru
	_indeks_jalur = indeks_jalur
	z_index = indeks_jalur + 1
	_y_awal = position.y

	var faktor_jalur: float = 1.0 + (float(indeks_jalur) * 0.15)

	if daftar_sampah.size() > 0 and sprite != null:
		var indeks_acak: int = randi() % daftar_sampah.size()
		var teks: Texture2D = daftar_sampah[indeks_acak]
		if teks == null:
			return

		sprite.texture = teks
		var nama_file: String = teks.resource_path.get_file().to_lower()
		tentukan_kategori(nama_file)

		var ukuran_asli: Vector2 = teks.get_size()
		sprite.region_enabled = true
		var tinggi_terpotong: float = max(1.0, ukuran_asli.y * rasio_terlihat)
		sprite.region_rect = Rect2(0.0, 0.0, ukuran_asli.x, tinggi_terpotong)

		var sisi_terpanjang: float = max(ukuran_asli.x, tinggi_terpotong)
		if sisi_terpanjang <= 0.0:
			sisi_terpanjang = 1.0

		var target_px: float = ambil_ukuran_target(nama_file)
		var skala_normalisasi: float = target_px / sisi_terpanjang
		skala_normal = Vector2.ONE * skala_normalisasi * faktor_jalur
		sprite.scale = skala_normal

		var col := get_node_or_null("CollisionShape2D") as CollisionShape2D
		if col != null and col.shape != null:
			col.shape = col.shape.duplicate()
			if col.shape is CircleShape2D:
				(col.shape as CircleShape2D).radius = max(28.0, max(ukuran_asli.x, tinggi_terpotong) * 0.5 * skala_normal.x)
			elif col.shape is RectangleShape2D:
				(col.shape as RectangleShape2D).size = (Vector2(ukuran_asli.x, tinggi_terpotong) * skala_normal).max(Vector2(48.0, 48.0))

func ambil_ukuran_target(nama_file: String) -> float:
	if "ban" in nama_file or "styrofoam" in nama_file:
		return ukuran_target_px * 1.5
	elif "botol" in nama_file or "kaleng" in nama_file or "kresek" in nama_file or "snack" in nama_file or "tempatmakan" in nama_file:
		return ukuran_target_px * 1.2
	else:
		return ukuran_target_px

func tentukan_kategori(nama_file: String) -> void:
	if "sisamknn" in nama_file:
		jenis_sampah = "organik"
	elif "botol" in nama_file or "kaleng" in nama_file or "kresek" in nama_file or "snack" in nama_file or "tempatmakan" in nama_file:
		jenis_sampah = "anorganik"
	else:
		jenis_sampah = "residu"

func _process(delta: float) -> void:
	if sedang_diambil:
		if is_instance_valid(target_player) and sprite != null:
			global_position = global_position.lerp(target_player.global_position, 14.0 * delta)
			sprite.scale = sprite.scale.lerp(Vector2.ZERO, 12.0 * delta)

			if global_position.distance_to(target_player.global_position) < 40.0:
				queue_free()
		else:
			queue_free()
		return

	position.x -= kecepatan * delta
	_y_awal += sin(Time.get_ticks_msec() * 0.004) * 0.15
	position.y = _y_awal

	if not sudah_lewat_batas and global_position.x <= batas_x:
		sudah_lewat_batas = true

	if position.x < -150.0:
		queue_free()

func _on_mouse_entered() -> void:
	if not sedang_diambil and sprite != null:
		kursor_di_atas = true
		sprite.scale = skala_normal * 1.15
		sprite.modulate = Color(1.2, 1.2, 1.2)
		Input.set_default_cursor_shape(Input.CURSOR_POINTING_HAND)

func _on_mouse_exited() -> void:
	kursor_di_atas = false
	if not sedang_diambil and sprite != null:
		sprite.scale = skala_normal
		sprite.modulate = Color.WHITE
		Input.set_default_cursor_shape(Input.CURSOR_ARROW)

func _on_body_entered(body: Node2D) -> void:
	if sedang_diambil:
		return
	if body != null and body.is_in_group("player"):
		_mulai_diambil(body)

func _input_event(_viewport: Viewport, event: InputEvent, _shape_idx: int) -> void:
	if sedang_diambil:
		return

	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		var player := get_tree().get_first_node_in_group("player") as Node2D
		_mulai_diambil(player)

func _mulai_diambil(player: Node2D) -> void:
	if sedang_diambil:
		return
	if player != null and player.has_method("kantong_penuh") and player.kantong_penuh():
		var scene_sekarang := get_tree().current_scene
		if scene_sekarang != null and scene_sekarang.has_method("tampilkan_peringatan_kantong"):
			scene_sekarang.tampilkan_peringatan_kantong()
		return
	sedang_diambil = true
	kecepatan = 0.0
	sudah_lewat_batas = false
	kursor_di_atas = false

	if sprite != null:
		sprite.modulate = Color.WHITE

	Input.set_default_cursor_shape(Input.CURSOR_ARROW)

	var col := get_node_or_null("CollisionShape2D") as CollisionShape2D
	if col != null:
		col.set_deferred("disabled", true)

	target_player = player
	if target_player != null and target_player.has_method("ambil_sampah"):
		var tex_sampah: Texture2D = sprite.texture if sprite != null else null
		if target_player.get_method_argument_count("ambil_sampah") >= 3:
			target_player.ambil_sampah(jenis_sampah, global_position, tex_sampah)
		elif target_player.get_method_argument_count("ambil_sampah") >= 2:
			target_player.ambil_sampah(jenis_sampah, global_position)
		else:
			target_player.ambil_sampah(jenis_sampah)

	var root_scene := get_tree().current_scene
	if root_scene != null and root_scene.has_method("_update_visual_desa"):
		root_scene._update_visual_desa()

func _exit_tree() -> void:
	if kursor_di_atas:
		Input.set_default_cursor_shape(Input.CURSOR_ARROW)	
