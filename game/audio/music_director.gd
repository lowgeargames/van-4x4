extends Node
## Trilha do jogo (WP-12E): um só nó sob a raiz decide o que toca (menu, rádio da partida e
## encerramento), faz as passagens, abaixa nas interações e anuncia a faixa. Atravessa as trocas de
## cena. O volume do jogador é o barramento Music: aqui só entram multiplicadores temporários.

const AudioSettings = preload("res://scripts/audio_settings.gd")
const LoadingScreen = preload("res://scripts/ui/loading_screen.gd")
const RadioToast = preload("res://scripts/ui/radio_toast.gd")

const DIR := "res://audio/music/"
## "db" iguala o volume entre as gravações (medido por RMS); "end" é onde o som acaba, antes do
## silêncio que o arquivo traz no fim.
const TRACKS := {
	"take_the_lead": {"title": "Take the Lead", "artist": "Kevin MacLeod", "db": -3.5},
	"texas_techno": {"title": "Texas Techno", "artist": "Jason Shaw", "db": -3.0, "end": 164.0},
	"cool_rock": {"title": "Cool Rock", "artist": "Kevin MacLeod", "db": 2.0, "end": 204.6},
	"sax_rock_and_roll": {"title": "Sax, Rock, and Roll", "artist": "Kevin MacLeod", "db": -0.9, "end": 202.3},
	"dirt_road_traveler": {"title": "Dirt Road Traveler", "artist": "Jason Shaw", "db": -3.4, "end": 133.1},
	"skinny_leonard": {"title": "Skinny Leonard", "artist": "Jason Shaw", "db": -2.0, "end": 161.0},
	"heading_west": {"title": "Heading West", "artist": "Jason Shaw", "db": -2.3, "end": 278.6},
	"bustin_loose": {"title": "Bustin Loose W Lead", "artist": "Jason Shaw", "db": -5.4, "end": 128.2},
	"nickel_rock": {"title": "Nickel Rock", "artist": "Jason Shaw", "db": -3.9, "end": 170.2},
	"playful_saxophone_dance_beats": {"title": "Playful Saxophone Dance Beats", "artist": "StockTune", "db": 1.0},
}
const MENU_TRACK := "take_the_lead"
const OPENING_TRACK := "texas_techno"
const ENDING_TRACK := "playful_saxophone_dance_beats"
const RADIO: Array[String] = ["texas_techno", "cool_rock", "sax_rock_and_roll", "dirt_road_traveler",
	"skinny_leonard", "heading_west", "bustin_loose", "nickel_rock"]
## Frações do volume do jogador durante as interações.
const DUCK_PUZZLE: float = 0.3
const DUCK_FILM: float = 0.2
const DUCK_FINALE: float = 0.17
## Quanto o multiplicador anda por segundo (de 100% a 20% em pouco mais de meio segundo).
const DUCK_RATE: float = 1.4
const CROSSFADE: float = 2.5
const FADE_OUT: float = 1.0
## Silêncio curto entre o fim do plantão e o saxofone.
const ENDING_GAP: float = 0.35
## Faixa anunciada com atraso maior que isto já não é novidade.
const NEWS_LIFE: float = 45.0

enum Context { NONE, MENU, SESSION, ENDING }

static var _instance: Node

var context: Context = Context.NONE
## Faixa em primeiro plano (vazio = nenhuma).
var track: String = ""
var duck: float = 1.0
## Faixas iniciadas, para os testes.
var history: Array[String] = []
var toast: RadioToast

var _players: Array[AudioStreamPlayer] = []
var _ids: Array[String] = ["", ""]
var _fades: Array[float] = [0.0, 0.0]
var _targets: Array[float] = [0.0, 0.0]
var _rates: Array[float] = [1.0, 1.0]
var _active: int = 0
var _bag: Array[String] = []
## A partida da vez: informa o quanto abaixar e se dá para anunciar a faixa.
var _scene: Object
var _waiting: bool = false
var _ending_left: float = -1.0
var _news: bool = false
var _news_age: float = 0.0


## O nó é criado na primeira chamada e entra na árvore no quadro seguinte.
static func get_instance() -> Node:
	if not is_instance_valid(_instance):
		_instance = (load("res://audio/music_director.gd") as GDScript).new()
		_instance.name = "Musica"
		(Engine.get_main_loop() as SceneTree).root.add_child.call_deferred(_instance)
	return _instance


## Menu principal: a faixa própria, em laço. Chamar de novo não a reinicia.
static func menu() -> void:
	var music: Node = get_instance()
	if music.context == Context.MENU and music.track == MENU_TRACK:
		return
	music._enter(Context.MENU)
	music._play(MENU_TRACK, 0.8, true)


## Partida nova: a rádio recomeça pela abertura assim que a tela de preparo sai.
static func session(scene: Object) -> void:
	var music: Node = get_instance()
	music._enter(Context.SESSION)
	music._scene = scene
	music._waiting = true
	music._release(FADE_OUT)


## Relatório: a rádio some e entra o saxofone, em laço.
static func ending() -> void:
	var music: Node = get_instance()
	if music.context == Context.ENDING:
		return
	music.context = Context.ENDING
	music._waiting = false
	music._news = false
	music._release(FADE_OUT)
	music._ending_left = FADE_OUT + ENDING_GAP


func _init() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in 2:
		var player := AudioStreamPlayer.new()
		player.bus = &"Music" if AudioServer.get_bus_index(&"Music") >= 0 else &"Master"
		player.finished.connect(_on_finished.bind(i))
		add_child(player)
		_players.append(player)


func _ready() -> void:
	AudioSettings.load_and_apply()
	var layer := CanvasLayer.new()
	layer.layer = 6
	add_child(layer)
	toast = RadioToast.new()
	layer.add_child(toast)
	for player: AudioStreamPlayer in _players:
		if player.stream != null:
			player.play()


## Passa para a próxima faixa da rádio, sem repetir antes de a rodada acabar.
func skip_track() -> void:
	if context != Context.SESSION or _waiting:
		return
	if _bag.is_empty():
		_bag = RADIO.duplicate()
		_bag.shuffle()
		if _bag[0] == track:
			_bag.append(_bag.pop_front())
	_play(_bag.pop_front(), CROSSFADE, false)
	_announce()


## Volume atual do player em primeiro plano, em dB (para os testes).
func get_active_db() -> float:
	return _players[_active].volume_db


func get_position() -> float:
	return _players[_active].get_playback_position()


func _enter(next: Context) -> void:
	context = next
	_scene = null
	_waiting = false
	_ending_left = -1.0
	_news = false
	duck = 1.0
	if toast != null:
		toast.dismiss()


func _process(delta: float) -> void:
	# A cena que sai leva a música junto, atrás da tela de preparo.
	if LoadingScreen.is_active():
		_release(FADE_OUT)
	if _waiting and not LoadingScreen.is_covering():
		_start_radio()
	if _ending_left >= 0.0:
		_ending_left -= delta
		if _ending_left < 0.0:
			duck = 1.0
			_play(ENDING_TRACK, 0.05, true)
	var wanted: float = 1.0
	if context == Context.SESSION and is_instance_valid(_scene):
		wanted = _scene.music_duck()
	elif context == Context.ENDING and _ending_left >= 0.0:
		wanted = duck
	duck = move_toward(duck, wanted, DUCK_RATE * delta)
	_watch_end()
	for i in 2:
		_mix(i, delta)
	_update_toast(delta)


func _start_radio() -> void:
	_waiting = false
	_bag = RADIO.duplicate()
	_bag.erase(OPENING_TRACK)
	_bag.shuffle()
	_play(OPENING_TRACK, 0.1, false)
	_announce()


# A faixa seguinte entra por cima do fim desta.
func _watch_end() -> void:
	if context != Context.SESSION or _waiting or track.is_empty() or not _players[_active].playing:
		return
	if _players[_active].get_playback_position() >= float(TRACKS[track].end) - CROSSFADE:
		skip_track()


# Rede de segurança: um engasgo longo pode passar do ponto de troca.
func _on_finished(index: int) -> void:
	if index == _active and context == Context.SESSION:
		skip_track()


func _play(id: String, fade_in: float, loop: bool) -> void:
	_release(maxf(fade_in, 0.3))
	_active = 1 - _active
	var stream := load(DIR + id + ".mp3") as AudioStreamMP3
	stream.loop = loop
	var player: AudioStreamPlayer = _players[_active]
	player.stop()
	player.stream = stream
	_ids[_active] = id
	_fades[_active] = 0.0
	_targets[_active] = 1.0
	_rates[_active] = 1.0 / maxf(fade_in, 0.01)
	player.volume_db = -80.0
	if player.is_inside_tree():
		player.play()
	track = id
	history.append(id)


# Apaga a faixa em primeiro plano; o player a solta quando chega ao silêncio.
func _release(seconds: float) -> void:
	if _targets[_active] <= 0.0:
		return
	_targets[_active] = 0.0
	_rates[_active] = 1.0 / seconds
	track = ""


func _mix(i: int, delta: float) -> void:
	var player: AudioStreamPlayer = _players[i]
	if player.stream == null:
		return
	_fades[i] = move_toward(_fades[i], _targets[i], _rates[i] * delta)
	if _fades[i] <= 0.0 and _targets[i] <= 0.0:
		# Só a faixa em uso fica na memória.
		player.stop()
		player.stream = null
		return
	player.volume_db = float(TRACKS[_ids[i]].db) + linear_to_db(maxf(_fades[i] * duck, 0.0001))


func _announce() -> void:
	_news = true
	_news_age = 0.0


# A faixa só é anunciada com o jogador dirigindo e a música audível.
func _update_toast(delta: float) -> void:
	if toast == null:
		return
	var paused: bool = get_tree().paused
	var audible: bool = AudioSettings.get_volume("music") > 0.001 and AudioSettings.get_volume("master") > 0.001
	var free: bool = (context == Context.SESSION and audible and not paused and is_instance_valid(_scene)
		and _scene.music_driving())
	toast.visible = free and toast.left > 0.0
	if not paused and _news:
		_news_age += delta
		if _news_age > NEWS_LIFE:
			_news = false
	if free and _news and not track.is_empty():
		_news = false
		toast.present(TRACKS[track].title, TRACKS[track].artist)
	elif free:
		toast.advance(delta)
	elif not paused:
		toast.dismiss()


func _exit_tree() -> void:
	for player: AudioStreamPlayer in _players:
		player.stop()
		player.stream = null
