extends RefCounted
## Peças comuns do áudio (WP-05): players reaproveitados, loops e suavização.

const SILENT_DB: float = -80.0
const DIR := "res://audio/"


## Player 2D pronto para uso, filho de "parent". Barramento ausente recai em Master.
static func player(parent: Node, stream: AudioStream, bus: StringName, polyphony: int = 1) -> AudioStreamPlayer:
	var node := AudioStreamPlayer.new()
	node.stream = stream
	node.bus = bus if AudioServer.get_bus_index(bus) >= 0 else &"Master"
	node.volume_db = SILENT_DB
	node.max_polyphony = polyphony
	parent.add_child(node)
	return node


static func sound(path: String) -> AudioStreamWAV:
	return load(DIR + path) as AudioStreamWAV


## Loop garantido mesmo que a importação não detecte o chunk do WAV.
static func loop(path: String) -> AudioStreamWAV:
	var stream: AudioStreamWAV = sound(path)
	if stream != null and stream.loop_mode == AudioStreamWAV.LOOP_DISABLED:
		stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		stream.loop_begin = 0
		stream.loop_end = int(stream.get_length() * stream.mix_rate)
	return stream


## Suavização exponencial independente da taxa de quadros.
static func approach(current: float, target: float, rate: float, delta: float) -> float:
	return lerpf(current, target, 1.0 - exp(-rate * delta))


## Mantém um loop conforme o ganho: começa num ponto qualquer e para quando some.
static func drive(node: AudioStreamPlayer, gain: float, volume_db: float, pitch: float = 1.0) -> void:
	if gain <= 0.002:
		if node.playing:
			node.stop()
		return
	node.volume_db = volume_db + linear_to_db(gain)
	node.pitch_scale = clampf(pitch, 0.25, 3.0)
	if not node.playing:
		node.play(randf() * node.stream.get_length())


static func shot(node: AudioStreamPlayer, volume_db: float, pitch: float = 1.0) -> void:
	node.volume_db = volume_db
	node.pitch_scale = pitch
	node.play()
