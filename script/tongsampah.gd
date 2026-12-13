extends Area2D

@export_enum("organik", "anorganik", "residu") var kategori: String = "organik"
@export var tinggi_target_px: float = 96.0

var _visual: Node2D = null
var _skala_normal: Vector2 = Vector2.ONE
var kursor_di_atas: bool = false
var _bounce_tween: Tween

func _ready() -> void:
	_visual = _ambil_node_visual()
	update_tampilan_tong()

func _ambil_node_visual() -> Node2D:
	var spr := get_node_or_null("Sprite2D") as Sprite2D
	if spr != null:
		return spr
	var anim_spr := get_node_or_null("AnimatedSprite2D") as AnimatedSprite2D
	if anim_spr != null:
		return anim_spr
	return null

func update_tampilan_tong() -> void:
	if _visual == null:
		_visual = _ambil_node_visual()
	if _visual == null:
		return

	var path_tekstur: String = ""
	match kategori:
		"organik":
			path_tekstur = "res://assets/env/tong sampah/Ikon Tempat Sampah Daur Ulang Hijau.png"
		"anorganik":
			path_tekstur = "res://assets/env/tong sampah/Tempat Sampah Daur Ulang Kuning.png"
		"residu":
			path_tekstur = "res://assets/env/tong sampah/Ikon Tempat Sampah Daur Ulang Merah.png"

	if _visual is Sprite2D and path_tekstur != "":
		(_visual as Sprite2D).texture = load(path_tekstur)

	_sesuaikan_ukuran_tong()

func _ambil_ukuran_tekstur_asli() -> Vector2:
	if _visual is Sprite2D:
		var spr := _visual as Sprite2D
		if spr.texture != null:
			return spr.region_rect.size if spr.region_enabled else spr.texture.get_size()
	elif _visual is AnimatedSprite2D:
		var anim_spr := _visual as AnimatedSprite2D
		if anim_spr.sprite_frames != null and anim_spr.sprite_frames.has_animation(anim_spr.animation):
			var tex := anim_spr.sprite_frames.get_frame_texture(anim_spr.animation, anim_spr.frame)
			if tex != null:
				return tex.get_size()
	return Vector2.ZERO

func _sesuaikan_ukuran_tong() -> void:
	if _visual == null:
		return

	var ukuran_asli: Vector2 = _ambil_ukuran_tekstur_asli()
	if ukuran_asli.x <= 0.0 or ukuran_asli.y <= 0.0:
		return

	var skala_faktor: float = tinggi_target_px / ukuran_asli.y
	_skala_normal = Vector2(skala_faktor, skala_faktor)
	_visual.scale = _skala_normal

	var posisi_tengah := Vector2(0.0, -tinggi_target_px * 0.5)
	_visual.position = posisi_tengah

	var col := get_node_or_null("CollisionShape2D") as CollisionShape2D
	if col != null and col.shape != null:
		col.shape = col.shape.duplicate()
		col.position = posisi_tengah
		if col.shape is RectangleShape2D:
			(col.shape as RectangleShape2D).size = ukuran_asli * _skala_normal
		elif col.shape is CircleShape2D:
			(col.shape as CircleShape2D).radius = max(ukuran_asli.x, ukuran_asli.y) * 0.5 * skala_faktor

func _on_mouse_entered() -> void:
	kursor_di_atas = true
	if _visual != null:
		_visual.modulate = Color(1.2, 1.2, 1.2)
	Input.set_default_cursor_shape(Input.CURSOR_POINTING_HAND)

func _on_mouse_exited() -> void:
	kursor_di_atas = false
	if _visual != null:
		_visual.modulate = Color.WHITE
	Input.set_default_cursor_shape(Input.CURSOR_ARROW)

func _input_event(_viewport: Viewport, event: InputEvent, _shape_idx: int) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		var player := get_tree().get_first_node_in_group("player")
		if player != null and player.has_method("buang_sampah"):
			var jumlah_dibuang: int = player.buang_sampah(kategori)
			if jumlah_dibuang > 0 and _visual != null:
				if _bounce_tween != null and _bounce_tween.is_valid():
					_bounce_tween.kill()
				_bounce_tween = create_tween()
				_bounce_tween.tween_property(_visual, "scale", _skala_normal * 1.2, 0.1)
				_bounce_tween.tween_property(_visual, "scale", _skala_normal, 0.1)

				var map := get_tree().current_scene
				if map != null and map.has_method("_update_visual_desa"):
					map._update_visual_desa()

func _exit_tree() -> void:
	if kursor_di_atas:
		Input.set_default_cursor_shape(Input.CURSOR_ARROW)
