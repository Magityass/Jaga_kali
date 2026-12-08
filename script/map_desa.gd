extends Node2D

@export var scene_sampah: PackedScene

@onready var wadah_sungai: Node2D = $WadahSungai
@onready var daftar_jalur: Array[Marker2D] = [$JalurAtas, $JalurTengah, $JalurBawah]

var jalur_terakhir: int = -1

func _on_timer_sampah_timeout() -> void:
	if scene_sampah == null:
		return
	
	# Pilih jalur yang berbeda dari sampah sebelumnya agar tersebar merata
	var indeks_jalur = randi() % daftar_jalur.size()
	while indeks_jalur == jalur_terakhir:
		indeks_jalur = randi() % daftar_jalur.size()
	jalur_terakhir = indeks_jalur
	
	# Munculkan objek sampah baru di titik marker terpilih
	var sampah = scene_sampah.instantiate()
	sampah.position = daftar_jalur[indeks_jalur].position
	
	# Kecepatan arus jalur bawah dibuat sedikit lebih cepat untuk efek kedalaman
	var kecepatan_arus = 75.0 + (indeks_jalur * 15.0)
	
	wadah_sungai.add_child(sampah)
	sampah.siapkan_sampah(kecepatan_arus, indeks_jalur)
