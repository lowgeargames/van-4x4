extends SceneTree
## Gera a biblioteca sonora do WP-05 em game/audio/. Uso, na raiz do repositório:
##   godot --headless --script <caminho absoluto deste arquivo> -- <pasta com as fontes baixadas> [grupos]
## Grupos: motor turbo pisos impactos ambiente missao facanhas ui (vazio = todos).
## As fontes externas (nomes em SOURCES) ficam fora do repositório; licenças em game/audio/CREDITS.md.
## Fonte ausente é avisada e o som sai só com a parte sintetizada.

const D = preload("dsp.gd")
const RATE: int = D.RATE

const SOURCES := {
	"bonus": "bonus-points-success-reward-sfx-02.mp3",
	"crash": "car-crash-with-glass.wav",
	"coins": "coins-shower-rapid-coin-collection-04.mp3",
	"country": "countryside-ambience-spring.wav",
	"birds": "spring-birds-2019-processed-loop.wav",
	"flame": "flamethrower-sound-effect-421402.mp3",
	"nitro": "nitro-activation-48077.mp3",
	"rocket": "rocket-loop-99748.mp3",
	"cartoon": "metal-hit-cartoon.aiff",
	"metal": "metal-impact.mp3",
	"barrel": "rolling-metal-barrel.mp3",
	"splash": "swimming-pool-splash.wav",
	"tree": "tree-hit-skier-tree-impact-variation-3-of-3.wav",
	"crate": "wooden-crate-break2.wav",
	"crate_hit": "wooden-crate-impact2.wav",
}

# Rotações em que o motor foi sintetizado; o jogo cruza as vizinhas e ajusta a altura.
const ENGINE_RPM: Array[int] = [700, 1100, 1650, 2400, 3400, 4600]
# Cross-plane: banco de cada explosão na ordem 1-8-4-3-6-5-7-2 e força de cada cilindro.
const BANK: Array[int] = [0, 1, 1, 0, 1, 0, 0, 1]
const CYLINDER: Array[float] = [1.0, 0.8, 0.95, 0.74, 1.1, 0.86, 0.7, 0.98]

var _out: String
var _src: String
var _cache: Dictionary = {}
var _written: int = 0


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	_src = args[0] if not args.is_empty() else ""
	var root_path: String = (get_script() as Script).resource_path.get_base_dir().path_join("../..").simplify_path()
	_out = root_path.path_join("game/audio")
	var steps := {"motor": _engine, "turbo": _turbo, "pisos": _surfaces, "impactos": _impacts,
		"ambiente": _ambience, "missao": _mission, "facanhas": _stunts, "ui": _ui, "recompensas": _rewards}
	var wanted: Array = Array(args.slice(1))
	for key: String in steps:
		if wanted.is_empty() or key in wanted:
			var started: int = Time.get_ticks_msec()
			(steps[key] as Callable).call()
			print("%s: %.1f s" % [key, (Time.get_ticks_msec() - started) / 1000.0])
	print("arquivos gravados: %d em %s" % [_written, _out])
	quit()


# ------------------------------------------------------------------ apoio
## Fonte externa em mono, na taxa da biblioteca; vazia se o arquivo não existir.
func _source(key: String) -> PackedFloat32Array:
	if not _cache.has(key):
		var path: String = _src.path_join(SOURCES[key])
		var sound: Dictionary = D.read(path) if FileAccess.file_exists(path) else {}
		if sound.is_empty():
			push_warning("fonte ausente: " + String(SOURCES[key]))
			_cache[key] = PackedFloat32Array()
		else:
			_cache[key] = D.resample(D.mono(sound.channels), sound.rate)
	return _cache[key]


## Trecho de uma fonte, com altura alterada e nivelado em pico 1.
func _clip(key: String, from_s: float = 0.0, to_s: float = 99.0, ratio: float = 1.0) -> PackedFloat32Array:
	var data: PackedFloat32Array = _source(key)
	if data.is_empty():
		return data
	return D.normalize(D.pitch(D.trim(D.slice(data, from_s, to_s)), ratio), 0.0)


func _save(path: String, data: PackedFloat32Array, loop: bool = false) -> void:
	D.write(_out.path_join(path), [data], RATE, loop)
	_written += 1


## Efeito curto: sem componente contínuo, com bordas suaves e pico padronizado.
func _shot(path: String, data: PackedFloat32Array, peak_db: float = -3.0) -> void:
	_save(path, D.fade(D.normalize(D.highpass(data, 25.0), peak_db), 0.001, minf(0.08, data.size() * 0.3 / RATE)))


func _loop(path: String, data: PackedFloat32Array, rms_db: float = -18.0) -> void:
	_save(path, D.level(data, rms_db, -3.0), true)


## Ruído filtrado que fecha o ciclo sem emenda.
func _bed(seconds: float, seed_value: int, process: Callable, is_pink: bool = false) -> PackedFloat32Array:
	var raw: PackedFloat32Array = D.pink(seconds, seed_value) if is_pink else D.noise(seconds, seed_value)
	return D.wrap(raw, process)


func _mix(layers: Array, seconds: float = 0.0) -> PackedFloat32Array:
	var out: PackedFloat32Array = D.silence(seconds)
	for layer: Array in layers:
		out = D.add(out, layer[0], layer[2] if layer.size() > 2 else 0.0, layer[1])
	return out


## Pancada grave: seno que cai de altura.
func _thud(from_hz: float, to_hz: float, tau: float, seconds: float) -> PackedFloat32Array:
	return D.decay(D.tone(seconds, func(t: float) -> float: return to_hz + (from_hz - to_hz) * exp(-t * 18.0)), 0.003, tau)


## Estouro de ruído filtrado com cauda.
func _burst(seconds: float, low_hz: float, high_hz: float, tau: float, seed_value: int, attack: float = 0.002) -> PackedFloat32Array:
	return D.decay(D.highpass(D.lowpass(D.noise(seconds, seed_value), high_hz), low_hz), attack, tau)


## Nuvem de estilhaços que se apaga.
func _debris(seconds: float, density: float, hz: Vector2, length_s: Vector2, tau: float, seed_value: int, q: float = 1.5) -> PackedFloat32Array:
	return D.decay(D.normalize(D.grains(seconds, density, hz, length_s, Vector2(0.15, 1.0), q, seed_value), 0.0), 0.004, tau)


func _bell(hz: float, seconds: float, tau: float) -> PackedFloat32Array:
	return D.strike(hz, [[1.0, 1.0, tau], [2.0, 0.35, tau * 0.6], [3.01, 0.2, tau * 0.4], [4.2, 0.08, tau * 0.25]], seconds)


func _wood(hz: float, seconds: float = 0.25) -> PackedFloat32Array:
	return D.strike(hz, [[1.0, 1.0, 0.07], [2.76, 0.45, 0.035], [5.4, 0.18, 0.018]], seconds)


func _clank(hz: float, seconds: float = 0.5, tau: float = 0.16) -> PackedFloat32Array:
	return D.strike(hz, [[1.0, 0.8, tau], [2.32, 0.6, tau * 0.8], [3.87, 0.45, tau * 0.5], [6.1, 0.3, tau * 0.3], [8.9, 0.15, tau * 0.2]], seconds)


# ------------------------------------------------------------------ motor
func _engine() -> void:
	var idle_grains: Array = _pitch_marks("sfx/v8_idle_loop.wav", 47.5)
	var drive_grains: Array = _pitch_marks("sfx/v8_accel_loop.wav", 66.0)
	var table: Array = []
	for i in ENGINE_RPM.size():
		var rpm: int = ENGINE_RPM[i]
		var cycle_s: float = 120.0 / rpm
		var cycles: int = maxi(roundi((4.2 if i == 0 else 3.0) / cycle_s), 8)
		var length: int = roundi(cycles * cycle_s * RATE)
		for loaded: bool in [false, true]:
			var grains: Array = drive_grains if loaded and i >= 2 else idle_grains
			var name_text: String = "engine/v8_%d_%s.wav" % [rpm, "on" if loaded else "off"]
			_save(name_text, _engine_loop(i, cycles, length, loaded, grains), true)
		# Rotação exata do loop (o comprimento é inteiro em amostras).
		table.append(snappedf(120.0 * RATE * cycles / length, 0.01))
	print("rpm dos loops: ", table)
	for k in 4:
		var pop: PackedFloat32Array = _mix([
			[_burst(0.2, 90.0, 1400.0 + k * 350.0, 0.022 + k * 0.006, 300 + k), 1.0],
			[_thud(170.0 - k * 15.0, 60.0, 0.045, 0.2), 0.9]])
		_shot("engine/pop_%d.wav" % (k + 1), D.saturate(pop, 2.0), -4.0)
	var thump: PackedFloat32Array = _mix([[_thud(120.0, 48.0, 0.07, 0.35), 1.0], [_burst(0.2, 120.0, 900.0, 0.05, 321), 0.5],
		[_clank(190.0, 0.15, 0.025), 0.25]])
	_shot("engine/shift.wav", D.saturate(thump, 1.6), -5.0)


# Marcas de cada explosão numa gravação real, para reaproveitar o timbre em outras rotações.
func _pitch_marks(path: String, firing_hz: float) -> Array:
	var sound: Dictionary = D.read(_out.path_join(path))
	if sound.is_empty():
		return []
	var data: PackedFloat32Array = D.resample(D.mono(sound.channels), sound.rate)
	var smooth: PackedFloat32Array = D.lowpass(D.lowpass(data, 160.0), 160.0)
	var period: int = int(RATE / firing_hz)
	var marks: Array = []
	var at: int = period
	while at < data.size() - period * 2:
		var best: int = at
		for k in range(at - floori(period / 5.0), at + floori(period / 5.0)):
			if smooth[k] > smooth[best]:
				best = k
		marks.append(best)
		at = best + period
	return [data, marks, period]


func _engine_loop(band: int, cycles: int, length: int, loaded: bool, grains: Array) -> PackedFloat32Array:
	var rpm: float = ENGINE_RPM[band]
	var rise: float = band / float(ENGINE_RPM.size() - 1)
	var cycle_len: float = float(length) / cycles
	var firing: float = cycle_len / 8.0
	var rng := RandomNumberGenerator.new()
	rng.seed = 7000 + band
	var banks: Array = [D.silence(float(length) / RATE), D.silence(float(length) / RATE)]
	(banks[0] as PackedFloat32Array).resize(length)
	(banks[1] as PackedFloat32Array).resize(length)
	var real := PackedFloat32Array()
	real.resize(length)
	var pulse_rise: float = RATE * lerpf(0.0034, 0.0013, rise) * (1.0 if loaded else 1.35)
	var noise_share: float = 0.16 if loaded else 0.07
	# Lenta com "lope": variação entre explosões; em alta o motor alisa. Pouca aleatoriedade:
	# demais vira ruído e a altura deixa de ser percebida.
	var uneven: float = lerpf(0.12, 0.035, rise)
	for c in cycles:
		var lope: float = 1.0 + lerpf(0.22, 0.0, minf(rise * 2.5, 1.0)) * sin(TAU * c * 3.0 / cycles + 1.0)
		for k in 8:
			var amount: float = CYLINDER[k] * lope * (1.0 + rng.randf_range(-uneven, uneven))
			amount = lerpf(1.0, amount, lerpf(1.0, 0.65, rise))
			var start: int = int(c * cycle_len + k * firing + rng.randfn(0.0, firing * lerpf(0.007, 0.0015, rise)))
			var bank: int = BANK[k]
			# O banco direito chega um pouco depois (cano mais longo): daí o borbulhar do V8.
			var late: int = int(RATE * 0.0026) if bank == 1 else 0
			var n: int = int(pulse_rise * 7.0)
			var target: PackedFloat32Array = banks[bank]
			var hiss: float = 0.0
			for i in n:
				var u: float = i / pulse_rise
				var shape: float = u * exp(1.0 - u) - 0.16 * (u / 2.4) * exp(1.0 - u / 2.4)
				hiss = lerpf(hiss, rng.randf_range(-1.0, 1.0), 0.45)
				target[posmod(start + late + i, length)] += amount * (shape + hiss * noise_share * exp(-u * 0.7))
			banks[bank] = target
			if grains.is_empty():
				continue
			var data: PackedFloat32Array = grains[0]
			var marks: Array = grains[1]
			var period: int = grains[2]
			var mark: int = marks[(c * 8 + k) % marks.size()]
			var half: int = mini(period, int(firing * 1.35))
			for i in range(-half, half):
				var window: float = 0.5 + 0.5 * cos(PI * i / half)
				real[posmod(start + i, length)] += data[mark + i] * window * lerpf(1.0, amount, 0.45)
	var pipes: PackedFloat32Array = D.silence(0.0)
	pipes.resize(length)
	for bank in 2:
		var delay: float = 1.0 / (86.0 if bank == 0 else 104.0)
		var piped: PackedFloat32Array = D.wrap(banks[bank], func(x: PackedFloat32Array) -> PackedFloat32Array:
			return D.comb(x, delay, -0.42))
		for i in length:
			pipes[i] += piped[i]
	var cutoff: float = (1700.0 + rpm * 0.62) if loaded else (750.0 + rpm * 0.22)
	# Ordens do V8, em harmônicos do ciclo: a 8ª é a das explosões; as baixas dão o borbulhar.
	var orders: Dictionary = {8: 1.0, 16: 0.5, 24: 0.28, 32: 0.16, 40: 0.09,
		1: 0.12, 2: 0.2, 3: 0.24, 4: 0.34, 5: 0.2, 6: 0.22, 10: 0.2, 12: 0.28, 20: 0.14}
	var harmonic := PackedFloat32Array()
	harmonic.resize(length)
	for order: int in orders:
		var amount: float = orders[order] * (1.0 if loaded or order <= 12 else 0.45)
		# Fases fixas por ordem: a versão com e sem carga ficam alinhadas.
		var phase: float = fposmod(order * 2.399, TAU)
		var step: float = TAU * order / cycle_len
		for i in length:
			harmonic[i] += sin(step * i + phase) * amount
	var raw: PackedFloat32Array = D.normalize(pipes, 0.0)
	harmonic = D.normalize(harmonic, 0.0)
	for i in length:
		raw[i] = raw[i] * 0.62 + harmonic[i] * 0.55
	var shaped: PackedFloat32Array = D.wrap(raw, func(x: PackedFloat32Array) -> PackedFloat32Array:
		var y: PackedFloat32Array = D.saturate(x, 2.8 if loaded else 1.2)
		y = D.peaking(y, 92.0, 1.1, 3.0)
		y = D.peaking(y, 260.0, 1.1, 4.5 if loaded else 1.5)
		y = D.peaking(y, 750.0, 0.9, 6.0 if loaded else -1.0)
		y = D.peaking(y, 1600.0, 1.0, 3.0 if loaded else -3.0)
		return D.highpass(D.lowpass(y, cutoff), 34.0))
	var body: PackedFloat32Array = D.level(shaped, -15.0, -2.0)
	if not grains.is_empty():
		var texture: PackedFloat32Array = D.wrap(real, func(x: PackedFloat32Array) -> PackedFloat32Array:
			return D.highpass(D.peaking(D.lowpass(x, cutoff * 1.2), 120.0, 0.8, 2.0), 35.0))
		texture = D.level(texture, -15.0, -2.0)
		var share: float = lerpf(0.5, 0.25, rise)
		for i in length:
			body[i] = body[i] * (1.0 - share) + texture[i] * share
	# Admissão (sopro que pulsa com as explosões) e batida de válvulas.
	var pulse := PackedFloat32Array()
	pulse.resize(length)
	for i in length:
		pulse[i] = 0.55 + 0.45 * cos(TAU * fposmod(i / firing, 1.0))
	var intake: PackedFloat32Array = D.wrap(D.noise(float(length) / RATE, 7100 + band), func(x: PackedFloat32Array) -> PackedFloat32Array:
		return D.bandpass(x, 420.0 + rpm * 0.2, 0.8))
	intake.resize(length)
	var ticks: PackedFloat32Array = D.grains(float(length) / RATE, rpm / 60.0 * 8.0, Vector2(1800.0, 4200.0), Vector2(0.0012, 0.003), Vector2(0.4, 1.0), 3.0, 7200 + band)
	ticks.resize(length)
	var air: float = (0.015 + 0.055 * rise) if loaded else 0.006
	var valve: float = lerpf(0.035, 0.014, rise)
	for i in length:
		body[i] += intake[i] * pulse[i] * air + ticks[i] * valve
	return D.level(body, -15.0, -1.5)


# ------------------------------------------------------------------ turbo
func _turbo() -> void:
	for k in 2:
		var whoosh: PackedFloat32Array = D.sweep(D.noise(0.9, 410 + k), func(t: float) -> float: return 250.0 + 4200.0 * minf(t / 0.42, 1.0) - 1400.0 * maxf(t - 0.42, 0.0), 2.2)
		whoosh = D.envelope(whoosh, [[0.0, 0.0], [0.28, 1.0], [0.9, 0.0]])
		var kick: PackedFloat32Array = _mix([[_thud(190.0 - k * 30.0, 36.0, 0.24, 0.9), 1.0], [_burst(0.18, 60.0, 2400.0, 0.04, 420 + k), 0.8]])
		var layers: Array = [[kick, 0.9], [D.normalize(whoosh, 0.0), 0.55]]
		var nitro: PackedFloat32Array = _clip("nitro", 0.12, 1.5, 1.12 - k * 0.2)
		if not nitro.is_empty():
			layers.append([D.envelope(D.highpass(nitro, 110.0), [[0.0, 0.0], [0.05, 1.0], [0.55, 0.8], [1.25, 0.0]]), 0.62, 0.02])
		var flame: PackedFloat32Array = _clip("flame", 0.95, 2.1, 0.9 + k * 0.18)
		if not flame.is_empty():
			layers.append([D.envelope(D.lowpass(flame, 1800.0), [[0.0, 0.0], [0.12, 1.0], [1.0, 0.0]]), 0.55, 0.06])
		_shot("turbo/activate_%d.wav" % (k + 1), D.saturate(D.normalize(_mix(layers), 0.0), 1.5), -2.0)

		var flutter: PackedFloat32Array = D.highpass(D.noise(0.75, 430 + k), 1300.0)
		for i in flutter.size():
			var t: float = float(i) / RATE
			flutter[i] *= exp(-t * 4.5) * (0.35 + 0.65 * pow(maxf(sin(TAU * (17.0 - 9.0 * t) * t), 0.0), 0.5))
		var fall: PackedFloat32Array = D.decay(D.tone(0.7, func(t: float) -> float: return 500.0 + 1900.0 * exp(-t * 5.0), [1.0, 0.3]), 0.01, 0.2)
		var release: PackedFloat32Array = _mix([[flutter, 0.9], [fall, 0.28]])
		for p in 3:
			release = D.add(release, _mix([[_burst(0.12, 120.0, 1500.0, 0.018, 440 + k * 5 + p), 1.0], [_thud(150.0, 70.0, 0.03, 0.12), 0.8]]), 0.28 + p * (0.13 + k * 0.03), 0.75 - p * 0.18)
		_shot("turbo/release_%d.wav" % (k + 1), release, -4.0)

	# Sustentação: tudo periódico em 4,2 s.
	var seconds: float = 4.2
	var roar: PackedFloat32Array = _bed(seconds, 450, func(x: PackedFloat32Array) -> PackedFloat32Array:
		return D.saturate(D.lowpass(D.lowpass(x, 420.0), 600.0), 3.0), true)
	var breath: PackedFloat32Array = D.multiply(_bed(seconds, 451, func(x: PackedFloat32Array) -> PackedFloat32Array:
		return D.bandpass(x, 900.0, 0.7)), D.wobble(int(seconds * RATE), [9, 17, 29], 452), 0.55)
	var layers: Array = [[D.normalize(roar, 0.0), 0.75], [D.normalize(breath, 0.0), 0.4],
		[D.normalize(D.grains(seconds, 55.0, Vector2(300.0, 2600.0), Vector2(0.004, 0.025), Vector2(0.1, 1.0), 1.2, 453), 0.0), 0.35]]
	var rocket: PackedFloat32Array = _source("rocket")
	if not rocket.is_empty():
		var one: PackedFloat32Array = D.make_loop(D.pitch(D.slice(rocket, 0.12, 1.84), 0.82), 0.3)
		var tiled: PackedFloat32Array = D.silence(seconds)
		for i in tiled.size():
			tiled[i] = one[int(fposmod(float(i) * roundf(float(tiled.size()) / one.size()) * one.size() / tiled.size(), one.size()))]
		layers.append([D.normalize(D.wrap(tiled, func(x: PackedFloat32Array) -> PackedFloat32Array: return D.lowpass(x, 2800.0)), 0.0), 0.55])
	var flame: PackedFloat32Array = _source("flame")
	if not flame.is_empty():
		var fire: PackedFloat32Array = D.make_loop(D.slice(flame, 1.4, 6.0), 0.4)
		fire.resize(int(seconds * RATE))
		layers.append([D.normalize(D.wrap(fire, func(x: PackedFloat32Array) -> PackedFloat32Array: return D.highpass(D.lowpass(x, 3200.0), 70.0)), 0.0), 0.5])
	_loop("turbo/roar.wav", D.saturate(D.normalize(_mix(layers), 0.0), 1.3), -15.0)
	var whine: PackedFloat32Array = D.tone(2.0, func(t: float) -> float: return 1760.0 + 14.0 * sin(TAU * 6.0 * t), [1.0, 0.25, 0.08])
	var hiss: PackedFloat32Array = _bed(2.0, 460, func(x: PackedFloat32Array) -> PackedFloat32Array: return D.bandpass(x, 3500.0, 4.0))
	_loop("turbo/whine.wav", _mix([[whine, 0.35], [D.normalize(hiss, 0.0), 0.4]]), -22.0)


# ------------------------------------------------------------------ pisos e vento
func _surfaces() -> void:
	var s: float = 3.4
	var count: int = int(s * RATE)
	var low := func(hz: float) -> Callable:
		return func(x: PackedFloat32Array) -> PackedFloat32Array: return D.lowpass(D.lowpass(x, hz), hz)
	var band := func(hz: float, q: float) -> Callable:
		return func(x: PackedFloat32Array) -> PackedFloat32Array: return D.bandpass(x, hz, q)
	var norm := func(x: PackedFloat32Array) -> PackedFloat32Array: return D.normalize(x, 0.0)
	_loop("loops/roll_dirt.wav", _mix([
		[norm.call(_bed(s, 500, low.call(380.0), true)), 0.75],
		[norm.call(D.grains(s, 110.0, Vector2(280.0, 2200.0), Vector2(0.004, 0.02), Vector2(0.05, 0.8), 1.1, 501)), 0.55],
		[norm.call(D.multiply(_bed(s, 502, band.call(850.0, 0.5)), D.wobble(count, [11, 19], 503), 0.5)), 0.25]]), -19.0)
	_loop("loops/roll_grass.wav", _mix([
		[norm.call(D.multiply(_bed(s, 510, band.call(2600.0, 0.6)), D.wobble(count, [7, 13, 23], 511), 0.35)), 0.6],
		[norm.call(D.grains(s, 70.0, Vector2(1500.0, 5200.0), Vector2(0.006, 0.028), Vector2(0.05, 0.7), 0.9, 512)), 0.45],
		[norm.call(_bed(s, 513, low.call(220.0), true)), 0.4]]), -22.0)
	_loop("loops/roll_rock.wav", _mix([
		[norm.call(D.grains(s, 240.0, Vector2(300.0, 4200.0), Vector2(0.002, 0.018), Vector2(0.04, 1.0), 1.8, 520)), 0.75],
		[norm.call(D.grains(s, 14.0, Vector2(90.0, 260.0), Vector2(0.025, 0.07), Vector2(0.3, 1.0), 2.0, 521)), 0.55],
		[norm.call(_bed(s, 522, low.call(300.0), true)), 0.45]]), -18.0)
	_loop("loops/roll_mud.wav", _mix([
		[norm.call(D.bubbles(s, 30.0, Vector2(80.0, 300.0), Vector2(0.04, 0.15), 1.5, 530)), 0.7],
		[norm.call(D.grains(s, 55.0, Vector2(180.0, 950.0), Vector2(0.015, 0.06), Vector2(0.1, 1.0), 2.6, 531)), 0.6],
		[norm.call(_bed(s, 532, low.call(520.0), true)), 0.45]]), -18.0)
	_loop("loops/roll_water.wav", _mix([
		[norm.call(D.multiply(_bed(s, 540, band.call(950.0, 0.45)), D.wobble(count, [5, 9, 17], 541), 0.35)), 0.7],
		[norm.call(D.bubbles(s, 65.0, Vector2(260.0, 1500.0), Vector2(0.012, 0.055), 0.8, 542)), 0.45],
		[norm.call(D.grains(s, 150.0, Vector2(1800.0, 6000.0), Vector2(0.002, 0.008), Vector2(0.03, 0.6), 1.0, 543)), 0.3],
		[norm.call(_bed(s, 544, low.call(260.0), true)), 0.4]]), -18.0)
	_loop("loops/skid.wav", _mix([
		[norm.call(D.multiply(_bed(s, 550, band.call(920.0, 1.3)), D.wobble(count, [23, 37, 61], 551), 0.4)), 0.7],
		[norm.call(D.grains(s, 170.0, Vector2(500.0, 3200.0), Vector2(0.003, 0.014), Vector2(0.05, 0.8), 1.4, 552)), 0.55]]), -19.0)
	_loop("loops/spin.wav", _mix([
		[norm.call(D.grains(s, 330.0, Vector2(380.0, 5200.0), Vector2(0.002, 0.011), Vector2(0.04, 1.0), 1.5, 560)), 0.8],
		[norm.call(_bed(s, 561, func(x: PackedFloat32Array) -> PackedFloat32Array: return D.highpass(x, 1600.0))), 0.18],
		[norm.call(D.multiply(_bed(s, 562, low.call(300.0), true), D.wobble(count, [41, 53], 563), 0.2)), 0.5]]), -18.0)
	_loop("loops/wind.wav", _mix([
		[norm.call(D.multiply(_bed(5.0, 570, low.call(750.0), true), D.wobble(5 * RATE, [2, 3, 7], 571), 0.55)), 0.85],
		[norm.call(D.multiply(_bed(5.0, 572, band.call(1250.0, 2.5)), D.wobble(5 * RATE, [3, 5, 11], 573), 0.25)), 0.18]]), -19.0)
	var scrape: PackedFloat32Array = _bed(s, 580, func(x: PackedFloat32Array) -> PackedFloat32Array:
		return D.comb(D.bandpass(x, 620.0, 2.2), 1.0 / 237.0, 0.62))
	_loop("loops/scrape.wav", _mix([
		[norm.call(D.multiply(scrape, D.wobble(count, [31, 43, 67], 581), 0.3)), 0.75],
		[norm.call(D.grains(s, 90.0, Vector2(350.0, 3600.0), Vector2(0.004, 0.02), Vector2(0.1, 1.0), 4.0, 582)), 0.5]]), -18.0)
	var barrel: PackedFloat32Array = _source("barrel")
	if barrel.is_empty():
		barrel = D.grains(4.0, 40.0, Vector2(90.0, 600.0), Vector2(0.03, 0.09), Vector2(0.2, 1.0), 6.0, 590)
	_loop("loops/barrel.wav", D.make_loop(D.slice(barrel, 0.5, 4.2), 0.35), -18.0)


# ------------------------------------------------------------------ impactos
func _impacts() -> void:
	var gameplay := "sfx/gameplay/"
	for k in 3:
		var snap: PackedFloat32Array = _debris(0.7, 90.0 + k * 25.0, Vector2(700.0, 5200.0), Vector2(0.002, 0.016), 0.17, 600 + k, 2.2)
		var layers: Array = [[_burst(0.09, 600.0, 6500.0, 0.012, 610 + k), 0.8], [snap, 0.6, 0.012],
			[_thud(150.0 - k * 18.0, 52.0, 0.11, 0.5), 0.75],
			[_debris(0.8, 140.0, Vector2(2500.0, 7000.0), Vector2(0.008, 0.035), 0.26, 620 + k, 0.7), 0.28, 0.07]]
		var tree: PackedFloat32Array = _clip("tree", 0.0, 99.0, 0.86 + k * 0.14)
		if not tree.is_empty():
			layers.append([tree, 0.8])
		var crate: PackedFloat32Array = _clip("crate", 0.0, 0.8, 0.72 + k * 0.1)
		if not crate.is_empty():
			layers.append([D.decay(crate, 0.001, 0.22), 0.65, 0.025])
		_shot(gameplay + "arvore/arvore_%d.wav" % (k + 1), D.saturate(D.normalize(_mix(layers), 0.0), 1.4), -2.0)

		var twigs: PackedFloat32Array = _debris(0.5, 110.0, Vector2(1400.0, 6800.0), Vector2(0.002, 0.012), 0.12, 630 + k, 2.8)
		var leafy: Array = [[twigs, 0.8], [_debris(0.55, 200.0, Vector2(3000.0, 8000.0), Vector2(0.006, 0.03), 0.18, 640 + k, 0.6), 0.35]]
		var knock: PackedFloat32Array = _clip("crate_hit", 0.0, 99.0, 1.15 + k * 0.18)
		if not knock.is_empty():
			leafy.append([knock, 0.35, 0.01])
		_shot(gameplay + "madeira_folhas/madeira_%d.wav" % (k + 1), _mix(leafy), -4.0)

		# Pousos: mesma identidade (pneu + chassi), cada nível com mais ferragem.
		var creak: PackedFloat32Array = D.decay(D.tone(0.3, func(t: float) -> float: return 520.0 + k * 70.0 + 130.0 * sin(t * 28.0), [1.0, 0.5, 0.3]), 0.03, 0.07)
		var soft: Array = [[_thud(95.0 + k * 8.0, 48.0, 0.07, 0.35), 1.0], [_burst(0.16, 60.0, 650.0, 0.035, 650 + k), 0.5], [creak, 0.07, 0.07]]
		_shot(gameplay + "aterrissagem_suave/pouso_%d.wav" % (k + 1), _mix(soft), -6.0)
		var rattle: PackedFloat32Array = _debris(0.5, 55.0, Vector2(500.0, 2600.0), Vector2(0.008, 0.03), 0.11, 660 + k, 9.0)
		var firm: Array = [[_thud(120.0 + k * 10.0, 42.0, 0.13, 0.6), 1.0], [_burst(0.25, 50.0, 1100.0, 0.06, 670 + k), 0.65],
			[rattle, 0.32, 0.03], [creak, 0.09, 0.12]]
		var hit: PackedFloat32Array = _clip("crate_hit", 0.0, 99.0, 0.6 + k * 0.07)
		if not hit.is_empty():
			firm.append([D.lowpass(hit, 1200.0), 0.5, 0.008])
		_shot(gameplay + "aterrissagem_firme/pouso_%d.wav" % (k + 1), D.saturate(D.normalize(_mix(firm), 0.0), 1.4), -3.0)
		var brutal: Array = [[_thud(150.0, 32.0, 0.3, 1.1), 1.0], [_burst(0.45, 40.0, 1600.0, 0.11, 680 + k), 0.8],
			[_debris(0.9, 70.0, Vector2(400.0, 3000.0), Vector2(0.008, 0.04), 0.24, 690 + k, 8.0), 0.4, 0.05]]
		# Só a ferragem da batida real: o passa-baixa tira o brilho de vidro.
		var wreck: PackedFloat32Array = _clip("crash", 0.02 + k * 0.5, 0.95 + k * 0.5, 0.82)
		if not wreck.is_empty():
			brutal.append([D.decay(D.lowpass(D.lowpass(wreck, 2100.0), 2100.0), 0.001, 0.32), 0.75])
		var bonk: PackedFloat32Array = _clip("cartoon", 0.0, 99.0, 0.55 + k * 0.08)
		if not bonk.is_empty():
			brutal.append([bonk, 0.5, 0.015])
		_shot(gameplay + "aterrissagem_brutal/pouso_%d.wav" % (k + 1), D.saturate(D.normalize(_mix(brutal), 0.0), 1.7), -2.0)

		var stone: Array = [[_thud(170.0, 70.0, 0.06, 0.4), 0.9], [_burst(0.07, 300.0, 4200.0, 0.014, 700 + k), 0.8],
			[_debris(0.55, 80.0, Vector2(500.0, 3800.0), Vector2(0.003, 0.02), 0.13, 710 + k, 2.0), 0.55, 0.02]]
		_shot(gameplay + "pedra/pedra_%d.wav" % (k + 1), D.saturate(D.normalize(_mix(stone), 0.0), 1.5), -3.0)

		var metal: Array = [[_thud(130.0, 60.0, 0.08, 0.4), 0.7], [_clank(230.0 + k * 55.0, 0.7, 0.2), 0.35]]
		var ring: PackedFloat32Array = _clip("metal", 0.0, 1.2, 0.85 + k * 0.17)
		if not ring.is_empty():
			metal.append([D.decay(ring, 0.001, 0.42), 0.8])
		_shot(gameplay + "metal/metal_%d.wav" % (k + 1), _mix(metal), -3.0)

	for k in 4:
		var body: Array = [[_thud(110.0 + k * 12.0, 45.0, 0.09, 0.45), 0.9], [_burst(0.2, 90.0, 1500.0, 0.04, 720 + k), 0.55],
			[_debris(0.35, 45.0, Vector2(600.0, 2400.0), Vector2(0.006, 0.025), 0.08, 730 + k, 9.0), 0.25, 0.02]]
		var pan: PackedFloat32Array = _clip("metal", 0.0, 0.5, 0.55 + k * 0.09)
		if not pan.is_empty():
			body.append([D.decay(D.lowpass(pan, 1900.0), 0.001, 0.12), 0.65])
		var bonk: PackedFloat32Array = _clip("cartoon", 0.0, 0.7, 0.7 + k * 0.14)
		if not bonk.is_empty() and k % 2 == 0:
			body.append([bonk, 0.35, 0.01])
		_shot(gameplay + "carroceria/carroceria_%d.wav" % (k + 1), D.saturate(D.normalize(_mix(body), 0.0), 1.5), -3.0)

	for k in 2:
		var crate: PackedFloat32Array = _clip("crate", 0.0, 99.0, 0.95 + k * 0.17)
		var box: Array = [[_debris(0.55, 70.0, Vector2(600.0, 3600.0), Vector2(0.003, 0.018), 0.13, 740 + k, 2.4), 0.4], [_thud(140.0, 65.0, 0.06, 0.3), 0.5]]
		if not crate.is_empty():
			box.append([crate, 0.9])
		_shot(gameplay + "caixa/caixa_%d.wav" % (k + 1), _mix(box), -3.0)
		var drum: Array = [[_clank(150.0 + k * 35.0, 0.8, 0.25), 0.55], [_thud(110.0, 55.0, 0.1, 0.45), 0.7]]
		var tin: PackedFloat32Array = _clip("cartoon", 0.0, 99.0, 0.78 + k * 0.2)
		if not tin.is_empty():
			drum.append([tin, 0.65])
		_shot(gameplay + "barril/barril_%d.wav" % (k + 1), _mix(drum), -3.0)
		var cone: Array = [[D.strike(260.0 + k * 60.0, [[1.0, 1.0, 0.05], [1.9, 0.6, 0.03], [3.2, 0.25, 0.015]], 0.3), 0.8],
			[_burst(0.06, 500.0, 2600.0, 0.012, 750 + k), 0.5],
			[D.decay(D.tone(0.3, func(t: float) -> float: return 420.0 + k * 90.0 + 260.0 * exp(-t * 14.0) * sin(t * 90.0)), 0.004, 0.08), 0.25, 0.03]]
		_shot(gameplay + "cone/cone_%d.wav" % (k + 1), _mix(cone), -6.0)

	_shot(gameplay + "toque/toque.wav", _wood(523.25, 0.3), -6.0)
	_shot(gameplay + "mola/mola.wav", D.decay(D.tone(0.65, func(t: float) -> float: return 190.0 + 130.0 * exp(-t * 3.0) * sin(TAU * (11.0 + 5.0 * t) * t) + 80.0 * t, [1.0, 0.45, 0.2]), 0.008, 0.2), -6.0)

	for k in 2:
		var spray: PackedFloat32Array = D.envelope(D.sweep(D.noise(1.4, 760 + k), func(t: float) -> float: return 2600.0 - 1500.0 * minf(t, 1.0), 0.8), [[0.0, 0.0], [0.02, 1.0], [0.35, 0.45], [1.4, 0.0]])
		var big: Array = [[_thud(105.0, 34.0, 0.24, 0.9), 0.85], [D.normalize(spray, 0.0), 0.65],
			[D.decay(D.normalize(D.bubbles(1.2, 70.0, Vector2(220.0, 1100.0), Vector2(0.02, 0.07), 0.9, 765 + k), 0.0), 0.05, 0.4), 0.35, 0.12]]
		var pool: PackedFloat32Array = _clip("splash", 0.0, 2.2, 0.82 + k * 0.1)
		if not pool.is_empty():
			big.append([pool, 0.95])
		_shot(gameplay + "agua_forte/agua_%d.wav" % (k + 1), D.saturate(D.normalize(_mix(big), 0.0), 1.3), -2.0)
		var small: Array = [[D.decay(D.normalize(spray, 0.0), 0.005, 0.16), 0.5], [D.decay(D.normalize(D.bubbles(0.6, 60.0, Vector2(350.0, 1500.0), Vector2(0.012, 0.05), 0.8, 770 + k), 0.0), 0.01, 0.2), 0.4]]
		var plop: PackedFloat32Array = _clip("splash", 0.1, 0.9, 1.3 + k * 0.2)
		if not plop.is_empty():
			small.append([D.decay(plop, 0.001, 0.25), 0.8])
		_shot(gameplay + "agua_leve/agua_%d.wav" % (k + 1), _mix(small), -6.0)
		var drain: PackedFloat32Array = D.envelope(D.sweep(D.noise(1.1, 780 + k), func(t: float) -> float: return 500.0 + 1700.0 * t, 1.4), [[0.0, 0.0], [0.15, 1.0], [1.1, 0.0]])
		_shot(gameplay + "saida_agua/saida_%d.wav" % (k + 1), _mix([[D.normalize(drain, 0.0), 0.5],
			[D.decay(D.normalize(D.bubbles(1.2, 40.0, Vector2(200.0, 900.0), Vector2(0.02, 0.08), 1.2, 785 + k), 0.0), 0.02, 0.45), 0.6]]), -6.0)
		var suck: PackedFloat32Array = D.decay(D.tone(0.35, func(t: float) -> float: return 85.0 + 900.0 * t * t * 4.0, [1.0, 0.5]), 0.09, 0.06)
		_shot(gameplay + "saida_lama/saida_%d.wav" % (k + 1), _mix([[suck, 0.85], [_burst(0.2, 150.0, 1300.0, 0.04, 790 + k), 0.6, 0.17],
			[D.decay(D.normalize(D.grains(0.7, 55.0, Vector2(150.0, 900.0), Vector2(0.015, 0.05), Vector2(0.2, 1.0), 3.0, 795 + k), 0.0), 0.01, 0.2), 0.45, 0.2]]), -4.0)
	for k in 3:
		_shot(gameplay + "lama_respingo/respingo_%d.wav" % (k + 1), _mix([
			[D.decay(D.normalize(D.grains(0.45, 75.0 + k * 20.0, Vector2(170.0, 1100.0), Vector2(0.01, 0.045), Vector2(0.2, 1.0), 2.8, 800 + k), 0.0), 0.003, 0.13), 0.8],
			[D.decay(D.normalize(D.bubbles(0.45, 30.0, Vector2(110.0, 420.0), Vector2(0.03, 0.09), 1.6, 810 + k), 0.0), 0.003, 0.14), 0.55],
			[_burst(0.12, 90.0, 800.0, 0.025, 820 + k), 0.45]]), -5.0)


# ------------------------------------------------------------------ ambiente
func _ambience() -> void:
	_nature_loop("country", "ambience/countryside.wav", 36.0, -31.0)
	_nature_loop("birds", "ambience/birds.wav", 34.0, -33.0)
	var norm := func(x: PackedFloat32Array) -> PackedFloat32Array: return D.normalize(x, 0.0)
	var band := func(hz: float, q: float) -> Callable:
		return func(x: PackedFloat32Array) -> PackedFloat32Array: return D.bandpass(x, hz, q)
	_loop("ambience/breeze.wav", _mix([
		[norm.call(D.multiply(_bed(14.0, 900, func(x: PackedFloat32Array) -> PackedFloat32Array: return D.highpass(D.lowpass(x, 480.0), 70.0), true), D.wobble(14 * RATE, [2, 3, 5], 901), 0.25)), 0.9],
		[norm.call(D.multiply(_bed(14.0, 902, band.call(950.0, 3.0)), D.wobble(14 * RATE, [3, 7, 8], 903), 0.05)), 0.14]]), -28.0)
	_loop("ambience/leaves.wav", D.multiply(_mix([
		[norm.call(D.grains(12.0, 190.0, Vector2(2400.0, 7500.0), Vector2(0.006, 0.03), Vector2(0.03, 0.7), 0.8, 910)), 0.8],
		[norm.call(_bed(12.0, 911, band.call(3800.0, 0.7))), 0.25]]), D.wobble(12 * RATE, [3, 5, 9], 912), 0.12), -28.0)
	var shore: int = 12 * RATE
	_loop("ambience/shore.wav", _mix([
		[norm.call(D.multiply(_bed(12.0, 920, band.call(620.0, 0.7)), D.wobble(shore, [3, 4, 7], 921), 0.08)), 0.7],
		[norm.call(D.multiply(D.bubbles(12.0, 14.0, Vector2(250.0, 900.0), Vector2(0.03, 0.12), 0.9, 922), D.wobble(shore, [3, 4, 7], 921), 0.2)), 0.5]]), -24.0)

	# Oficina: compressor, ar comprimido e um rádio baixo. Sem batidas de ferramenta: repetidas a
	# cada volta do loop junto à partida, soavam como um cano batendo (WP-06.1).
	var workshop: PackedFloat32Array = _mix([
		[D.multiply(D.tone(16.0, func(_t: float) -> float: return 50.0, [0.7, 1.0, 0.35, 0.2]), D.wobble(16 * RATE, [2, 3], 930), 0.35), 0.18],
		[norm.call(D.multiply(_bed(16.0, 931, band.call(1100.0, 2.0)), D.wobble(16 * RATE, [29, 43, 71], 932), 0.0)), 0.05]], 16.0)
	for k in 3:
		workshop = D.add(workshop, D.envelope(_burst(0.9, 2500.0, 7000.0, 2.0, 933 + k), [[0.0, 0.0], [0.05, 1.0], [0.7, 0.8], [0.9, 0.0]]), 2.4 + k * 5.1, 0.12)
	workshop.resize(16 * RATE)
	# O nível acompanha o que as batidas somavam (-0,18 dB): o resto soa como antes.
	_loop("ambience/workshop.wav", workshop, -23.18)

	var repeater: PackedFloat32Array = _mix([
		[D.tone(8.0, func(_t: float) -> float: return 100.0, [1.0, 0.55, 0.4, 0.18, 0.12]), 0.3],
		[D.multiply(D.tone(8.0, func(_t: float) -> float: return 2350.0), D.wobble(8 * RATE, [16, 23], 940), 0.1), 0.035]], 8.0)
	for k in 14:
		repeater = D.add(repeater, _burst(0.03, 900.0, 5000.0, 0.004, 941 + k), 0.2 + k * 0.55 + (k % 4) * 0.09, 0.25)
	for k in 2:
		repeater = D.add(repeater, D.fade(D.tone(0.09, func(_t: float) -> float: return 1180.0), 0.005, 0.02), 5.2 + k * 0.17, 0.22)
	repeater.resize(8 * RATE)
	_loop("ambience/repeater.wav", repeater, -22.0)

	var flow: PackedFloat32Array = _bed(8.0, 950, band.call(700.0, 0.5))
	_loop("ambience/intake_ok.wav", _mix([
		[norm.call(D.multiply(flow, D.wobble(8 * RATE, [13, 21, 34], 951), 0.6)), 0.5],
		[D.multiply(D.tone(8.0, func(_t: float) -> float: return 48.0, [1.0, 0.8, 0.35, 0.25]), D.wobble(8 * RATE, [32], 952), 0.6), 0.4],
		[norm.call(D.bubbles(8.0, 22.0, Vector2(300.0, 1100.0), Vector2(0.02, 0.07), 0.8, 953)), 0.2]]), -20.0)
	# Bomba com defeito: motor que falha, batidas irregulares e ar no encanamento.
	var broken: PackedFloat32Array = D.multiply(D.tone(8.0, func(t: float) -> float: return 33.0 + 7.0 * sin(TAU * t * 0.375) + 4.0 * sin(TAU * t * 1.25), [1.0, 0.7, 0.5]), D.wobble(8 * RATE, [5, 11, 17], 960), 0.0)
	broken = D.gain(broken, 0.35)
	for k in 17:
		var at: float = k * 0.46 + float((k * 53) % 9) * 0.021
		broken = D.add(broken, _mix([[_clank(170.0 + (k * 31) % 90, 0.25, 0.05), 0.8], [_thud(90.0, 45.0, 0.04, 0.18), 0.8]]), at, 0.28 + 0.2 * ((k * 7) % 3) / 2.0)
	for k in 5:
		broken = D.add(broken, D.envelope(_burst(0.5, 600.0, 3800.0, 1.0, 961 + k), [[0.0, 0.0], [0.03, 1.0], [0.5, 0.0]]), 0.9 + k * 1.5, 0.18)
	broken.resize(8 * RATE)
	_loop("ambience/pump_broken.wav", broken, -20.0)

	var yard: PackedFloat32Array = _mix([
		[D.multiply(D.tone(14.0, func(_t: float) -> float: return 60.0, [1.0, 0.6, 0.45, 0.2, 0.15]), D.wobble(14 * RATE, [4, 9], 970), 0.6), 0.25],
		[norm.call(_bed(14.0, 971, func(x: PackedFloat32Array) -> PackedFloat32Array: return D.lowpass(x, 240.0), true)), 0.35]], 14.0)
	for k in 7:
		var far: PackedFloat32Array = D.lowpass(_clank(140.0 + (k * 97) % 260, 1.1, 0.3), 1300.0)
		yard = D.add(yard, far, 0.9 + k * 1.77, 0.2)
	yard.resize(14 * RATE)
	_loop("ambience/yard.wav", yard, -22.0)


# Trecho mais estável de uma gravação longa, em estéreo, fechado em loop.
func _nature_loop(key: String, path: String, seconds: float, rms_db: float) -> void:
	var file: String = _src.path_join(SOURCES[key])
	if not FileAccess.file_exists(file):
		push_warning("fonte ausente: " + String(SOURCES[key]))
		return
	var sound: Dictionary = D.read(file)
	var rate: int = sound.rate
	var levels: Array[float] = []
	var first: PackedFloat32Array = sound.channels[0]
	var k: int = 0
	while k + rate <= first.size():
		levels.append(linear_to_db(maxf(D.rms(first.slice(k, k + rate)), 0.00001)))
		k += rate
	var span: int = ceili(seconds) + 1
	var best: int = 0
	var best_spread: float = INF
	for start in range(3, levels.size() - span - 3):
		var part: Array = levels.slice(start, start + span)
		var spread: float = part.max() - part.min()
		if spread < best_spread:
			best_spread = spread
			best = start
	var channels: Array = []
	for c in 2:
		var data: PackedFloat32Array = D.slice(sound.channels[mini(c, sound.channels.size() - 1)], best, best + seconds, rate)
		data = D.highpass(D.resample(data, rate), 120.0)
		channels.append(D.make_loop(data, 4.0))
	# O mesmo ganho nos dois lados, para não mexer na imagem estéreo.
	var amount: float = db_to_linear(rms_db) / maxf((D.rms(channels[0]) + D.rms(channels[1])) * 0.5, 0.00001)
	amount = minf(amount, db_to_linear(-3.0) / maxf(maxf(D.peak(channels[0]), D.peak(channels[1])), 0.00001))
	for c in 2:
		channels[c] = D.gain(channels[c], amount)
	D.write(_out.path_join(path), channels, RATE, true)
	_written += 1
	print("  %s: trecho %d–%d s, variação %.1f dB" % [key, best, best + int(seconds), best_spread])


# ------------------------------------------------------------------ plantão
func _beep(hz: float, seconds: float, harmonics: Array = [1.0, 0.3, 0.12]) -> PackedFloat32Array:
	return D.fade(D.tone(seconds, func(_t: float) -> float: return hz, harmonics), 0.006, 0.025)


func _squelch(seed_value: int, seconds: float = 0.13) -> PackedFloat32Array:
	return D.fade(D.bandpass(D.noise(seconds, seed_value), 1800.0, 0.9), 0.004, 0.03)


func _mission() -> void:
	# Sem som de início de sessão (WP-05.1): o ambiente e o motor entram sozinhos.
	_shot("mission/radio.wav", _mix([[_squelch(1010, 0.09), 0.5], [_beep(1320.0, 0.07), 0.45, 0.08], [_squelch(1011, 0.06), 0.3, 0.17]]), -9.0)
	_shot("mission/count.wav", _mix([[_beep(587.0, 0.14), 0.8], [_wood(294.0), 0.4]]), -8.0)
	var scan: PackedFloat32Array = D.gain(D.envelope(D.sweep(D.noise(1.7, 1020), func(t: float) -> float: return 500.0 + 1900.0 * t, 9.0), [[0.0, 0.0], [0.2, 1.0], [1.5, 0.8], [1.7, 0.0]]), 0.25)
	for k in 11:
		scan = D.add(scan, _beep(660.0 * pow(2.0, [0, 3, 5, 7, 10][k % 5] / 12.0) * (1.0 + 0.5 * floori(k / 5.0)), 0.055), 0.05 + k * 0.135, 0.45)
	scan = D.add(scan, _beep(1568.0, 0.3), 1.62, 0.55)
	_shot("mission/scan.wav", scan, -6.0)
	_shot("mission/confirm.wav", _mix([[_beep(988.0, 0.11), 0.7], [_beep(1480.0, 0.24), 0.7, 0.13], [_wood(247.0), 0.35]]), -6.0)
	var load_layers: Array = [[_clank(210.0, 0.6, 0.18), 0.55],
		[D.envelope(_burst(0.6, 1500.0, 6000.0, 3.0, 1030), [[0.0, 0.0], [0.08, 1.0], [0.6, 0.0]]), 0.25, 0.16],
		[D.fade(D.tone(0.55, func(t: float) -> float: return 120.0 + 190.0 * t, [1.0, 0.5, 0.3]), 0.04, 0.08), 0.25, 0.18],
		[_thud(120.0, 50.0, 0.12, 0.45), 0.9, 0.74], [_clank(160.0, 0.6, 0.22), 0.55, 0.75], [_beep(1319.0, 0.16), 0.3, 1.1]]
	_shot("mission/load.wav", _mix(load_layers), -4.0)
	# Catraca e servo, um segundo exato em loop; o jogo sobe a altura com o andamento.
	var ratchet: PackedFloat32Array = D.gain(D.tone(1.0, func(t: float) -> float: return 196.0 + 12.0 * sin(TAU * 8.0 * t), [1.0, 0.5, 0.35, 0.2]), 0.16)
	for k in 8:
		ratchet = D.add(ratchet, _mix([[_burst(0.05, 700.0, 5200.0, 0.007, 1040 + k), 0.8], [_clank(610.0 + (k % 2) * 90.0, 0.07, 0.015), 0.4]]), k * 0.125, 0.6)
	ratchet.resize(RATE)
	_loop("mission/repair.wav", ratchet, -19.0)
	_shot("mission/interrupt.wav", D.lowpass(_mix([[_beep(220.0, 0.16, [1.0, 0.7, 0.5, 0.4]), 0.8], [_beep(165.0, 0.32, [1.0, 0.7, 0.5, 0.4]), 0.8, 0.19]]), 2200.0), -6.0)
	var spin: PackedFloat32Array = D.envelope(D.tone(2.4, func(t: float) -> float: return 12.0 + 36.0 * minf(t / 1.8, 1.0), [1.0, 0.9, 0.6, 0.45, 0.3]), [[0.0, 0.0], [0.3, 0.8], [1.8, 1.0], [2.4, 0.0]])
	var gush: PackedFloat32Array = D.envelope(D.sweep(D.noise(2.4, 1050), func(t: float) -> float: return 200.0 + 520.0 * t, 0.9), [[0.0, 0.0], [0.7, 0.25], [1.9, 1.0], [2.4, 0.0]])
	_shot("mission/pump_start.wav", _mix([[_clank(150.0, 0.5, 0.15), 0.5], [spin, 0.5], [D.normalize(gush, 0.0), 0.55],
		[_thud(110.0, 55.0, 0.1, 0.4), 0.6, 0.35], [_thud(110.0, 55.0, 0.1, 0.4), 0.5, 0.78]]), -4.0)
	var done: PackedFloat32Array = _mix([[_clank(262.0), 0.3]])
	for k in 3:
		done = D.add(done, _bell([523.25, 659.25, 783.99][k], 0.9, 0.3), k * 0.13, 0.55)
	_shot("mission/complete.wav", done, -6.0)
	var fanfare: PackedFloat32Array = _mix([[_thud(130.0, 55.0, 0.15, 0.5), 0.5]])
	var notes: Array = [[392.0, 0.0, 0.22], [523.25, 0.2, 0.22], [659.25, 0.4, 0.22], [783.99, 0.64, 1.3], [659.25, 0.64, 1.3], [523.25, 0.64, 1.3]]
	for note: Array in notes:
		var brass: PackedFloat32Array = D.lowpass(D.decay(D.tone(note[2], func(t: float) -> float: return note[0] * (1.0 + 0.004 * sin(TAU * 6.0 * t)), [1.0, 0.6, 0.45, 0.3, 0.18]), 0.02, note[2] * 0.7), 3200.0)
		fanfare = D.add(fanfare, D.fade(brass, 0.005, 0.1), note[1], 0.32)
		fanfare = D.add(fanfare, _bell(note[0] * 2.0, 0.6, 0.18), note[1], 0.12)
	fanfare = D.add(fanfare, _clank(196.0, 0.9, 0.3), 0.64, 0.25)
	_shot("mission/shift_end.wav", fanfare, -4.0)


# ------------------------------------------------------------------ façanhas
func _stunts() -> void:
	# Uma nota só: o jogo sobe pela escala conforme o combo.
	_shot("stunt/feat.wav", _mix([[_bell(523.25, 0.45, 0.14), 0.8], [_wood(261.63), 0.5], [_burst(0.02, 3000.0, 8000.0, 0.004, 1100), 0.18]]), -7.0)
	_shot("stunt/finish_small.wav", _mix([[_bell(392.0, 0.5, 0.16), 0.7], [_bell(523.25, 0.55, 0.18), 0.7, 0.09], [_wood(196.0), 0.5]]), -8.0)
	var mid: Array = [[_wood(196.0), 0.5], [_thud(120.0, 60.0, 0.09, 0.35), 0.5]]
	for k in 3:
		mid.append([_bell([392.0, 493.88, 587.33][k], 0.7, 0.22), 0.5, k * 0.075])
	var bonus: PackedFloat32Array = _clip("bonus")
	if not bonus.is_empty():
		mid.append([bonus, 0.35, 0.05])
	_shot("stunt/finish_mid.wav", _mix(mid), -6.0)
	var big: Array = [[_thud(150.0, 45.0, 0.22, 0.8), 0.7], [_clank(196.0, 0.8, 0.25), 0.2]]
	for k in 5:
		big.append([_bell([392.0, 523.25, 659.25, 783.99, 1046.5][k], 1.0, 0.34), 0.45, k * 0.085])
	if not bonus.is_empty():
		big.append([bonus, 0.35, 0.36])
	var coins: PackedFloat32Array = _clip("coins", 0.0, 1.0)
	if not coins.is_empty():
		big.append([D.decay(D.lowpass(coins, 6500.0), 0.001, 0.45), 0.22, 0.42])
	_shot("stunt/finish_big.wav", _mix(big), -5.0)
	_shot("stunt/star.wav", _mix([[_thud(180.0, 80.0, 0.05, 0.2), 0.7], [_bell(880.0, 0.5, 0.14), 0.55], [_burst(0.04, 1200.0, 6000.0, 0.008, 1110), 0.35]]), -7.0)
	var tada: Array = []
	for hz: float in [523.25, 659.25, 783.99]:
		tada.append([_bell(hz, 0.2, 0.07), 0.4])
	for hz: float in [698.46, 880.0, 1046.5]:
		tada.append([_bell(hz, 0.8, 0.28), 0.5, 0.15])
	_shot("stunt/recovery.wav", _mix(tada), -6.0)


# ------------------------------------------------------------------ recompensas (WP-10)
## Estrelas, subidas de nível do combo e fim de drift. Tudo sintetizado aqui (sem fontes externas):
## sinos e pancadas já usados nas façanhas, mais varreduras e ruído filtrado. As sementes são fixas,
## então o arquivo gerado é sempre o mesmo. Os picos ficam abaixo dos fechos de resultado.
func _rewards() -> void:
	# Três carimbos de estrela que crescem: leve, cheio e grande (com brilho de faíscas).
	_shot("stunt/star_1.wav", _mix([[_thud(170.0, 75.0, 0.05, 0.22), 0.65], [_bell(880.0, 0.5, 0.15), 0.6],
		[_burst(0.04, 1500.0, 7000.0, 0.007, 1301), 0.3]]), -8.0)
	_shot("stunt/star_2.wav", _mix([[_thud(160.0, 62.0, 0.07, 0.26), 0.8], [_bell(1108.73, 0.6, 0.18), 0.6],
		[_bell(1661.2, 0.5, 0.12), 0.25, 0.01], [_burst(0.05, 1500.0, 8000.0, 0.01, 1302), 0.38]]), -7.0)
	_shot("stunt/star_3.wav", _mix([[_thud(140.0, 48.0, 0.12, 0.4), 0.95], [_clank(196.0, 0.6, 0.2), 0.22],
		[_bell(1046.5, 0.9, 0.3), 0.55], [_bell(1318.51, 0.9, 0.3), 0.45, 0.02], [_bell(1567.98, 0.9, 0.3), 0.4, 0.04],
		[_debris(0.5, 55.0, Vector2(3000.0, 9000.0), Vector2(0.004, 0.012), 0.22, 1303), 0.28, 0.03],
		[_burst(0.06, 1200.0, 8000.0, 0.014, 1304), 0.4]]), -5.5)
	# Subidas de nível do combo: duas notas, uma varredura com pancada e um estouro elétrico.
	_shot("stunt/level_up_1.wav", _mix([[_bell(659.25, 0.35, 0.1), 0.65], [_bell(880.0, 0.45, 0.14), 0.75, 0.085],
		[_burst(0.03, 3000.0, 9000.0, 0.005, 1305), 0.12, 0.085]]), -9.0)
	var rise: PackedFloat32Array = D.decay(D.lowpass(D.tone(0.38, func(t: float) -> float: return 330.0 * pow(4.0, minf(t / 0.3, 1.0)), [1.0, 0.5, 0.3]), 3800.0), 0.02, 0.22)
	_shot("stunt/level_up_2.wav", _mix([[rise, 0.5], [_thud(150.0, 55.0, 0.08, 0.3), 0.8, 0.26], [_bell(1318.51, 0.55, 0.17), 0.6, 0.27],
		[_burst(0.05, 2000.0, 8000.0, 0.012, 1306), 0.3, 0.26]]), -7.0)
	var zap: PackedFloat32Array = D.decay(D.sweep(D.noise(0.5, 1307), func(t: float) -> float: return 6000.0 * exp(-t * 7.0) + 500.0, 3.0), 0.001, 0.16)
	var surge: PackedFloat32Array = D.saturate(D.tone(0.5, func(t: float) -> float: return 110.0 * pow(6.0, minf(t / 0.38, 1.0)), [1.0, 0.6, 0.4, 0.25]), 3.0)
	_shot("stunt/level_up_3.wav", _mix([[D.decay(D.lowpass(surge, 5000.0), 0.03, 0.28), 0.5], [D.normalize(zap, 0.0), 0.55, 0.3],
		[_thud(120.0, 42.0, 0.14, 0.45), 0.95, 0.32], [_clank(220.0, 0.7, 0.22), 0.2, 0.32],
		[_bell(783.99, 0.9, 0.3), 0.4, 0.34], [_bell(987.77, 0.9, 0.3), 0.35, 0.36], [_bell(1318.51, 0.9, 0.3), 0.35, 0.38]]), -5.0)
	# Fim de drift: derrapada que se apaga, curta e discreta, com um toque de nota.
	var skid: PackedFloat32Array = D.decay(D.sweep(D.noise(0.45, 1308), func(t: float) -> float: return 2800.0 - 1700.0 * minf(t / 0.35, 1.0), 2.5), 0.02, 0.15)
	_shot("stunt/drift_end.wav", _mix([[D.normalize(skid, 0.0), 0.6], [_bell(523.25, 0.3, 0.09), 0.18, 0.12]]), -12.0)


# ------------------------------------------------------------------ interface
## Toque da interface (WP-05.1): um contato mecânico macio, grave e curto. Corpo ressonante mais
## um estalo abafado, tudo com passa-baixa; nada de sino, varredura ou brilho.
func _tap(hz: float, tau: float, seconds: float, seed_value: int) -> PackedFloat32Array:
	# As parciais médias e o estalo em torno de 800 Hz mantêm o toque audível em caixas pequenas.
	var body: PackedFloat32Array = D.strike(hz, [[1.0, 1.0, tau], [2.1, 0.4, tau * 0.5], [3.8, 0.22, tau * 0.3]], seconds)
	var felt: PackedFloat32Array = D.decay(D.bandpass(D.noise(seconds, seed_value), 820.0, 0.9), 0.001, 0.0035)
	var mixed: PackedFloat32Array = _mix([[body, 0.75], [D.normalize(felt, 0.0), 0.4]])
	return D.lowpass(D.lowpass(mixed, 1700.0), 2600.0)


func _ui() -> void:
	_shot("ui/focus.wav", _tap(215.0, 0.011, 0.05, 1200), -20.0)
	_shot("ui/slider.wav", _tap(255.0, 0.007, 0.035, 1201), -24.0)
	_shot("ui/confirm.wav", _mix([[_tap(175.0, 0.028, 0.13, 1202), 1.0], [_thud(135.0, 75.0, 0.028, 0.1), 0.45],
		[_tap(245.0, 0.013, 0.07, 1203), 0.5, 0.032]]), -12.0)
	_shot("ui/back.wav", _mix([[_tap(215.0, 0.012, 0.06, 1204), 0.65], [_tap(140.0, 0.028, 0.12, 1205), 1.0, 0.038]]), -13.0)
	_shot("ui/pause.wav", _mix([[_tap(235.0, 0.018, 0.09, 1206), 0.8], [_tap(165.0, 0.03, 0.13, 1207), 1.0, 0.07]]), -14.0)
	_shot("ui/resume.wav", _mix([[_tap(165.0, 0.022, 0.1, 1208), 0.8], [_tap(235.0, 0.024, 0.11, 1209), 1.0, 0.07]]), -14.0)
	_shot("ui/restart.wav", _mix([[_tap(150.0, 0.02, 0.09, 1210), 0.7], [_tap(185.0, 0.02, 0.09, 1211), 0.8, 0.07],
		[_tap(230.0, 0.03, 0.13, 1212), 1.0, 0.14]]), -13.0)
	_shot("ui/results.wav", _mix([[_thud(110.0, 55.0, 0.07, 0.35), 0.75], [_tap(196.0, 0.06, 0.25, 1213), 0.7, 0.03],
		[_tap(294.0, 0.08, 0.32, 1214), 0.5, 0.12]]), -12.0)
