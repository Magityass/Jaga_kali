extends Area2D

@export var daftar_sampah: Array[Texture2D] = []

@onready var sprite: Sprite2D = $Sprite2D

var kecepatan: float = 80.0
var jenis_sampah: String = "" # organik / anorganik / residu
var sedang_di_drag: bool = false

func siapkan_sampah(kec_baru: float, indeks_jalur: int) -> void:
	kecepatan = kec_baru
	z_index = indeks_jalur + 1
	
	var skala_jalur = 0.06 + (indeks_jalur * 0.01)
	sprite.scale = Vector2(skala_jalur, skala_jalur)
	
	if daftar_sampah.size() > 0:
		var teks = daftar_sampah.pick_random()
		sprite.texture = teks
		tentukan_kategori(teks.resource_path.get_file().to_lower())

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
