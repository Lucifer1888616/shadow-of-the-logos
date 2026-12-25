extends Node
## Autoload: sound effects and music.

var _pool: Array[AudioStreamPlayer] = []
var _music := AudioStreamPlayer.new()
var _next := 0
var _current := ""
var _streams := {}

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_music)
	for i in 10:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_pool.append(p)

func _stream(name: String) -> AudioStream:
	if not _streams.has(name):
		_streams[name] = load("res://assets/audio/%s.ogg" % name)
	return _streams[name]

func play(name: String, pitch := 1.0, vary := 0.08) -> void:
	var v: float = Game.settings.sfx
	if v <= 0.0:
		return
	var p := _pool[_next]
	_next = (_next + 1) % _pool.size()
	p.stream = _stream(name)
	p.volume_db = linear_to_db(v)
	p.pitch_scale = pitch * randf_range(1.0 - vary, 1.0 + vary)
	p.play()

func music(name: String) -> void:
	_music.volume_db = linear_to_db(maxf(float(Game.settings.music), 0.0001))
	if name == _current:
		return
	_current = name
	var s: AudioStreamOggVorbis = _stream(name)
	s.loop = true
	_music.stream = s
	_music.play()

func refresh() -> void:
	_music.volume_db = linear_to_db(maxf(float(Game.settings.music), 0.0001))
