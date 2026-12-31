extends Node

const SFX_POOL_SIZE: int = 16
const MUSIC_MENU_PATH := "res://assets/audio/music/meadow_tale.ogg"
const MUSIC_GAMEPLAY_PATH := "res://assets/audio/music/meadow_puzzle.ogg"
const MUSIC_JUNGLE_MENU_PATH := "res://assets/audio/music/jungle_canopy.ogg"
const MUSIC_JUNGLE_GAMEPLAY_PATH := "res://assets/audio/music/jungle_temple_steps.ogg"
const MUSIC_JUNGLE_BOSS_PATH := "res://assets/audio/music/jungle_temple_gold.ogg"
const MUSIC_VOLUME_DB := -6.0

const SFX_PATHS := {
	"bee": "res://assets/audio/sfx/bee.ogg",
	"lizard_run": "res://assets/audio/sfx/lizard_run.ogg",
	"bomb": "res://assets/audio/sfx/bomb.ogg",
	"crate_hit": "res://assets/audio/sfx/crate_hit.ogg",
	"drawer_open": "res://assets/audio/sfx/drawer_open.ogg",
	"frog_croak": "res://assets/audio/sfx/frog_croak.ogg",
	"grass_pop": "res://assets/audio/sfx/grass_pop.ogg",
	"invalid_swap": "res://assets/audio/sfx/invalid_swap.ogg",
	"lose": "res://assets/audio/sfx/lose.ogg",
	"match": "res://assets/audio/sfx/match.ogg",
	"multiball": "res://assets/audio/sfx/multiball.ogg",
	"rocket": "res://assets/audio/sfx/rocket.ogg",
	"swap": "res://assets/audio/sfx/swap.ogg",
	"ui_click": "res://assets/audio/sfx/ui_click.ogg",
	"win": "res://assets/audio/sfx/win.ogg",
}

var _music_player: AudioStreamPlayer
var _sfx_players: Array[AudioStreamPlayer] = []
var _next_sfx_idx: int = 0
var _current_music_path: String = ""
var _sfx_cache: Dictionary = {}


func _ready() -> void:
	_music_player = AudioStreamPlayer.new()
	_music_player.bus = &"Music"
	_music_player.volume_db = MUSIC_VOLUME_DB
	add_child(_music_player)

	for i in SFX_POOL_SIZE:
		var player := AudioStreamPlayer.new()
		player.bus = &"SFX"
		add_child(player)
		_sfx_players.append(player)


func play_music(stream: AudioStream, restart_if_same: bool = false) -> void:
	if stream == null:
		return
	if _music_player.stream == stream and _music_player.playing and not restart_if_same:
		return
	_music_player.stream = stream
	_music_player.play()


func stop_music() -> void:
	if _music_player != null:
		_music_player.stop()
	_current_music_path = ""


func play_music_path(path: String, restart_if_same: bool = false) -> void:
	if path == _current_music_path and _music_player.playing and not restart_if_same:
		return
	var stream := ResourceLoader.load(path)
	if stream is AudioStreamOggVorbis:
		stream.loop = true
	_current_music_path = path
	play_music(stream, restart_if_same)


func play_menu_music(biome_id: int = 1) -> void:
	if biome_id == 2:
		play_music_path(MUSIC_JUNGLE_MENU_PATH)
	else:
		play_music_path(MUSIC_MENU_PATH)


func play_gameplay_music(biome_id: int = 1, is_boss: bool = false) -> void:
	if biome_id == 2:
		play_music_path(MUSIC_JUNGLE_BOSS_PATH if is_boss else MUSIC_JUNGLE_GAMEPLAY_PATH)
	else:
		play_music_path(MUSIC_GAMEPLAY_PATH)


func play_sfx(stream: AudioStream, pitch_scale: float = 1.0, volume_db: float = 0.0) -> void:
	if stream == null or _sfx_players.is_empty():
		return
	var player: AudioStreamPlayer = null
	for candidate in _sfx_players:
		if not candidate.playing:
			player = candidate
			break
	if player == null:
		player = _sfx_players[_next_sfx_idx]
		_next_sfx_idx = (_next_sfx_idx + 1) % _sfx_players.size()
	player.stream = stream
	player.pitch_scale = maxf(0.1, pitch_scale)
	player.volume_db = volume_db
	player.play()


func play_cascade_sfx(stream: AudioStream, cascade_step: int, volume_db: float = 0.0) -> void:
	play_sfx(stream, 1.0 + 0.1 * float(maxi(0, cascade_step)), volume_db)


func _get_sfx_stream(sfx_id: String) -> AudioStream:
	if _sfx_cache.has(sfx_id):
		return _sfx_cache[sfx_id] as AudioStream
	if not SFX_PATHS.has(sfx_id):
		return null
	var path: String = str(SFX_PATHS[sfx_id])
	var stream := ResourceLoader.load(path) as AudioStream
	_sfx_cache[sfx_id] = stream
	return stream


func play_sfx_id(sfx_id: String, pitch_scale: float = 1.0, volume_db: float = 0.0) -> void:
	var stream := _get_sfx_stream(sfx_id)
	play_sfx(stream, pitch_scale, volume_db)


func play_cascade_sfx_id(sfx_id: String, cascade_step: int, volume_db: float = 0.0) -> void:
	var stream := _get_sfx_stream(sfx_id)
	play_cascade_sfx(stream, cascade_step, volume_db)
