extends RefCounted
## Processamento de áudio offline para as ferramentas do Van 4x4 (WP-05). Tudo em GDScript, sem
## dependências. Um som é um PackedFloat32Array mono (-1..1); estéreo é um Array de dois.

const RATE: int = 32000


# ------------------------------------------------------------------ leitura e escrita
## Devolve {"rate": int, "channels": Array[PackedFloat32Array]} de WAV, AIFF ou MP3.
static func read(path: String) -> Dictionary:
	match path.get_extension().to_lower():
		"wav":
			return _read_wav(path)
		"aif", "aiff":
			return _read_aiff(path)
		"mp3":
			return _read_mp3(path)
	push_error("DSP: formato não suportado: " + path)
	return {}


static func _read_wav(path: String) -> Dictionary:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		push_error("DSP: não abriu " + path)
		return {}
	var size: int = file.get_length()
	file.seek(12)
	var format: int = 1
	var count: int = 1
	var rate: int = RATE
	var bits: int = 16
	while file.get_position() + 8 <= size:
		var id: String = file.get_buffer(4).get_string_from_ascii()
		var length: int = file.get_32()
		var next: int = file.get_position() + length + (length & 1)
		if id == "fmt ":
			format = file.get_16()
			count = file.get_16()
			rate = file.get_32()
			file.get_32()
			file.get_16()
			bits = file.get_16()
			if format == 0xFFFE:
				file.get_32()
				file.get_32()
				format = file.get_16()
		elif id == "data":
			var raw: PackedByteArray = file.get_buffer(mini(length, size - file.get_position()))
			return {"rate": rate, "bits": bits, "channels": _decode(raw, count, bits, format == 3, false)}
		file.seek(next)
	push_error("DSP: WAV sem dados: " + path)
	return {}


static func _read_aiff(path: String) -> Dictionary:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		push_error("DSP: não abriu " + path)
		return {}
	file.big_endian = true
	var size: int = file.get_length()
	file.seek(12)
	var count: int = 1
	var rate: int = RATE
	var bits: int = 16
	while file.get_position() + 8 <= size:
		var id: String = file.get_buffer(4).get_string_from_ascii()
		var length: int = file.get_32()
		var next: int = file.get_position() + length + (length & 1)
		if id == "COMM":
			count = file.get_16()
			file.get_32()
			bits = file.get_16()
			# Taxa em ponto flutuante de 80 bits: expoente e 32 bits altos da mantissa bastam.
			var exponent: int = (file.get_16() & 0x7FFF) - 16383
			var mantissa: int = file.get_32()
			rate = roundi(float(mantissa) * pow(2.0, exponent - 31))
		elif id == "SSND":
			var offset: int = file.get_32()
			file.get_32()
			file.seek(file.get_position() + offset)
			var raw: PackedByteArray = file.get_buffer(length - 8 - offset)
			return {"rate": rate, "bits": bits, "channels": _decode(raw, count, bits, false, true)}
		file.seek(next)
	push_error("DSP: AIFF sem dados: " + path)
	return {}


static func _decode(raw: PackedByteArray, count: int, bits: int, floating: bool, big: bool) -> Array:
	var step: int = bits >> 3
	var frames: int = floori(float(raw.size()) / (step * count))
	var channels: Array = []
	for c in count:
		var data := PackedFloat32Array()
		data.resize(frames)
		var at: int = c * step
		for i in frames:
			var value: float = 0.0
			if floating:
				value = raw.decode_float(at)
			elif bits == 16:
				if big:
					var v: int = (raw[at] << 8) | raw[at + 1]
					value = float(v - 65536 if v >= 32768 else v) / 32768.0
				else:
					value = float(raw.decode_s16(at)) / 32768.0
			elif bits == 24:
				var v: int = (raw[at] << 16) | (raw[at + 1] << 8) | raw[at + 2] if big else (raw[at + 2] << 16) | (raw[at + 1] << 8) | raw[at]
				value = float(v - 16777216 if v >= 8388608 else v) / 8388608.0
			elif bits == 8:
				value = float(raw[at] - 128) / 128.0
			else:
				value = float(raw.decode_s32(at)) / 2147483648.0
			data[i] = value
			at += step * count
		channels.append(data)
	return channels


static func _read_mp3(path: String) -> Dictionary:
	var stream: AudioStreamMP3 = AudioStreamMP3.load_from_file(path)
	if stream == null:
		push_error("DSP: MP3 inválido: " + path)
		return {}
	var playback: AudioStreamPlayback = stream.instantiate_playback()
	playback.start()
	var rate: int = int(AudioServer.get_mix_rate())
	var total: int = int(stream.get_length() * rate)
	var left := PackedFloat32Array()
	var right := PackedFloat32Array()
	left.resize(total)
	right.resize(total)
	var done: int = 0
	while done < total:
		var block: PackedVector2Array = playback.mix_audio(1.0, mini(2048, total - done))
		if block.is_empty():
			break
		for i in block.size():
			left[done + i] = block[i].x
			right[done + i] = block[i].y
		done += block.size()
	return {"rate": rate, "bits": 0, "channels": [left, right]}


## Grava WAV 16 bits. Com "loop", inclui o chunk "smpl" que o importador da Godot detecta.
static func write(path: String, channels: Array, rate: int = RATE, loop: bool = false) -> void:
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var count: int = channels.size()
	var frames: int = (channels[0] as PackedFloat32Array).size()
	var raw := PackedByteArray()
	raw.resize(frames * count * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = frames
	for c in count:
		var data: PackedFloat32Array = channels[c]
		for i in frames:
			# Pontilhado triangular de 1 LSB: evita distorção nas caudas baixas.
			var dither: float = (rng.randf() - rng.randf()) / 32768.0
			raw.encode_s16((i * count + c) * 2, clampi(roundi((data[i] + dither) * 32767.0), -32767, 32767))
	var file := FileAccess.open(path, FileAccess.WRITE)
	var extra: int = 68 if loop else 0
	file.store_buffer("RIFF".to_ascii_buffer())
	file.store_32(36 + raw.size() + extra)
	file.store_buffer("WAVEfmt ".to_ascii_buffer())
	file.store_32(16)
	file.store_16(1)
	file.store_16(count)
	file.store_32(rate)
	file.store_32(rate * count * 2)
	file.store_16(count * 2)
	file.store_16(16)
	file.store_buffer("data".to_ascii_buffer())
	file.store_32(raw.size())
	file.store_buffer(raw)
	if loop:
		file.store_buffer("smpl".to_ascii_buffer())
		for value: int in [60, 0, 0, floori(1000000000.0 / rate), 60, 0, 0, 0, 1, 0, 0, 0, 0, frames - 1, 0, 0]:
			file.store_32(value)
	file.close()


# ------------------------------------------------------------------ montagem
static func silence(seconds: float, rate: float = RATE) -> PackedFloat32Array:
	var data := PackedFloat32Array()
	data.resize(int(seconds * rate))
	return data


static func mono(channels: Array) -> PackedFloat32Array:
	var first: PackedFloat32Array = (channels[0] as PackedFloat32Array).duplicate()
	if channels.size() > 1:
		var second: PackedFloat32Array = channels[1]
		for i in first.size():
			first[i] = (first[i] + second[i]) * 0.5
	return first


## Reamostra com interpolação cúbica; ao reduzir a taxa, filtra antes contra rebatimento.
static func resample(data: PackedFloat32Array, from_rate: float, to_rate: float = RATE) -> PackedFloat32Array:
	if is_equal_approx(from_rate, to_rate):
		return data.duplicate()
	var source: PackedFloat32Array = data
	if to_rate < from_rate:
		source = lowpass(lowpass(data, to_rate * 0.45, 0.707, from_rate), to_rate * 0.45, 0.707, from_rate)
	return pitch(source, from_rate / to_rate)


## Lê o som a "ratio" vezes a velocidade (muda altura e duração).
static func pitch(data: PackedFloat32Array, ratio: float) -> PackedFloat32Array:
	var frames: int = maxi(int(data.size() / ratio), 1)
	var out := PackedFloat32Array()
	out.resize(frames)
	var last: int = data.size() - 1
	for i in frames:
		var at: float = i * ratio
		var k: int = int(at)
		var t: float = at - k
		var a: float = data[clampi(k - 1, 0, last)]
		var b: float = data[clampi(k, 0, last)]
		var c: float = data[clampi(k + 1, 0, last)]
		var d: float = data[clampi(k + 2, 0, last)]
		out[i] = b + 0.5 * t * (c - a + t * (2.0 * a - 5.0 * b + 4.0 * c - d + t * (3.0 * (b - c) + d - a)))
	return out


static func slice(data: PackedFloat32Array, from_s: float, to_s: float, rate: float = RATE) -> PackedFloat32Array:
	return data.slice(clampi(int(from_s * rate), 0, data.size()), clampi(int(to_s * rate), 0, data.size()))


## Soma "source" em "target" a partir de "at_s" segundos; cresce o alvo se preciso.
static func add(target: PackedFloat32Array, source: PackedFloat32Array, at_s: float = 0.0, amount: float = 1.0, rate: float = RATE) -> PackedFloat32Array:
	var start: int = int(at_s * rate)
	if start + source.size() > target.size():
		target.resize(start + source.size())
	for i in source.size():
		target[start + i] += source[i] * amount
	return target


static func gain(data: PackedFloat32Array, amount: float) -> PackedFloat32Array:
	var out: PackedFloat32Array = data.duplicate()
	for i in out.size():
		out[i] *= amount
	return out


static func peak(data: PackedFloat32Array) -> float:
	var value: float = 0.0
	for v: float in data:
		value = maxf(value, absf(v))
	return value


static func rms(data: PackedFloat32Array) -> float:
	var sum: float = 0.0
	for v: float in data:
		sum += v * v
	return sqrt(sum / maxi(data.size(), 1))


static func normalize(data: PackedFloat32Array, peak_db: float = -3.0) -> PackedFloat32Array:
	var value: float = peak(data)
	return gain(data, db_to_linear(peak_db) / value) if value > 0.00001 else data


## Nivela pelo RMS, com teto de pico por saturação suave.
static func level(data: PackedFloat32Array, rms_db: float, peak_db: float = -3.0) -> PackedFloat32Array:
	var value: float = rms(data)
	if value < 0.00001:
		return data
	var out: PackedFloat32Array = gain(data, db_to_linear(rms_db) / value)
	var top: float = db_to_linear(peak_db)
	var knee: float = top * 0.7
	for i in out.size():
		var x: float = out[i]
		var m: float = absf(x)
		if m > knee:
			out[i] = signf(x) * (knee + (top - knee) * tanh((m - knee) / (top - knee)))
	return out


static func fade(data: PackedFloat32Array, in_s: float, out_s: float, rate: float = RATE) -> PackedFloat32Array:
	var out: PackedFloat32Array = data.duplicate()
	var a: int = mini(int(in_s * rate), out.size())
	var b: int = mini(int(out_s * rate), out.size())
	for i in a:
		out[i] *= sin(PI * 0.5 * i / a)
	for i in b:
		out[out.size() - 1 - i] *= sin(PI * 0.5 * i / b)
	return out


## Envelope por pontos [tempo_s, ganho] interpolados linearmente.
static func envelope(data: PackedFloat32Array, points: Array, rate: float = RATE) -> PackedFloat32Array:
	var out: PackedFloat32Array = data.duplicate()
	var k: int = 0
	for i in out.size():
		var t: float = i / rate
		while k < points.size() - 2 and t > points[k + 1][0]:
			k += 1
		var a: Array = points[k]
		var b: Array = points[mini(k + 1, points.size() - 1)]
		var u: float = clampf((t - a[0]) / maxf(b[0] - a[0], 0.000001), 0.0, 1.0)
		out[i] *= lerpf(a[1], b[1], u)
	return out


static func decay(data: PackedFloat32Array, attack_s: float, tau_s: float, rate: float = RATE) -> PackedFloat32Array:
	var out: PackedFloat32Array = data.duplicate()
	for i in out.size():
		var t: float = i / rate
		out[i] *= minf(t / maxf(attack_s, 0.00001), 1.0) * exp(-maxf(t - attack_s, 0.0) / tau_s)
	return out


## Corta o silêncio das pontas.
static func trim(data: PackedFloat32Array, floor_db: float = -48.0, rate: float = RATE) -> PackedFloat32Array:
	var limit: float = db_to_linear(floor_db) * peak(data)
	var first: int = 0
	var last: int = data.size() - 1
	while first < last and absf(data[first]) < limit:
		first += 1
	while last > first and absf(data[last]) < limit:
		last -= 1
	return data.slice(maxi(first - int(0.003 * rate), 0), mini(last + int(0.03 * rate), data.size()))


## Emenda o fim no começo (potência constante): o resultado se repete sem estalo.
static func make_loop(data: PackedFloat32Array, cross_s: float, rate: float = RATE) -> PackedFloat32Array:
	var cross: int = int(cross_s * rate)
	var length: int = data.size() - cross
	var out: PackedFloat32Array = data.slice(0, length)
	for i in cross:
		var t: float = float(i) / cross
		out[i] = data[i] * sin(PI * 0.5 * t) + data[length + i] * cos(PI * 0.5 * t)
	return out


## Aplica um filtro a um loop sem criar emenda: processa duas voltas e devolve a segunda.
static func wrap(data: PackedFloat32Array, process: Callable) -> PackedFloat32Array:
	var twice: PackedFloat32Array = data.duplicate()
	twice.append_array(data)
	return (process.call(twice) as PackedFloat32Array).slice(data.size(), data.size() * 2)


# ------------------------------------------------------------------ filtros (RBJ)
static func biquad(data: PackedFloat32Array, b0: float, b1: float, b2: float, a0: float, a1: float, a2: float) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(data.size())
	b0 /= a0
	b1 /= a0
	b2 /= a0
	a1 /= a0
	a2 /= a0
	var x1: float = 0.0
	var x2: float = 0.0
	var y1: float = 0.0
	var y2: float = 0.0
	for i in data.size():
		var x: float = data[i]
		var y: float = b0 * x + b1 * x1 + b2 * x2 - a1 * y1 - a2 * y2
		x2 = x1
		x1 = x
		y2 = y1
		y1 = y
		out[i] = y
	return out


static func lowpass(data: PackedFloat32Array, hz: float, q: float = 0.707, rate: float = RATE) -> PackedFloat32Array:
	var w: float = TAU * minf(hz, rate * 0.49) / rate
	var alpha: float = sin(w) / (2.0 * q)
	var c: float = cos(w)
	return biquad(data, (1.0 - c) * 0.5, 1.0 - c, (1.0 - c) * 0.5, 1.0 + alpha, -2.0 * c, 1.0 - alpha)


static func highpass(data: PackedFloat32Array, hz: float, q: float = 0.707, rate: float = RATE) -> PackedFloat32Array:
	var w: float = TAU * minf(hz, rate * 0.49) / rate
	var alpha: float = sin(w) / (2.0 * q)
	var c: float = cos(w)
	return biquad(data, (1.0 + c) * 0.5, -(1.0 + c), (1.0 + c) * 0.5, 1.0 + alpha, -2.0 * c, 1.0 - alpha)


static func bandpass(data: PackedFloat32Array, hz: float, q: float = 1.0, rate: float = RATE) -> PackedFloat32Array:
	var w: float = TAU * minf(hz, rate * 0.49) / rate
	var alpha: float = sin(w) / (2.0 * q)
	var c: float = cos(w)
	return biquad(data, alpha, 0.0, -alpha, 1.0 + alpha, -2.0 * c, 1.0 - alpha)


static func peaking(data: PackedFloat32Array, hz: float, q: float, boost_db: float, rate: float = RATE) -> PackedFloat32Array:
	var w: float = TAU * minf(hz, rate * 0.49) / rate
	var alpha: float = sin(w) / (2.0 * q)
	var c: float = cos(w)
	var a: float = pow(10.0, boost_db / 40.0)
	return biquad(data, 1.0 + alpha * a, -2.0 * c, 1.0 - alpha * a, 1.0 + alpha / a, -2.0 * c, 1.0 - alpha / a)


## Passa-banda cuja frequência segue uma função do tempo (varreduras).
static func sweep(data: PackedFloat32Array, hz_at: Callable, q: float, rate: float = RATE) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(data.size())
	var low: float = 0.0
	var band: float = 0.0
	var f: float = 0.0
	for i in data.size():
		if i % 32 == 0:
			f = 2.0 * sin(PI * minf(hz_at.call(i / rate), rate * 0.15) / rate)
		low += f * band
		var high: float = data[i] - low - band / q
		band += f * high
		out[i] = band / q
	return out


static func saturate(data: PackedFloat32Array, drive: float) -> PackedFloat32Array:
	var out: PackedFloat32Array = data.duplicate()
	var norm: float = tanh(drive)
	for i in out.size():
		out[i] = tanh(out[i] * drive) / norm
	return out


## Eco curto com realimentação, para dar corpo metálico ou de galpão.
static func comb(data: PackedFloat32Array, delay_s: float, feedback: float, tail_s: float = 0.0, rate: float = RATE) -> PackedFloat32Array:
	var out: PackedFloat32Array = data.duplicate()
	out.resize(data.size() + int(tail_s * rate))
	var d: int = maxi(int(delay_s * rate), 1)
	for i in range(d, out.size()):
		out[i] += out[i - d] * feedback
	return out


# ------------------------------------------------------------------ geradores
static func noise(seconds: float, seed_value: int, rate: float = RATE) -> PackedFloat32Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var data := PackedFloat32Array()
	data.resize(int(seconds * rate))
	for i in data.size():
		data[i] = rng.randf_range(-1.0, 1.0)
	return data


## Ruído rosado (aproximação de Paul Kellet).
static func pink(seconds: float, seed_value: int, rate: float = RATE) -> PackedFloat32Array:
	var data: PackedFloat32Array = noise(seconds, seed_value, rate)
	var b0: float = 0.0
	var b1: float = 0.0
	var b2: float = 0.0
	for i in data.size():
		var w: float = data[i]
		b0 = 0.99765 * b0 + w * 0.099046
		b1 = 0.963 * b1 + w * 0.2965164
		b2 = 0.57 * b2 + w * 1.0526913
		data[i] = (b0 + b1 + b2 + w * 0.1848) * 0.18
	return data


## Seno (ou harmônicos) com frequência dada por uma função do tempo.
static func tone(seconds: float, hz_at: Callable, harmonics: Array = [1.0], rate: float = RATE) -> PackedFloat32Array:
	var data := PackedFloat32Array()
	data.resize(int(seconds * rate))
	var phase: float = 0.0
	for i in data.size():
		phase += float(hz_at.call(i / rate)) / rate
		var value: float = 0.0
		for h in harmonics.size():
			value += sin(TAU * phase * (h + 1)) * float(harmonics[h])
		data[i] = value
	return data


## Nota de timbre percussivo: parciais [razão, ganho, decaimento_s].
static func strike(hz: float, partials: Array, seconds: float, rate: float = RATE) -> PackedFloat32Array:
	var data := PackedFloat32Array()
	data.resize(int(seconds * rate))
	for p: Array in partials:
		var step: float = TAU * hz * float(p[0]) / rate
		if step > PI * 0.9:
			continue
		for i in data.size():
			data[i] += sin(step * i) * float(p[1]) * exp(-(i / rate) / float(p[2]))
	return fade(data, 0.002, 0.02, rate)


## Grãos: estalos curtos filtrados, espalhados ao acaso ("density" por segundo). Dão pedrisco,
## galhos, crepitação e respingos. Dá a volta no fim, então serve para loops.
static func grains(seconds: float, density: float, hz: Vector2, length_s: Vector2, level_range: Vector2, q: float, seed_value: int, rate: float = RATE) -> PackedFloat32Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var data: PackedFloat32Array = silence(seconds, rate)
	for k in int(seconds * density):
		var n: int = maxi(int(rng.randf_range(length_s.x, length_s.y) * rate), 8)
		var grain := PackedFloat32Array()
		grain.resize(n)
		for i in n:
			grain[i] = rng.randf_range(-1.0, 1.0) * exp(-5.0 * i / float(n))
		grain = bandpass(grain, exp(rng.randf_range(log(hz.x), log(hz.y))), q, rate)
		var start: int = rng.randi_range(0, data.size() - 1)
		var amount: float = rng.randf_range(level_range.x, level_range.y)
		for i in n:
			data[(start + i) % data.size()] += grain[i] * amount
	return data


## Bolhas: senos curtos que sobem de altura (água e lama).
static func bubbles(seconds: float, density: float, hz: Vector2, length_s: Vector2, rise: float, seed_value: int, rate: float = RATE) -> PackedFloat32Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var data: PackedFloat32Array = silence(seconds, rate)
	for k in int(seconds * density):
		var n: int = int(rng.randf_range(length_s.x, length_s.y) * rate)
		var base: float = exp(rng.randf_range(log(hz.x), log(hz.y)))
		var start: int = rng.randi_range(0, data.size() - 1)
		var amount: float = rng.randf_range(0.2, 1.0)
		var phase: float = 0.0
		for i in n:
			var t: float = float(i) / n
			phase += base * (1.0 + rise * t) / rate
			data[(start + i) % data.size()] += sin(TAU * phase) * sin(PI * t) * (1.0 - t) * amount
	return data


## Ondulação periódica e suave (0..1) para modular loops sem emenda.
static func wobble(count: int, cycles: Array, seed_value: int) -> PackedFloat32Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var data := PackedFloat32Array()
	data.resize(count)
	var phases: Array = cycles.map(func(_c: int) -> float: return rng.randf() * TAU)
	for i in count:
		var value: float = 0.0
		for k in cycles.size():
			value += sin(TAU * int(cycles[k]) * i / count + phases[k])
		data[i] = 0.5 + 0.5 * value / cycles.size()
	return data


static func multiply(data: PackedFloat32Array, other: PackedFloat32Array, floor_gain: float = 0.0) -> PackedFloat32Array:
	var out: PackedFloat32Array = data.duplicate()
	for i in out.size():
		out[i] *= floor_gain + (1.0 - floor_gain) * other[i % other.size()]
	return out
