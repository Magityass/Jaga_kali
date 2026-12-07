extends CharacterBody2D

@export var lurus_speed: float = 155.0
@export var acak_speed: float = 175.0

# Batas pojok kiri dan kanan
@export var left_x: float = 80.0
@export var right_x: float = 1850.0

# Posisi Y unik masing-masing camar lurus di area langit atas (lebih kecil = lebih ke atas)
@export var unik_y_2: float = 55.0
@export var unik_y_3: float = 95.0
@export var unik_y_4: float = 135.0
@export var unik_y_5: float = 175.0

# Jeda lebih lama setiap selesai satu arah (kanan->kiri atau kiri->kanan)
@export var min_leg_wait: float = 4.5
@export var max_leg_wait: float = 8.0

# Batas area bebas untuk 1 camar usil (di area langit atas)
@export var acak_min_pos: Vector2 = Vector2(90.0, 45.0)
@export var acak_max_pos: Vector2 = Vector2(1800.0, 210.0)

# Jeda lebih lama untuk camar usil supaya nggak sering berhenti
@export var acak_min_wait: float = 2.5
@export var acak_max_wait: float = 5.0
@export var arrive_distance: float = 6.0
@export var fly_anim: String = "terbang"

@onready var anim: AnimatedSprite2D = $"AnimatedSprite2D"

var _is_acak: bool = false
var _unique_y: float = 95.0
# -1.0 = jalan dari kanan ke kiri, 1.0 = jalan dari kiri ke kanan
var _dir_x: float = -1.0
var _acak_target: Vector2 = Vector2.ZERO
var _wait_timer: float = 0.0
var _rng := RandomNumberGenerator.new()

func _ready() -> void:
	_rng.randomize()
	_play_fly_anim()

	var n: String = name.to_lower()
	_is_acak = "usil" in n or "acak" in n

	if _is_acak:
		_pick_acak_target()
	else:
		var min_x: float = minf(left_x, right_x)
		var max_x: float = maxf(left_x, right_x)
		_unique_y = _get_unique_y(n)
		_dir_x = -1.0
		position = Vector2(max_x, _unique_y)
		_update_facing(_dir_x)

func _get_unique_y(n: String) -> float:
	if "2" in n:
		return unik_y_2
	elif "3" in n:
		return unik_y_3
	elif "4" in n:
		return unik_y_4
	elif "5" in n:
		return unik_y_5
	return unik_y_2

func _process(delta: float) -> void:
	_play_fly_anim()

	if _wait_timer > 0.0:
		_wait_timer -= delta
		return

	if _is_acak:
		_process_acak(delta)
	else:
		_process_lurus_loop(delta)

func _process_lurus_loop(delta: float) -> void:
	var min_x: float = minf(left_x, right_x)
	var max_x: float = maxf(left_x, right_x)
	var speed_x: float = lurus_speed if lurus_speed > 0.0 else 155.0

	position.y = _unique_y
	position.x += _dir_x * speed_x * delta
	_update_facing(_dir_x)

	if _dir_x < 0.0 and position.x <= min_x:
		position.x = min_x
		_dir_x = 1.0
		_update_facing(_dir_x)
		_wait_timer = _pick_leg_wait()
	elif _dir_x > 0.0 and position.x >= max_x:
		position.x = max_x
		_dir_x = -1.0
		_update_facing(_dir_x)
		_wait_timer = _pick_leg_wait()

func _pick_leg_wait() -> float:
	var low_w: float = maxf(0.1, minf(min_leg_wait, max_leg_wait))
	var high_w: float = maxf(low_w, maxf(min_leg_wait, max_leg_wait))
	return _rng.randf_range(low_w, high_w)

func _process_acak(delta: float) -> void:
	var speed_acak: float = acak_speed if acak_speed > 0.0 else 175.0
	var to_target: Vector2 = _acak_target - position
	var dist: float = to_target.length()

	if dist <= arrive_distance:
		position = _acak_target
		_wait_timer = _rng.randf_range(acak_min_wait, acak_max_wait)
		_pick_acak_target()
		return

	var step: float = speed_acak * delta
	if step >= dist:
		position = _acak_target
		_wait_timer = _rng.randf_range(acak_min_wait, acak_max_wait)
		_pick_acak_target()
	else:
		position += to_target.normalized() * step
		_update_facing(to_target.x)

func _pick_acak_target() -> void:
	var low_x: float = minf(acak_min_pos.x, acak_max_pos.x)
	var high_x: float = maxf(acak_min_pos.x, acak_max_pos.x)
	var low_y: float = minf(acak_min_pos.y, acak_max_pos.y)
	var high_y: float = maxf(acak_min_pos.y, acak_max_pos.y)

	_acak_target = Vector2(
		_rng.randf_range(low_x, high_x),
		_rng.randf_range(low_y, high_y)
	)
	_update_facing(_acak_target.x - position.x)

func _update_facing(dx: float) -> void:
	if anim != null and absf(dx) > 0.2:
		anim.flip_h = dx < 0.0

func _play_fly_anim() -> void:
	if anim != null and anim.sprite_frames != null and anim.sprite_frames.has_animation(fly_anim):
		anim.sprite_frames.set_animation_loop(fly_anim, true)
		if anim.animation != fly_anim or not anim.is_playing():
			anim.play(fly_anim)
