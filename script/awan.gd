extends Node2D

@export var move_speed: float = 32.0
@export var move_left_to_right: bool = true

# Batas X kiri-kanan untuk looping awan
@export var left_x: float = -220.0
@export var right_x: float = 2050.0

# Ketinggian Y di area langit paling atas (lebih kecil = lebih ke atas)
@export var min_y: float = 15.0
@export var max_y: float = 65.0

# Efek melayang naik-turun halus
@export var bob_amplitude: float = 3.0
@export var bob_speed: float = 1.2

# Nama animasi (kosongkan/biarkan otomatis ambil animasi pertama jika namanya beda)
@export var cloud_anim: String = ""

var _anim: AnimatedSprite2D = null
var _base_y: float = 35.0
var _bob_phase: float = 0.0
var _rng := RandomNumberGenerator.new()

func _ready() -> void:
	visible = true
	modulate.a = 1.0
	_rng.randomize()
	_bob_phase = _rng.randf_range(0.0, TAU)

	_anim = _find_animated_sprite(self)
	_play_cloud_anim()

	var low_y: float = minf(min_y, max_y)
	var high_y: float = maxf(min_y, max_y)
	_base_y = _rng.randf_range(low_y, high_y)

	var start_x: float = _rng.randf_range(120.0, 1200.0)
	position = Vector2(start_x, _base_y)

func _process(delta: float) -> void:
	visible = true
	_play_cloud_anim()

	var min_x: float = minf(left_x, right_x)
	var max_x: float = maxf(left_x, right_x)
	var speed: float = move_speed if move_speed > 0.0 else 32.0

	_bob_phase += bob_speed * delta
	var dir_x: float = 1.0 if move_left_to_right else -1.0
	position.x += dir_x * speed * delta
	position.y = _base_y + sin(_bob_phase) * bob_amplitude

	if move_left_to_right and position.x >= max_x:
		_wrap_to_other_side(min_x)
	elif not move_left_to_right and position.x <= min_x:
		_wrap_to_other_side(max_x)

func _wrap_to_other_side(target_x: float) -> void:
	var low_y: float = minf(min_y, max_y)
	var high_y: float = maxf(min_y, max_y)
	_base_y = _rng.randf_range(low_y, high_y)
	position = Vector2(target_x, _base_y)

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

func _play_cloud_anim() -> void:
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
