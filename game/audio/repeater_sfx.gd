extends RefCounted
## Efeitos originais da central do repetidor (WP-12B), sintetizados em código: sem arquivos nem licenças.

const RATE: int = 22050

static var _cache: Dictionary = {}


## Gerador funcionando, em loop: explosões graves repetidas com um zumbido elétrico por cima.
static func hum() -> AudioStreamWAV:
	return _stream("hum", 1.0, true, func(t: float, noise: float) -> float:
		var firing: float = pow(1.0 - fposmod(t * 24.0, 1.0), 3.0)
		return firing * (0.5 * sin(TAU * 62.0 * t) + 0.28 * noise) + 0.1 * sin(TAU * 120.0 * t) + 0.04 * sin(TAU * 240.0 * t))


## Conector assentando: um estalo seco e curto.
static func plug() -> AudioStreamWAV:
	return _stream("plug", 0.22, false, func(t: float, noise: float) -> float:
		var snap: float = exp(-t * 60.0) * (0.55 * noise + 0.45 * sin(TAU * 1450.0 * t))
		var seat: float = exp(-maxf(t - 0.07, 0.0) * 40.0) * 0.7 * sin(TAU * 190.0 * t) * float(t > 0.07)
		return snap + seat)


## Trava de posição (conector alinhado).
static func tick() -> AudioStreamWAV:
	return _stream("tick", 0.07, false, func(t: float, noise: float) -> float:
		return exp(-t * 90.0) * (0.6 * sin(TAU * 2100.0 * t) + 0.2 * noise))


## Partida do gerador: o arranque falha duas vezes e o motor pega.
static func start() -> AudioStreamWAV:
	return _stream("start", 1.5, false, func(t: float, noise: float) -> float:
		var beat: float = 7.0 + 17.0 * smoothstep(0.5, 1.2, t)
		var firing: float = pow(1.0 - fposmod(t * beat, 1.0), 4.0)
		var body: float = firing * (0.55 * sin(TAU * (45.0 + 20.0 * smoothstep(0.5, 1.2, t)) * t) + 0.35 * noise)
		return body * smoothstep(0.0, 0.05, t) * (1.0 - smoothstep(1.15, 1.5, t)))


## Equipamento recebendo energia: tom subindo com um estalo elétrico.
static func energize() -> AudioStreamWAV:
	return _stream("energize", 0.7, false, func(t: float, noise: float) -> float:
		var sweep: float = sin(TAU * (110.0 * t + 260.0 * t * t))
		return (0.45 * sweep + 0.25 * noise * exp(-t * 22.0)) * smoothstep(0.0, 0.04, t) * exp(-t * 3.2))


## Tela ligando: dois bipes.
static func screen() -> AudioStreamWAV:
	return _stream("screen", 0.3, false, func(t: float, _noise: float) -> float:
		var tone: float = 880.0 if t < 0.14 else 1320.0
		return 0.35 * sin(TAU * tone * t) * (1.0 - smoothstep(0.08, 0.13, fposmod(t, 0.15))))


## Motor elétrico da ponte rolante do pátio (WP-12C), em loop e discreto.
static func motor() -> AudioStreamWAV:
	return _stream("motor", 1.0, true, func(t: float, noise: float) -> float:
		var whine: float = 0.22 * sin(TAU * 174.0 * t) + 0.12 * sin(TAU * 348.0 * t) + 0.05 * sin(TAU * 522.0 * t)
		return whine * (0.85 + 0.15 * sin(TAU * 9.0 * t)) + 0.05 * noise)


static func _stream(id: String, seconds: float, looped: bool, wave: Callable) -> AudioStreamWAV:
	if _cache.has(id):
		return _cache[id]
	var rng := RandomNumberGenerator.new()
	rng.seed = id.hash()
	var count: int = int(seconds * RATE)
	var data := PackedByteArray()
	data.resize(count * 2)
	for i in count:
		var value: float = wave.call(float(i) / RATE, rng.randf_range(-1.0, 1.0))
		data.encode_s16(i * 2, int(clampf(value, -1.0, 1.0) * 30000.0))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = RATE
	stream.data = data
	if looped:
		stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		stream.loop_end = count
	_cache[id] = stream
	return stream
