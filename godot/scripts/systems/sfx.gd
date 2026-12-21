class_name Sfx
extends Node
## 原創即時合成音效，不打包外部音檔。
## 每層是 [波形, 起始頻率, 結束頻率, 毫秒, 音量, 延遲毫秒]；noise 的頻率是帶通中心頻率。

const SAMPLE_RATE := 44100
const POOL_SIZE := 12
const OUTPUT_SCALE := 0.8

const LAYERS := {
	"jump": [["triangle", 330.0, 520.0, 120.0, 0.12, 0.0]],
	"dash": [["noise", 1800.0, 700.0, 160.0, 0.16, 0.0]],
	"swing": [["noise", 2600.0, 1200.0, 90.0, 0.1, 0.0]],
	"hit": [["square", 220.0, 110.0, 70.0, 0.08, 0.0], ["noise", 900.0, 900.0, 80.0, 0.14, 0.0]],
	"finisher": [["square", 180.0, 70.0, 140.0, 0.1, 0.0], ["noise", 700.0, 700.0, 160.0, 0.2, 0.0],
		["sine", 880.0, 660.0, 180.0, 0.05, 30.0]],
	"shellBreak": [["noise", 3000.0, 900.0, 260.0, 0.2, 0.0], ["triangle", 1200.0, 300.0, 260.0, 0.08, 0.0]],
	"hurt": [["sawtooth", 300.0, 140.0, 180.0, 0.1, 0.0], ["noise", 500.0, 500.0, 120.0, 0.12, 0.0]],
	"fall": [["sine", 440.0, 110.0, 900.0, 0.12, 0.0]],
	"lamp": [["sine", 523.0, 523.0, 600.0, 0.08, 0.0], ["sine", 784.0, 784.0, 700.0, 0.06, 120.0],
		["sine", 1047.0, 1047.0, 800.0, 0.04, 240.0]],
	"sand": [["sine", 1320.0, 1760.0, 90.0, 0.05, 0.0]],
	"shard": [["triangle", 988.0, 1318.0, 110.0, 0.06, 0.0]],
	# 暮鐘（月下鳴鐘的 ending 音：低音長鳴＋兩個泛音）
	"bell": [["sine", 132.0, 131.0, 3600.0, 0.3, 0.0], ["sine", 263.0, 262.0, 2600.0, 0.14, 310.0],
		["sine", 393.0, 392.0, 2200.0, 0.1, 610.0]],
	"recover": [["sine", 660.0, 990.0, 260.0, 0.07, 0.0], ["sine", 990.0, 1320.0, 300.0, 0.05, 140.0]],
	"telegraph": [["sine", 110.0, 150.0, 380.0, 0.1, 0.0]],
	"slam": [["sine", 90.0, 40.0, 420.0, 0.25, 0.0], ["noise", 240.0, 240.0, 380.0, 0.22, 0.0]],
	"rock": [["noise", 400.0, 400.0, 220.0, 0.16, 0.0], ["sine", 120.0, 60.0, 200.0, 0.1, 0.0]],
	"mist": [["noise", 600.0, 1400.0, 700.0, 0.12, 0.0]],
	"charge": [["noise", 300.0, 800.0, 500.0, 0.18, 0.0], ["sawtooth", 70.0, 110.0, 460.0, 0.06, 0.0]],
	"volley": [["triangle", 700.0, 300.0, 160.0, 0.06, 0.0]],
	"bossDown": [["sine", 196.0, 98.0, 1600.0, 0.18, 0.0], ["noise", 260.0, 260.0, 1400.0, 0.16, 0.0],
		["sine", 392.0, 392.0, 1800.0, 0.05, 900.0]],
	"ability": [["sine", 523.0, 523.0, 500.0, 0.06, 0.0], ["sine", 659.0, 659.0, 500.0, 0.06, 160.0],
		["sine", 784.0, 784.0, 700.0, 0.06, 320.0], ["sine", 1047.0, 1047.0, 900.0, 0.05, 480.0]],
	"wallBreak": [["noise", 500.0, 500.0, 360.0, 0.24, 0.0], ["square", 150.0, 60.0, 260.0, 0.08, 0.0]],
	"zip": [["triangle", 300.0, 1100.0, 200.0, 0.07, 0.0], ["noise", 2000.0, 2000.0, 160.0, 0.06, 0.0]],
	"splash": [["noise", 1200.0, 400.0, 300.0, 0.16, 0.0]],
	"menu": [["sine", 660.0, 660.0, 90.0, 0.05, 0.0]],
}

var _cache := {}
var _players: Array[AudioStreamPlayer] = []
var _next := 0


func _ready() -> void:
	GameSettings.apply_audio()
	for i in POOL_SIZE:
		var player := AudioStreamPlayer.new()
		player.bus = "SFX"
		add_child(player)
		_players.append(player)


func play(id: String, volume: float = 1.0) -> void:
	if volume <= 0.0 or not LAYERS.has(id) or _players.is_empty():
		return
	var stream := stream_for(id)
	if stream == null:
		return
	var player := _free_player()
	player.stream = stream
	player.volume_db = linear_to_db(volume)
	player.play()


func stream_for(id: String) -> AudioStreamWAV:
	if not _cache.has(id):
		_cache[id] = synthesize(id)
	return _cache.get(id)


func _free_player() -> AudioStreamPlayer:
	for player in _players:
		if not player.playing:
			return player
	var player := _players[_next % _players.size()]
	_next += 1
	return player


static func ids() -> Array:
	return LAYERS.keys()


## 把一組音層混成 44.1 kHz、16 位元、單聲道的 AudioStreamWAV；同一份參數永遠得到同一段音訊。
static func synthesize(id: String) -> AudioStreamWAV:
	if not LAYERS.has(id):
		return null
	var layers: Array = LAYERS[id]
	var total_ms := 0.0
	for layer: Array in layers:
		total_ms = maxf(total_ms, float(layer[5]) + float(layer[3]))
	var count := int(ceil(total_ms * SAMPLE_RATE / 1000.0)) + 32
	var mix := PackedFloat32Array()
	mix.resize(count)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(id) & 0x7fffffff
	for layer: Array in layers:
		_mix_layer(mix, layer, rng)
	var data := PackedByteArray()
	data.resize(count * 2)
	for i in count:
		var sample := int(clampf(mix[i] * OUTPUT_SCALE, -1.0, 1.0) * 32767.0)
		data.encode_s16(i * 2, sample)
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = SAMPLE_RATE
	stream.stereo = false
	stream.data = data
	return stream


static func _mix_layer(mix: PackedFloat32Array, layer: Array, rng: RandomNumberGenerator) -> void:
	var wave := String(layer[0])
	var freq_from := maxf(20.0, float(layer[1]))
	var freq_to := maxf(20.0, float(layer[2]))
	var ms := maxf(1.0, float(layer[3]))
	var gain := float(layer[4])
	var delay_ms := maxf(0.0, float(layer[5]))
	var start := int(round(delay_ms * SAMPLE_RATE / 1000.0))
	var n := maxi(1, int(round(ms * SAMPLE_RATE / 1000.0)))
	var attack := maxf(1.0, minf(0.012, ms / 4000.0) * SAMPLE_RATE)
	var phase := 0.0
	var svf_low := 0.0
	var svf_band := 0.0
	for i in n:
		var at := start + i
		if at >= mix.size():
			break
		var u := float(i) / float(n)
		var freq := freq_from * pow(freq_to / freq_from, u)
		var sample := 0.0
		if wave == "noise":
			var noise := rng.randf_range(-1.0, 1.0)
			var f := 2.0 * sin(PI * clampf(freq, 20.0, SAMPLE_RATE * 0.45) / SAMPLE_RATE)
			svf_low += f * svf_band
			var high := noise - svf_low - svf_band / 1.4
			svf_band += f * high
			sample = svf_band * 1.8
		else:
			phase += freq / SAMPLE_RATE
			phase -= floorf(phase)
			var s := sin(TAU * phase)
			match wave:
				"triangle":
					sample = 2.0 / PI * asin(s)
				"square":
					sample = 1.0 if s >= 0.0 else -1.0
				"sawtooth":
					sample = 2.0 * phase - 1.0
				_:
					sample = s
		var envelope := minf(1.0, float(i) / attack) * exp(-5.0 * u)
		mix[at] += sample * gain * envelope
