extends Area2D

@export_enum("organik", "anorganik", "residu") var kategori: String = "organik"
@export var ukuran_seragam: Vector2 = Vector2.ONE

@onready var sprite: Sprite2D = $Sprite2D

var kursor_di_atas: bool = false

func _ready() -> void:
	if sprite != null:
		sprite.scale = ukuran_seragam
		update_tampilan_tong()

func update_tampilan_tong() -> void:
	match kategori:
		"organik":
			sprite.texture = load("res://assets/env/tong sampah/Ikon Tempat Sampah Daur Ulang Hijau.png")
		"anorganik":
			sprite.texture = load("res://assets/env/tong sampah/Tempat Sampah Daur Ulang Kuning.png")
		"residu":
			sprite.texture = load("res://assets/env/tong sampah/Ikon Tempat Sampah Daur Ulang Merah.png")

func _on_mouse_entered() -> void:
	kursor_di_atas = true
	sprite.modulate = Color(1.2, 1.2, 1.2)
	Input.set_default_cursor_shape(Input.CURSOR_POINTING_HAND)

func _on_mouse_exited() -> void:
	kursor_di_atas = false
	sprite.modulate = Color.WHITE
	Input.set_default_cursor_shape(Input.CURSOR_ARROW)

func _input_event(_viewport: Viewport, event: InputEvent, _shape_idx: int) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		var player = get_tree().get_first_node_in_group("player")
		if player != null and player.has_method("buang_sampah"):
			var jumlah_dibuang = player.buang_sampah(kategori)
			if jumlah_dibuang > 0:
				var tw = create_tween()
				tw.tween_property(sprite, "scale", ukuran_seragam * 1.2, 0.1)
				tw.tween_property(sprite, "scale", ukuran_seragam, 0.1)
				
				var map = get_tree().current_scene
				if map != null and map.has_method("_update_visual_desa"):
					map._update_visual_desa()

func _exit_tree() -> void:
	if kursor_di_atas:
		Input.set_default_cursor_shape(Input.CURSOR_ARROW)
