extends RefCounted

const SFX_PATHS := {
	"btn_hover": "res://assets/audio/btn_hover.wav",
	"btn_click": "res://assets/audio/btn_click.wav",
	"popup_open": "res://assets/audio/popup_open.wav",
	"popup_close": "res://assets/audio/popup_close.wav",
	"ambil_sampah": "res://assets/audio/ambil_sampah.wav",
	"sortir_benar": "res://assets/audio/sortir_benar.wav",
	"sortir_salah": "res://assets/audio/sortir_salah.wav",
	"sampah_lewat": "res://assets/audio/sampah_lewat.wav",
	"menang": "res://assets/audio/menang.wav",
	"kalah": "res://assets/audio/kalah.wav",
}

const BGM_PATHS := {
	"menu": "res://assets/audio/bgm_menu.wav",
	"game": "res://assets/audio/bgm_game.wav",
}

const BGM_NODE_NAME := "_JagaKaliBGMPlayer"

static var _cache: Dictionary = {}

static func _load_stream(path: String) -> AudioStream:
	if _cache.has(path):
		return _cache[path] as AudioStream
	if not ResourceLoader.exists(path):
		return null
	var stream := ResourceLoader.load(path) as AudioStream
	if stream != null:
		_cache[path] = stream
	return stream

static func play_sfx(tree: SceneTree, sfx_name: String, volume_db: float = 0.0, pitch_jitter: float = 0.0) -> void:
	if tree == null or tree.root == null:
		return
	var path: String = SFX_PATHS.get(sfx_name, "")
	if path == "":
		return
	var stream := _load_stream(path)
	if stream == null:
		return

	var player := AudioStreamPlayer.new()
	player.stream = stream
	player.volume_db = volume_db
	player.bus = &"Master"
	player.process_mode = Node.PROCESS_MODE_ALWAYS
	if pitch_jitter > 0.0:
		player.pitch_scale = randf_range(1.0 - pitch_jitter, 1.0 + pitch_jitter)
	player.finished.connect(player.queue_free, CONNECT_ONE_SHOT)
	player.autoplay = true
	tree.root.add_child.call_deferred(player)

static func play_bgm(tree: SceneTree, track_name: String, volume_db: float = -10.0) -> void:
	if tree == null or tree.root == null:
		return
	var path: String = BGM_PATHS.get(track_name, "")
	if path == "":
		return
	var stream := _load_stream(path)
	if stream == null:
		return

	if stream is AudioStreamWAV:
		var wav := stream as AudioStreamWAV
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = int(wav.get_length() * wav.mix_rate)

	var bgm := tree.root.get_node_or_null(BGM_NODE_NAME) as AudioStreamPlayer
	if bgm != null and bgm.stream == stream and bgm.playing:
		return

	if bgm == null:
		bgm = AudioStreamPlayer.new()
		bgm.name = BGM_NODE_NAME
		bgm.bus = &"Master"
		bgm.process_mode = Node.PROCESS_MODE_ALWAYS
		bgm.stream = stream
		bgm.volume_db = volume_db
		bgm.autoplay = true
		tree.root.add_child.call_deferred(bgm)
	else:
		bgm.stream = stream
		bgm.volume_db = volume_db
		bgm.play()

static func stop_bgm(tree: SceneTree) -> void:
	if tree == null or tree.root == null:
		return
	var bgm := tree.root.get_node_or_null(BGM_NODE_NAME) as AudioStreamPlayer
	if bgm != null:
		bgm.stop()
