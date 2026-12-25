extends Node

const SFX_POOL_SIZE: int = 8

var _music_player: AudioStreamPlayer
var _sfx_players: Array[AudioStreamPlayer] = []
var _next_sfx_idx: int = 0


func _ready() -> void:
	_music_player = AudioStreamPlayer.new()
	_music_player.bus = &"Music"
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
