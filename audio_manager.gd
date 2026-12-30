class_name AudioManager
extends Node

## Zero-dependency procedural audio synthesizer using AudioStreamGenerator at 22050 Hz.
## Ultra-low RAM & CPU footprint for 3GB RAM Android phones.
## Synthesizes:
##   - 4-stroke single-cylinder dirt bike engine (starter crank, idle chug, throttle roar, stop)
##   - Dual-tone brassy Indian motorcycle horn
##   - Turn indicator relay click-clack
##   - Distance-modulated Indian police jeep siren
##   - Collision thud, checkpoint chime, caught sting, escape fanfare

const SAMPLE_RATE: float = 22050.0

var muted: bool = false
var _player: AudioStreamPlayer
var _playback: AudioStreamGeneratorPlayback

# Continuous synth state
var _playing: bool = false
var _engine_on: bool = false
var _rpm_ratio: float = 0.0
var _throttle: bool = false
var _horn_active: bool = false
var _police_dist: float = 999.0

var _eng_p1: float = 0.0
var _eng_p2: float = 0.0
var _eng_chug: float = 0.0
var _horn_p1: float = 0.0
var _horn_p2: float = 0.0
var _siren_p: float = 0.0
var _siren_sweep: float = 0.0

# One-shot event queue
var _fx_phase: float = 0.0
var _fx_time: float = 0.0
var _fx_duration: float = 0.0
var _fx_freq_start: float = 0.0
var _fx_freq_end: float = 0.0
var _fx_amp: float = 0.0

func _ready() -> void:
	_player = AudioStreamPlayer.new()
	var gen := AudioStreamGenerator.new()
	gen.mix_rate = SAMPLE_RATE
	gen.buffer_length = 0.08
	_player.stream = gen
	add_child(_player)
	_player.play()
	_playback = _player.get_stream_playback() as AudioStreamGeneratorPlayback

func set_muted(m: bool) -> void:
	muted = m

func set_horn(active: bool) -> void:
	_horn_active = active

func play_starter_crank() -> void:
	_trigger_fx(110.0, 220.0, 0.42, 0.22)

func play_engine_stop() -> void:
	_trigger_fx(86.0, 26.0, 0.38, 0.18)

func play_indicator_tick(on_phase: bool) -> void:
	_trigger_fx(1280.0 if on_phase else 940.0, 420.0 if on_phase else 300.0, 0.032, 0.14)

func play_collision(intensity: float = 0.7) -> void:
	_trigger_fx(125.0, 34.0, 0.19, minf(0.45, 0.18 + intensity * 0.28))

func play_checkpoint() -> void:
	_trigger_fx(523.25, 784.0, 0.28, 0.22)

func play_escape_fanfare() -> void:
	_trigger_fx(523.25, 1046.5, 0.55, 0.25)

func play_caught_sting() -> void:
	_trigger_fx(320.0, 180.0, 0.42, 0.24)

func _trigger_fx(f_start: float, f_end: float, dur: float, amp: float) -> void:
	_fx_freq_start = f_start
	_fx_freq_end = f_end
	_fx_duration = dur
	_fx_time = 0.0
	_fx_amp = amp

func update_state(playing: bool, engine_on: bool, rpm_ratio: float, throttle: bool, police_dist: float) -> void:
	_playing = playing
	_engine_on = engine_on
	_rpm_ratio = rpm_ratio
	_throttle = throttle
	_police_dist = police_dist

func _process(_delta: float) -> void:
	if _playback == null:
		return
	var frames: int = _playback.get_frames_available()
	if frames <= 0:
		return

	var inv_sr: float = 1.0 / SAMPLE_RATE
	for i in range(frames):
		var s: float = 0.0
		if not muted:
			# 1. 4-stroke dirt bike engine
			if _playing and _engine_on:
				var base_freq: float = 35.0 + _rpm_ratio * 108.0
				_eng_p1 = fmod(_eng_p1 + base_freq * inv_sr, 1.0)
				_eng_p2 = fmod(_eng_p2 + base_freq * 0.5 * inv_sr, 1.0)
				_eng_chug = fmod(_eng_chug + (9.5 + _rpm_ratio * 18.0) * inv_sr, 1.0)
				var pulse: float = 0.72 + 0.28 * sin(_eng_chug * TAU)
				var saw: float = _eng_p1 * 2.0 - 1.0
				var tri: float = absf(_eng_p2 * 4.0 - 2.0) - 1.0
				var gain: float = (0.16 if _throttle else 0.095) * pulse
				s += (saw * 0.55 + tri * 0.45) * gain

			# 2. Dual-tone Indian motorcycle horn
			if _horn_active:
				_horn_p1 = fmod(_horn_p1 + 415.0 * inv_sr, 1.0)
				_horn_p2 = fmod(_horn_p2 + 522.0 * inv_sr, 1.0)
				var h1: float = 1.0 if _horn_p1 < 0.5 else -1.0
				var h2: float = _horn_p2 * 2.0 - 1.0
				s += (h1 * 0.45 + h2 * 0.55) * 0.22

			# 3. Distance-modulated Indian police jeep siren
			if _playing and _police_dist < 135.0:
				_siren_sweep = fmod(_siren_sweep + 1.38 * inv_sr, 1.0)
				var sweep: float = _siren_sweep * 2.0 if _siren_sweep < 0.5 else (1.0 - _siren_sweep) * 2.0
				var s_freq: float = 590.0 + sweep * 460.0
				_siren_p = fmod(_siren_p + s_freq * inv_sr, 1.0)
				var closeness: float = maxf(0.0, 1.0 - _police_dist / 135.0)
				var vol: float = closeness * closeness * 0.19
				s += sin(_siren_p * TAU) * vol

			# 4. One-shot FX (starter, stop, indicator click, collision, chimes)
			if _fx_time < _fx_duration:
				var t: float = _fx_time / maxf(0.001, _fx_duration)
				var f: float = lerpf(_fx_freq_start, _fx_freq_end, t)
				_fx_phase = fmod(_fx_phase + f * inv_sr, 1.0)
				var env: float = (1.0 - t)
				s += sin(_fx_phase * TAU) * _fx_amp * env
				_fx_time += inv_sr

		s = clampf(s, -0.92, 0.92)
		_playback.push_frame(Vector2(s, s))
