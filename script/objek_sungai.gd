extends Area2D

@export var daftar_sampah: Array[Texture2D] = []
@export var ukuran_kecil: float = 48.0   # Indeks 1, 4
@export var ukuran_sedang: float = 64.0  # Indeks 2, 3, 5, 6, 9
@export var ukuran_gede: float = 84.0    # Indeks 0, 7, 8
@export_range(0.1, 1.0, 0.05) var rasio_terlihat: float = 0.7 # 0.7 = 70% atas terlihat, 30% (0.3) bawah tenggelam

@onready var sprite: Sprite2D = $Sprite2D

var kecepatan: float = 80.0
var jenis_sampah: String = "" # organik / anorganik / residu
var sedang_diambil: bool = false
var target_player: Node2D = null
var skala_normal: Vector2 = Vector2.ONE
var kursor_di_atas: bool = false

func _ready() -> void:
	if sprite != null:
		sprite.region_enabled = true

func siapkan_sampah(kec_baru: float, indeks_jalur: int) -> void:
	kecepatan = kec_baru
	z_index = indeks_jalur + 1
	
	# Efek kedalaman jalur
	var faktor_jalur = 1.0 + (indeks_jalur * 0.15)
	
	if daftar_sampah.size() > 0:
		var indeks_acak = randi() % daftar_sampah.size()
		var teks = daftar_sampah[indeks_acak]
		sprite.texture = teks
		tentukan_kategori(teks.resource_path.get_file().to_lower())
		
		var ukuran_asli = teks.get_size()
		# Potong 30% (0.3) bagian bawah -> ambil 70% (0.7) bagian atas
		sprite.region_enabled = true
		var tinggi_terpotong = ukuran_asli.y * rasio_terlihat
		sprite.region_rect = Rect2(0.0, 0.0, ukuran_asli.x, tinggi_terpotong)
		
		var sisi_terpanjang = max(ukuran_asli.x, tinggi_terpotong)
		var target_px = ambil_ukuran_target(indeks_acak)
		
		if sisi_terpanjang > 0:
			var skala_normalisasi = target_px / sisi_terpanjang
			skala_normal = Vector2.ONE * skala_normalisasi * faktor_jalur
			sprite.scale = skala_normal

func ambil_ukuran_target(indeks: int) -> float:
	match indeks:
		0, 7, 8:
			return ukuran_gede
		2, 3, 5, 6, 9:
			return ukuran_sedang
		_:
			return ukuran_kecil

func tentukan_kategori(nama_file: String) -> void:
	if "sisamknn" in nama_file:
		jenis_sampah = "organik"
	elif "botol" in nama_file or "kaleng" in nama_file or "kresek" in nama_file or "snack" in nama_file or "tempatmakan" in nama_file:
		jenis_sampah = "anorganik"
	else:
		jenis_sampah = "residu"

func _process(delta: float) -> void:
	if sedang_diambil:
		if is_instance_valid(target_player):
			# Sampah meluncur cepat ke arah Erin dan mengecil masuk ke tas
			global_position = global_position.lerp(target_player.global_position, 14.0 * delta)
			sprite.scale = sprite.scale.lerp(Vector2.ZERO, 12.0 * delta)
			
			if global_position.distance_to(target_player.global_position) < 40.0:
				queue_free()
		else:
			# Kalau node player tidak ketemu, langsung hapus saja biar tidak nyangkut
			queue_free()
		return

	# Gerakan mengalir normal ke kiri
	position.x -= kecepatan * delta
	position.y += sin(Time.get_ticks_msec() * 0.004) * 0.15

	if position.x < -150:
		queue_free()

func _on_mouse_entered() -> void:
	if not sedang_diambil:
		kursor_di_atas = true
		sprite.scale = skala_normal * 1.15
		sprite.modulate = Color(1.2, 1.2, 1.2)
		Input.set_default_cursor_shape(Input.CURSOR_POINTING_HAND)

func _on_mouse_exited() -> void:
	kursor_di_atas = false
	if not sedang_diambil:
		sprite.scale = skala_normal
		sprite.modulate = Color.WHITE
		Input.set_default_cursor_shape(Input.CURSOR_ARROW)

func _input_event(_viewport: Viewport, event: InputEvent, _shape_idx: int) -> void:
	if sedang_diambil:
		return
		
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		sedang_diambil = true
		kursor_di_atas = false
		sprite.modulate = Color.WHITE
		Input.set_default_cursor_shape(Input.CURSOR_ARROW)
		
		# Matikan collision agar sampah yang sedang meluncur tidak menghalangi klik sampah lain
		$CollisionShape2D.set_deferred("disabled", true)
		
		target_player = get_tree().get_first_node_in_group("player")
		if target_player != null and target_player.has_method("ambil_sampah"):
			target_player.ambil_sampah(jenis_sampah)

func _exit_tree() -> void:
	if kursor_di_atas:
		Input.set_default_cursor_shape(Input.CURSOR_ARROW)
