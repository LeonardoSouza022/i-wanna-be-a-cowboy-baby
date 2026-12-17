extends Node

const MUSIC_DIRECTORY := "res://Sons/Wild West Music - Harvey Carman(1)/Wild West Music - Harvey Carman/OGG/"
const MUSIC_TRACKS := {
	"menu": "Slinger Swagger (loop).ogg",
	"wave_1": "We Ride At Dawn! (loop).ogg",
	"wave_2": "Fetlocks In The Wind.ogg",
	"wave_3": "We Don't Need Railroads (loop).ogg",
	"wave_4": "Too Late To Save The Town.ogg",
	"boss": "Confronting The Man In Black.ogg",
	"victory": "Whiskey Barn Dance (loop).ogg"
}
const GUNSHOT_PATH := "res://Sons/Gun_sound.wav"
const RELOAD_SOUND_PATH := "res://Sons/Recarga.wav"
const RICOCHET_SOUND_PATH := "res://Sons/Ricochete.wav"
const DASH_SOUND_PATH := "res://Sons/dash.ogg"
const UI_CLICK_SOUND_PATH := "res://Sons/click_menu_and_esc.ogg"
const MUSIC_VOLUME_DB := -8.0
const SOUND_VOLUME_DB := -3.0

var _music_player: AudioStreamPlayer
var _stream_cache: Dictionary = {}
var _current_track := ""

func _ready() -> void:
	_music_player = AudioStreamPlayer.new()
	_music_player.process_mode = Node.PROCESS_MODE_ALWAYS
	_music_player.volume_db = MUSIC_VOLUME_DB
	add_child(_music_player)

func play_music(track_name: String) -> void:
	var filename: String = MUSIC_TRACKS.get(track_name, "")
	if filename.is_empty():
		push_error("Trilha musical desconhecida: %s" % track_name)
		return

	if _current_track == track_name and _music_player.playing:
		return

	var stream := _load_stream(MUSIC_DIRECTORY + filename)
	if stream == null:
		return

	var ogg_stream := stream as AudioStreamOggVorbis
	if ogg_stream != null:
		ogg_stream.loop = true

	_music_player.stop()
	_music_player.stream = stream
	_music_player.play()
	_current_track = track_name

func stop_music() -> void:
	_music_player.stop()
	_current_track = ""

func play_gunshot() -> void:
	play_sound(GUNSHOT_PATH)

func play_reload(max_duration: float = 0.0) -> AudioStreamPlayer:
	var player := play_sound(RELOAD_SOUND_PATH)
	if player != null and max_duration > 0.0:
		_stop_sound_after(player, max_duration)
	return player

func play_ricochet() -> void:
	play_sound(RICOCHET_SOUND_PATH)

func play_dash() -> AudioStreamPlayer:
	return play_sound(DASH_SOUND_PATH)

func play_ui_click() -> void:
	play_sound(UI_CLICK_SOUND_PATH)

func play_sound(path: String) -> AudioStreamPlayer:
	var stream := _load_stream(path)
	if stream == null:
		return null

	var player := AudioStreamPlayer.new()
	player.stream = stream
	player.process_mode = Node.PROCESS_MODE_ALWAYS
	player.volume_db = SOUND_VOLUME_DB
	add_child(player)
	player.finished.connect(player.queue_free)
	player.play()
	return player

func stop_sound(player: AudioStreamPlayer, fade_duration: float = 0.0) -> void:
	if not is_instance_valid(player) or player.is_queued_for_deletion():
		return

	if fade_duration > 0.0:
		var fade_out := player.create_tween()
		fade_out.tween_property(player, "volume_db", -40.0, fade_duration)
		fade_out.tween_callback(player.stop)
		fade_out.tween_callback(player.queue_free)
		return

	player.stop()
	player.queue_free()

func _stop_sound_after(player: AudioStreamPlayer, duration: float) -> void:
	await get_tree().create_timer(duration, true).timeout
	stop_sound(player)

func _load_stream(path: String) -> AudioStream:
	var cached_stream := _stream_cache.get(path) as AudioStream
	if cached_stream != null:
		return cached_stream

	var stream := load(path) as AudioStream
	if stream == null:
		push_error("Não foi possível carregar o áudio: %s" % path)
		return null

	_stream_cache[path] = stream
	return stream
