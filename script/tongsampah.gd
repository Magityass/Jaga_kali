extends Area2D

const SoundFX = preload("res://script/sound_fx.gd")

@export_enum("organik", "anorganik", "residu") var kategori: String = "organik"
@export var ukuran_target_px: Vector2 = Vector2(145.0, 175.0)
var tinggi_target_px: float = 175.0

var _visual: Node2D = null
var _skala_normal: Vector2 = Vector2.ONE
var _posisi_visual_normal: Vector2 = Vector2.ZERO
var kursor_di_atas: bool = false
var _bounce_tween: Tween
var _label_feedback: Label = null
var _feedback_tween: Tween
var _badge_kategori: PanelContainer = null
var _label_kategori: Label = null

var _zona_sortir: Area2D = null
var _lingkaran_isi: Polygon2D = null
var _lingkaran_garis: Line2D = null
var _player_di_zona: Node2D = null
var _waktu_diam: float = 0.0
var _cooldown_drop: float = 0.0
var _sudah_peringatan_salah: bool = false

func _ready() -> void:
	_visual = _ambil_node_visual()
	_siapkan_label()
	_siapkan_zona_sortir()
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
		var spr := _visual as Sprite2D
		var tex := load(path_tekstur) as Texture2D
		spr.texture = tex
		if tex != null:
			var img := tex.get_image()
			if img != null:
				var used_rect := img.get_used_rect()
				if used_rect.size.x > 0 and used_rect.size.y > 0:
					spr.region_enabled = true
					spr.region_rect = Rect2(used_rect)
				else:
					spr.region_enabled = false
			else:
				spr.region_enabled = false

	_sesuaikan_ukuran_tong()
	_perbarui_warna_zona(false)
	_perbarui_label_kategori()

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

	tinggi_target_px = ukuran_target_px.y
	var ukuran_asli: Vector2 = _ambil_ukuran_tekstur_asli()
	if ukuran_asli.x <= 0.0 or ukuran_asli.y <= 0.0:
		return

	_skala_normal = Vector2(ukuran_target_px.x / ukuran_asli.x, ukuran_target_px.y / ukuran_asli.y)
	_visual.scale = _skala_normal

	var posisi_tengah := Vector2(0.0, -ukuran_target_px.y * 0.5)
	_posisi_visual_normal = posisi_tengah
	_visual.position = posisi_tengah

	var col := get_node_or_null("CollisionShape2D") as CollisionShape2D
	if col != null and col.shape != null:
		col.shape = col.shape.duplicate()
		col.position = posisi_tengah
		if col.shape is RectangleShape2D:
			(col.shape as RectangleShape2D).size = ukuran_target_px
		elif col.shape is CircleShape2D:
			(col.shape as CircleShape2D).radius = maxf(ukuran_target_px.x, ukuran_target_px.y) * 0.5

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

func _siapkan_label() -> void:
	_label_feedback = Label.new()
	_label_feedback.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label_feedback.position = Vector2(-120.0, -tinggi_target_px - 42.0)
	_label_feedback.size = Vector2(240.0, 36.0)
	_label_feedback.add_theme_font_size_override("font_size", 24)
	_label_feedback.add_theme_color_override("font_outline_color", Color.BLACK)
	_label_feedback.add_theme_constant_override("outline_size", 5)
	_label_feedback.visible = false
	add_child(_label_feedback)

	_siapkan_label_kategori()

func _siapkan_label_kategori() -> void:
	_badge_kategori = PanelContainer.new()
	_badge_kategori.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_badge_kategori.z_index = 5
	_badge_kategori.position = Vector2(-70.0, 6.0)
	_badge_kategori.resized.connect(func() -> void:
		if _badge_kategori != null:
			_badge_kategori.position.x = -_badge_kategori.size.x * 0.5
	)

	var font_bold := SystemFont.new()
	font_bold.font_names = PackedStringArray(["Segoe UI", "Arial", "Verdana", "Sans-Serif"])
	font_bold.font_weight = 800

	_label_kategori = Label.new()
	_label_kategori.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label_kategori.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label_kategori.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_label_kategori.add_theme_font_override("font", font_bold)
	_label_kategori.add_theme_font_size_override("font_size", 18)
	_label_kategori.add_theme_color_override("font_color", Color.WHITE)
	_label_kategori.add_theme_color_override("font_outline_color", Color(0.12, 0.08, 0.04, 1.0))
	_label_kategori.add_theme_constant_override("outline_size", 4)

	_badge_kategori.add_child(_label_kategori)
	add_child(_badge_kategori)

func _perbarui_label_kategori() -> void:
	if _badge_kategori == null or _label_kategori == null:
		return

	_label_kategori.text = kategori.to_upper()

	var warna := _ambil_warna_kategori()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(warna.r * 0.78, warna.g * 0.78, warna.b * 0.78, 0.95)
	style.border_color = Color(0.15, 0.1, 0.05, 0.95)
	style.set_border_width_all(2)
	style.set_corner_radius_all(10)
	style.content_margin_left = 12.0
	style.content_margin_right = 12.0
	style.content_margin_top = 4.0
	style.content_margin_bottom = 4.0
	_badge_kategori.add_theme_stylebox_override("panel", style)
	_badge_kategori.position.x = -_badge_kategori.size.x * 0.5

func _tampilkan_feedback(teks: String, warna: Color) -> void:
	if _label_feedback == null:
		return
	if _feedback_tween != null and _feedback_tween.is_valid():
		_feedback_tween.kill()
	_label_feedback.text = teks
	_label_feedback.add_theme_color_override("font_color", warna)
	_label_feedback.position = Vector2(-110.0, -tinggi_target_px - 42.0)
	_label_feedback.modulate = Color(1.0, 1.0, 1.0, 1.0)
	_label_feedback.visible = true

	_feedback_tween = create_tween()
	_feedback_tween.set_parallel(true)
	_feedback_tween.tween_property(_label_feedback, "position:y", -tinggi_target_px - 72.0, 0.75)
	_feedback_tween.tween_property(_label_feedback, "modulate:a", 0.0, 0.75)
	_feedback_tween.finished.connect(func() -> void:
		if _label_feedback != null:
			_label_feedback.visible = false
	, CONNECT_ONE_SHOT)

func _ambil_warna_kategori() -> Color:
	match kategori:
		"organik":
			return Color(0.25, 0.85, 0.35)
		"anorganik":
			return Color(0.95, 0.80, 0.20)
		"residu":
			return Color(0.95, 0.30, 0.30)
	return Color.WHITE

func _siapkan_zona_sortir() -> void:
	_zona_sortir = Area2D.new()
	_zona_sortir.name = "ZonaSortir"
	_zona_sortir.position = Vector2(0.0, 35.0)
	_zona_sortir.z_index = -1
	_zona_sortir.input_pickable = false
	add_child(_zona_sortir)

	var col := CollisionShape2D.new()
	var shape := CircleShape2D.new()
	shape.radius = 62.0
	col.shape = shape
	_zona_sortir.add_child(col)

	var titik := PackedVector2Array()
	var radius_x: float = 72.0
	var radius_y: float = 26.0
	var segmen: int = 32
	for i in range(segmen):
		var sudut: float = (float(i) / float(segmen)) * TAU
		titik.append(Vector2(cos(sudut) * radius_x, sin(sudut) * radius_y))

	_lingkaran_isi = Polygon2D.new()
	_lingkaran_isi.polygon = titik
	_zona_sortir.add_child(_lingkaran_isi)

	_lingkaran_garis = Line2D.new()
	var titik_garis := titik.duplicate()
	titik_garis.append(titik[0])
	_lingkaran_garis.points = titik_garis
	_lingkaran_garis.width = 3.5
	_zona_sortir.add_child(_lingkaran_garis)

	_zona_sortir.body_entered.connect(_on_zona_body_entered)
	_zona_sortir.body_exited.connect(_on_zona_body_exited)
	_perbarui_warna_zona(false)

func _perbarui_warna_zona(aktif: bool) -> void:
	var dasar: Color = _ambil_warna_kategori()
	if _lingkaran_isi != null:
		_lingkaran_isi.color = Color(dasar.r, dasar.g, dasar.b, 0.42 if aktif else 0.22)
	if _lingkaran_garis != null:
		_lingkaran_garis.default_color = Color(dasar.r, dasar.g, dasar.b, 0.95 if aktif else 0.65)

func _process(delta: float) -> void:
	if _cooldown_drop > 0.0:
		_cooldown_drop -= delta

	if _player_di_zona == null or not is_instance_valid(_player_di_zona):
		return

	if _player_di_zona.has_method("sedang_terjun") and _player_di_zona.sedang_terjun():
		return
	if _player_di_zona.has_method("sedang_menaruh_ke_tong") and _player_di_zona.sedang_menaruh_ke_tong():
		return

	var sedang_diam: bool = true
	if _player_di_zona is CharacterBody2D:
		sedang_diam = (_player_di_zona as CharacterBody2D).velocity.length() < 15.0

	if sedang_diam:
		_waktu_diam += delta
		if _waktu_diam >= 0.12 and _cooldown_drop <= 0.0:
			terima_sampah_dari_player(_player_di_zona, false)
	else:
		_waktu_diam = 0.0
		_sudah_peringatan_salah = false

func _on_zona_body_entered(body: Node2D) -> void:
	if body == null or not body.is_in_group("player"):
		return
	_player_di_zona = body
	_waktu_diam = 0.0
	_sudah_peringatan_salah = false
	_perbarui_warna_zona(true)

func _on_zona_body_exited(body: Node2D) -> void:
	if body != _player_di_zona:
		return
	_player_di_zona = null
	_waktu_diam = 0.0
	_sudah_peringatan_salah = false
	_perbarui_warna_zona(false)

func _input_event(_viewport: Viewport, event: InputEvent, _shape_idx: int) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		var player := get_tree().get_first_node_in_group("player")
		if player == null:
			return
		if player.has_method("taruh_ke_tong"):
			player.taruh_ke_tong(self)
		else:
			terima_sampah_dari_player(player, true)

func _animasikan_sampah_masuk(player: Node, tex_sampah: Texture2D) -> void:
	if tex_sampah == null:
		return
	var spr := Sprite2D.new()
	spr.texture = tex_sampah
	spr.z_index = 20
	var sisi: float = max(1.0, max(tex_sampah.get_size().x, tex_sampah.get_size().y))
	var skala_awal: Vector2 = Vector2.ONE * (64.0 / sisi)
	spr.scale = skala_awal
	var pos_awal: Vector2 = (player as Node2D).global_position + Vector2(0.0, -48.0) if player is Node2D else global_position
	var pos_mulut: Vector2 = global_position + Vector2(0.0, -tinggi_target_px * 0.72)
	spr.global_position = pos_awal
	get_tree().current_scene.add_child(spr)

	var tw := spr.create_tween()
	tw.set_parallel(true)
	tw.set_trans(Tween.TRANS_QUAD)
	tw.set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(spr, "global_position", pos_mulut, 0.22)
	tw.tween_property(spr, "scale", skala_awal * 0.25, 0.22)
	tw.finished.connect(func() -> void:
		if is_instance_valid(spr):
			spr.queue_free()
	, CONNECT_ONE_SHOT)

func terima_sampah_dari_player(player: Node, dari_klik: bool = false) -> void:
	if player == null or not player.has_method("buang_sampah"):
		return

	var tex_aktif: Texture2D = null
	if player.has_method("ambil_tekstur_aktif"):
		tex_aktif = player.ambil_tekstur_aktif()

	var hasil: int = player.buang_sampah(kategori)
	if hasil > 0:
		_cooldown_drop = 0.30
		_sudah_peringatan_salah = false
		_animasikan_sampah_masuk(player, tex_aktif)
		_spawn_percikan_berhasil()
		SoundFX.play_sfx(get_tree(), "sortir_benar", -2.0, 0.06)
		var combo: int = int(player.combo_sortir) if "combo_sortir" in player else 1
		var teks_poin: String = "+%d!" % hasil if combo < 2 else "+%d (Combo x%d!)" % [hasil, combo]
		var warna_poin: Color = Color(0.45, 1.0, 0.45) if combo < 2 else Color(1.0, 0.9, 0.25)
		_tampilkan_feedback(teks_poin, warna_poin)
		if _visual != null:
			if _bounce_tween != null and _bounce_tween.is_valid():
				_bounce_tween.kill()
			_visual.position = _posisi_visual_normal
			_visual.scale = _skala_normal
			_bounce_tween = create_tween()
			_bounce_tween.tween_property(_visual, "scale", _skala_normal * 1.18, 0.1)
			_bounce_tween.tween_property(_visual, "scale", _skala_normal, 0.12)

		var map := get_tree().current_scene
		if map != null and map.has_method("_update_visual_desa"):
			map._update_visual_desa()
	elif hasil == -1:
		if not dari_klik and _sudah_peringatan_salah:
			return
		_sudah_peringatan_salah = true
		_cooldown_drop = 0.45
		var kategori_aktif: String = ""
		if player.has_method("ambil_kategori_aktif"):
			kategori_aktif = str(player.ambil_kategori_aktif())
		var info: String = "Salah! (%s)" % kategori_aktif.capitalize() if kategori_aktif != "" else "Salah Tong!"
		_tampilkan_feedback(info, Color(1.0, 0.4, 0.4))
		SoundFX.play_sfx(get_tree(), "sortir_salah", -2.0)
		if _visual != null:
			if _bounce_tween != null and _bounce_tween.is_valid():
				_bounce_tween.kill()
			_visual.position = _posisi_visual_normal
			_visual.modulate = Color(1.0, 0.45, 0.45)
			_bounce_tween = create_tween()
			_bounce_tween.tween_property(_visual, "position:x", _posisi_visual_normal.x - 8.0, 0.05)
			_bounce_tween.tween_property(_visual, "position:x", _posisi_visual_normal.x + 8.0, 0.05)
			_bounce_tween.tween_property(_visual, "position:x", _posisi_visual_normal.x, 0.05)
			_bounce_tween.tween_property(_visual, "modulate", Color(1.2, 1.2, 1.2) if kursor_di_atas else Color.WHITE, 0.1)
	else:
		if dari_klik:
			_tampilkan_feedback("Kosong!", Color(0.9, 0.9, 0.6))

func _spawn_percikan_berhasil() -> void:
	var warna_dasar: Color = _ambil_warna_kategori()
	var pos_mulut: Vector2 = global_position + Vector2(0.0, -tinggi_target_px * 0.72)
	for i in range(7):
		var partikel := ColorRect.new()
		partikel.size = Vector2(10.0, 10.0)
		partikel.pivot_offset = Vector2(5.0, 5.0)
		partikel.color = warna_dasar.lerp(Color(1.0, 0.95, 0.4), float(i % 3) * 0.35)
		partikel.z_index = 25
		partikel.global_position = pos_mulut - Vector2(5.0, 5.0)
		get_tree().current_scene.add_child(partikel)

		var sudut: float = -PI * 0.15 - (float(i) / 6.0) * (PI * 0.7) + randf_range(-0.15, 0.15)
		var jarak: float = randf_range(45.0, 85.0)
		var target_p: Vector2 = partikel.global_position + Vector2(cos(sudut), sin(sudut)) * jarak
		var tw := partikel.create_tween()
		tw.set_parallel(true)
		tw.set_trans(Tween.TRANS_QUAD)
		tw.set_ease(Tween.EASE_OUT)
		tw.tween_property(partikel, "global_position", target_p, 0.38)
		tw.tween_property(partikel, "scale", Vector2.ZERO, 0.38)
		tw.tween_property(partikel, "modulate:a", 0.0, 0.38)
		tw.finished.connect(func() -> void:
			if is_instance_valid(partikel):
				partikel.queue_free()
		, CONNECT_ONE_SHOT)

func _exit_tree() -> void:
	if kursor_di_atas:
		Input.set_default_cursor_shape(Input.CURSOR_ARROW)
