extends Node
class_name VehicleAudio

const SAMPLE_RATE: float = 22050.0
const BASE_VOLUME: float = 0.12

var _player: AudioStreamPlayer
var _playback: AudioStreamGeneratorPlayback
var _phase: float = 0.0
var _speed_ratio: float = 0.0
var _throttle: float = 0.0
var _boosting: bool = false
var _muted: bool = false
var _enabled: bool = false
var _audio_available: bool = false


func _ready() -> void:
    if DisplayServer.get_name().to_lower() == "headless" or OS.has_feature("dedicated_server"):
        set_process(false)
        return

    var generator := AudioStreamGenerator.new()
    generator.mix_rate = SAMPLE_RATE
    generator.buffer_length = 0.12
    _player = AudioStreamPlayer.new()
    _player.name = "ProceduralEnginePlayer"
    _player.stream = generator
    _player.volume_db = -22.0
    add_child(_player)
    _audio_available = true
    set_process(false)


func set_engine_state(speed_ratio: float, boosting: bool, throttle: float) -> void:
    _speed_ratio = clampf(speed_ratio, 0.0, 1.0)
    _boosting = boosting
    _throttle = clampf(throttle, 0.0, 1.0)


func set_muted(muted: bool) -> void:
    _muted = muted
    if not _audio_available or not is_instance_valid(_player):
        return
    _player.volume_db = -80.0 if muted else -22.0
    if muted:
        set_process(false)
        if _player.playing:
            _player.stop()
        _playback = null
    elif _enabled:
        if not _player.playing:
            _player.play()
            _playback = _player.get_stream_playback() as AudioStreamGeneratorPlayback
        set_process(true)


func set_enabled(enabled: bool) -> void:
    if not _audio_available:
        return
    _enabled = enabled
    if enabled and not _muted:
        if not _player.playing:
            _player.play()
            _playback = _player.get_stream_playback() as AudioStreamGeneratorPlayback
        set_process(true)
    else:
        set_process(false)
        if _player.playing:
            _player.stop()
        _playback = null


func _process(_delta: float) -> void:
    if not _audio_available or not _enabled or _muted or not is_instance_valid(_playback):
        return
    var frames_available: int = _playback.get_frames_available()
    if frames_available <= 0:
        return

    var samples := PackedVector2Array()
    samples.resize(frames_available)
    var engine_frequency: float = 48.0 + _speed_ratio * 128.0 + _throttle * 14.0
    var amplitude: float = BASE_VOLUME * (0.32 + _throttle * 0.68)
    if _boosting:
        amplitude *= 1.18

    for index in range(frames_available):
        _phase += TAU * engine_frequency / SAMPLE_RATE
        if _phase >= TAU:
            _phase = fposmod(_phase, TAU)
        var tone: float = sin(_phase) * 0.68
        tone += sin(_phase * 2.0) * 0.2
        tone += sin(_phase * 3.0) * 0.08
        if _boosting:
            tone += sin(_phase * 1.35) * 0.12
        var sample: float = clampf(tone * amplitude, -0.85, 0.85)
        samples[index] = Vector2(sample, sample)
    _playback.push_buffer(samples)
