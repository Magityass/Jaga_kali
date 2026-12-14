extends Node2D

@export var move_speed: float = 32.0
@export var move_left_to_right: bool = true

# Batas X kiri-kanan untuk looping awan
@export var left_x: float = -220.0
@export var right_x: float = 2050.0

# Ketinggian Y di area langit paling atas (lebih kecil = lebih ke atas)
@export var min_y: float = 75.0
@export var max_y: float = 135.0

# Efek melayang naik-turun halus
@export var bob_amplitude: float = 3.0
@export var bob_speed: float = 1.2

# Nama animasi (kosongkan/biarkan otomatis ambil animasi pertama jika namanya beda)
@export var cloud_anim: String = ""

var _anim: AnimatedSprite2D = null
var _base_y: float = 35.0
var _bob_phase: float = 0.0
var _drift_speed: float = 32.0
var _base_scale: Vector2 = Vector2.ONE
var _base_alpha: float = 0.92
var _bob_amp: float = 5.0
var _rng := RandomNumberGenerator.new()

func _ready() -> void:
	visible = true
	z_as_relative = false
	z_index = 5
	_rng.randomize()
	_bob_phase = _rng.randf_range(0.0, TAU)

	_anim = _find_animated_sprite(self)
	_acak_tampilan_awan()
	_play_cloud_anim(true)

	var low_y: float = minf(min_y, max_y)
	var high_y: float = maxf(min_y, max_y)
	_base_y = _rng.randf_range(low_y, high_y)

	var start_x: float = _rng.randf_range(120.0, 1750.0)
	global_position = Vector2(start_x, _base_y)
	_perbarui_fade_tepi()

func _acak_tampilan_awan() -> void:
	var faktor_skala: float = _rng.randf_range(0.45, 0.70)
	_base_scale = Vector2(faktor_skala, faktor_skala)
	scale = _base_scale
	_drift_speed = (move_speed if move_speed > 0.0 else 32.0) * _rng.randf_range(0.7, 1.35)
	_base_alpha = _rng.randf_range(0.78, 0.96)
	_bob_amp = maxf(bob_amplitude, 3.0) * _rng.randf_range(1.1, 1.9)
	if _anim != null:
		_anim.speed_scale = _rng.randf_range(0.55, 0.9)

func _perbarui_fade_tepi() -> void:
	var min_x: float = minf(left_x, right_x)
	var max_x: float = maxf(left_x, right_x)
	var fade_jarak: float = 180.0
	var alpha_kiri: float = clampf((global_position.x - min_x) / fade_jarak, 0.0, 1.0)
	var alpha_kanan: float = clampf((max_x - global_position.x) / fade_jarak, 0.0, 1.0)
	modulate.a = _base_alpha * minf(alpha_kiri, alpha_kanan)

func _process(delta: float) -> void:
	visible = true
	_play_cloud_anim(false)

	var min_x: float = minf(left_x, right_x)
	var max_x: float = maxf(left_x, right_x)

	_bob_phase += bob_speed * delta
	var dir_x: float = 1.0 if move_left_to_right else -1.0
	global_position.x += dir_x * _drift_speed * delta
	global_position.y = _base_y + sin(_bob_phase) * _bob_amp + cos(_bob_phase * 0.45) * (_bob_amp * 0.35)

	# Efek bernapas lembut dan kemiringan halus mengikuti angin
	var napas_x: float = 1.0 + sin(_bob_phase * 0.7) * 0.03
	var napas_y: float = 1.0 + cos(_bob_phase * 0.7) * 0.025
	scale = Vector2(_base_scale.x * napas_x, _base_scale.y * napas_y)
	rotation = sin(_bob_phase * 0.5) * 0.025
	_perbarui_fade_tepi()

	if move_left_to_right and global_position.x >= max_x:
		_wrap_to_other_side(min_x)
	elif not move_left_to_right and global_position.x <= min_x:
		_wrap_to_other_side(max_x)

func _wrap_to_other_side(target_x: float) -> void:
	var low_y: float = minf(min_y, max_y)
	var high_y: float = maxf(min_y, max_y)
	_base_y = _rng.randf_range(low_y, high_y)
	_acak_tampilan_awan()
	global_position = Vector2(target_x, _base_y)
	_perbarui_fade_tepi()

func _find_animated_sprite(root: Node) -> AnimatedSprite2D:
	var direct := root.get_node_or_null("animasi")
	if direct is AnimatedSprite2D:
		return direct as AnimatedSprite2D
	for child in root.get_children():
		if child is AnimatedSprite2D:
			return child as AnimatedSprite2D
		var found := _find_animated_sprite(child)
		if found != null:
			return found
	return null

func _play_cloud_anim(acak_frame: bool = false) -> void:
	if _anim == null:
		_anim = _find_animated_sprite(self)
	if _anim == null or _anim.sprite_frames == null:
		return

	var anim_name: String = cloud_anim.strip_edges()
	if anim_name == "" or not _anim.sprite_frames.has_animation(anim_name):
		var names: PackedStringArray = _anim.sprite_frames.get_animation_names()
		if names.size() > 0:
			anim_name = names[0]
		else:
			return

	_anim.sprite_frames.set_animation_loop(anim_name, true)
	if _anim.animation != anim_name or not _anim.is_playing():
		_anim.play(anim_name)
		if acak_frame:
			var total_frame: int = _anim.sprite_frames.get_frame_count(anim_name)
			if total_frame > 0:
				_anim.frame = _rng.randi() % total_frame
