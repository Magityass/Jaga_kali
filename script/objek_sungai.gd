extends Area2D

@export var daftar_sampah: Array[Texture2D] = []
@export var ukuran_kecil: float = 48.0   # Indeks 1, 4 (tidak terlalu kecil)
@export var ukuran_sedang: float = 64.0  # Indeks 2, 3, 5, 6, 9
@export var ukuran_gede: float = 84.0    # Indeks 0, 7, 8

@onready var sprite: Sprite2D = $Sprite2D

var kecepatan: float = 80.0
var jenis_sampah: String = "" # organik / anorganik / residu
var sedang_di_drag: bool = false

func siapkan_sampah(kec_baru: float, indeks_jalur: int) -> void:
	kecepatan = kec_baru
	z_index = indeks_jalur + 1
	
	# Skala dasar per jalur (Jalur 0: 0.06, Jalur 1: 0.07, Jalur 2: 0.08)
	var skala_jalur = 0.06 + (indeks_jalur * 0.01)
	
	if daftar_sampah.size() > 0:
		var teks = daftar_sampah.pick_random()
		sprite.texture = teks
		
		var nama_file = teks.resource_path.get_file().to_lower()
		tentukan_kategori(nama_file)
		
		# Atur pengali (multiplier) ukuran khusus per objek sampah di sini:
		var pengali_ukuran = 1.0
		
		if "kaleng" in nama_file or "botol" in nama_file:
			pengali_ukuran = 1.3  # Diperbesar 30% karena bentuknya ramping
		elif "kresek" in nama_file:
			pengali_ukuran = 0.85 # Diperkecil 15% karena gambar aslinya terlalu lebar
		elif "snack" in nama_file:
			pengali_ukuran = 1.15 # Diperbesar 15%
		
		var skala_akhir = skala_jalur * pengali_ukuran
		sprite.scale = Vector2(skala_akhir, skala_akhir)
	kecepatan = kec_baru
	z_index = indeks_jalur + 1
	
	# Efek kedalaman jalur
	var faktor_jalur = 1.0 + (indeks_jalur * 0.15)
	
	if daftar_sampah.size() > 0:
		var indeks_acak = randi() % daftar_sampah.size()
		var teks = daftar_sampah[indeks_acak]
		sprite.texture = teks
		tentukan_kategori(teks.resource_path.get_file().to_lower())
		
		var target_px = ambil_ukuran_target(indeks_acak)
		var ukuran_asli = teks.get_size()
		var sisi_terpanjang = max(ukuran_asli.x, ukuran_asli.y)
		
		if sisi_terpanjang > 0:
			var skala_normalisasi = target_px / sisi_terpanjang
			sprite.scale = Vector2.ONE * skala_normalisasi * faktor_jalur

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
	if not sedang_di_drag:
		position.x -= kecepatan * delta
		position.y += sin(Time.get_ticks_msec() * 0.004) * 0.15

	if position.x < -100:
		queue_free()
