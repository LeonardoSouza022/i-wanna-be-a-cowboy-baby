extends Node

signal score_changed(new_score: int)
signal phrase_triggered(phrase: String, milestone: int)
signal bounty_completed(points: int)
signal kill_meter_changed(current: int, maximum: int)

const SAVE_PATH := "user://save.cfg"
const SAVE_SECTION := "scores"
const BEST_SCORE_KEY := "best_score"
const ENEMY_POINTS := 10
const BOUNTY_POINTS := 30
const KILL_METER_MAX := 6
const HEAL_COST := 6
const INSTANT_RELOAD_COST := 6
const PHRASES := [
	"GUGU DADA! (EU VOU TE MATAR!)",
	"[PLACEHOLDER 2]",
	"[PLACEHOLDER 3]",
	"[PLACEHOLDER 4]",
	"[PLACEHOLDER 5]",
	"[PLACEHOLDER 6]",
	"[PLACEHOLDER 7]",
	"[PLACEHOLDER 8]",
	"[PLACEHOLDER 9]",
	"[PLACEHOLDER 10]"
]

var score := 0
var best_score := 0
var kill_meter := 0
var _next_phrase_score := 100
var _phrase_count := 0

func _ready() -> void:
	var config := ConfigFile.new()
	var load_error := config.load(SAVE_PATH)
	if load_error == ERR_FILE_NOT_FOUND:
		return
	if load_error != OK:
		push_error("Não foi possível carregar o recorde: %s" % error_string(load_error))
		return

	best_score = maxi(0, int(config.get_value(SAVE_SECTION, BEST_SCORE_KEY, 0)))

func reset() -> void:
	score = 0
	kill_meter = 0
	_next_phrase_score = 100
	_phrase_count = 0
	kill_meter_changed.emit(kill_meter, KILL_METER_MAX)

func save_best_score(final_score: int) -> bool:
	if final_score <= best_score:
		return false

	var config := ConfigFile.new()
	var load_error := config.load(SAVE_PATH)
	if load_error != OK and load_error != ERR_FILE_NOT_FOUND:
		push_error("Não foi possível carregar o arquivo de recorde: %s" % error_string(load_error))
		return false

	config.set_value(SAVE_SECTION, BEST_SCORE_KEY, final_score)
	var save_error := config.save(SAVE_PATH)
	if save_error != OK:
		push_error("Não foi possível salvar o recorde: %s" % error_string(save_error))
		return false

	best_score = final_score
	return true

func add_enemy_score() -> void:
	add_score(ENEMY_POINTS)
	add_kill_charge()

func add_kill_charge() -> void:
	if kill_meter >= KILL_METER_MAX:
		return

	kill_meter += 1
	kill_meter_changed.emit(kill_meter, KILL_METER_MAX)

func spend_kill_charges(amount: int) -> bool:
	if amount <= 0:
		push_error("A quantidade de cargas gasta precisa ser positiva.")
		return false
	if kill_meter < amount:
		return false

	kill_meter -= amount
	kill_meter_changed.emit(kill_meter, KILL_METER_MAX)
	return true

func add_bounty_score() -> void:
	add_score(BOUNTY_POINTS)
	bounty_completed.emit(BOUNTY_POINTS)

func add_score(points: int) -> void:
	if points <= 0:
		return

	var previous_score := score
	score += points
	score_changed.emit(score)

	while score >= _next_phrase_score and previous_score < _next_phrase_score:
		_trigger_phrase(_next_phrase_score)
		_next_phrase_score *= 2

func _trigger_phrase(milestone_score: int) -> void:
	var phrase: String = PHRASES[_phrase_count % PHRASES.size()]
	_phrase_count += 1
	phrase_triggered.emit(phrase, milestone_score)
