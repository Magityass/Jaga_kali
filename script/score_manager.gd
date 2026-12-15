extends RefCounted

const DEFAULT_HIGH_SCORE: int = 20
const SAVE_PATH: String = "user://highscore.cfg"

static var high_score: int = DEFAULT_HIGH_SCORE
static var last_score: int = 0
static var mode_lokasi: String = "desa"
static var _loaded: bool = false

static func muat_high_score() -> int:
	if _loaded:
		return high_score
	_loaded = true
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) == OK:
		high_score = int(cfg.get_value("score", "high_score", DEFAULT_HIGH_SCORE))
	else:
		high_score = DEFAULT_HIGH_SCORE
	return high_score

static func simpan_high_score(nilai: int) -> void:
	high_score = nilai
	_loaded = true
	var cfg := ConfigFile.new()
	cfg.set_value("score", "high_score", high_score)
	cfg.save(SAVE_PATH)

static func reset_high_score() -> int:
	simpan_high_score(DEFAULT_HIGH_SCORE)
	return high_score
