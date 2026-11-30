extends "res://scripts/session_results.gd"
## Relatório do plantão (WP-03E): abastecimento, duração do atendimento, distância válida e uma
## façanha, se houve. Sem créditos, medalhas nem pagamento. Mesmos sinais e botões do relatório.

const HINT := "Quer outra linha? Na volta, experimente a outra passagem: o vau é curto, a estrada sul mantém o embalo."

var _feat: Label
var _hint: Label
var _fade: Tween


func _ready() -> void:
	super()
	_restart.text = "REPETIR PLANTÃO"
	_menu.text = "MENU"
	_entries.elapsed_time.control.get_child(0).text = "TEMPO DE ATENDIMENTO"
	_entries.distance.control.get_child(0).text = "DISTÂNCIA PERCORRIDA"
	var content: Node = _summary.get_parent()
	_feat = _label("", 30, YELLOW)
	_hint = _label(HINT, 24, MUTED)
	_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hint.custom_minimum_size.x = 820.0
	for label: Label in [_feat, _hint]:
		content.add_child(label)
		content.move_child(label, _summary.get_index() + (1 if label == _feat else 2))
	# Pontuação, pagamento e listas de impactos são do protótipo de serviços.
	content.get_node("Body").hide()
	content.get_node("Notice").hide()


func present(final_results: Dictionary) -> void:
	_cancel_animation()
	_play_arrival()
	_results = final_results.duplicate(true)
	_results.make_read_only()
	_title.text = "ABASTECIMENTO RESTABELECIDO"
	_title.add_theme_font_size_override("font_size", 54)
	_subtitle.text = "O VALE VOLTOU A TER ÁGUA · %d/%d ETAPAS" % [_results.get("services_completed", 0), _results.get("services_total", 0)]
	var seconds: int = int(_results.get("elapsed_time", 0.0))
	# Minutos inteiros de propósito: o resto vai para os segundos.
	var minutes: int = floori(seconds / 60.0)
	_entries.elapsed_time.label.text = "%d min %02d s" % [minutes, seconds % 60] if minutes > 0 else "%d s" % seconds
	var meters: float = _results.get("distance", 0.0)
	_entries.distance.label.text = ("%.2f km" % (meters / 1000.0)).replace(".", ",") if meters >= 1000.0 else "%d m" % roundi(meters)
	for key: String in ["elapsed_time", "distance"]:
		_entries[key].control.modulate.a = 1.0
		_entries[key].control.visible = true
	_feat.text = _describe_feat(_results)
	_feat.visible = not _feat.text.is_empty()
	_sheet.custom_minimum_size.x = 900.0
	_skip.hide()
	_restart.disabled = false
	_menu.disabled = false
	_revealed = true
	show()
	_shade.modulate.a = 0.0
	_sheet.modulate.a = 0.0
	_sheet.scale = Vector2.ONE
	_fade = create_tween().set_parallel(true)
	_fade.tween_property(_shade, "modulate:a", 1.0, 0.3)
	_fade.tween_property(_sheet, "modulate:a", 1.0, 0.35)
	_restart.grab_focus()


func show_all() -> void:
	_cancel_animation()
	_shade.modulate.a = 1.0
	_sheet.modulate.a = 1.0
	_restart.grab_focus()


func _cancel_animation() -> void:
	super()
	if _fade != null and _fade.is_valid():
		_fade.kill()


# Só façanhas que o monitor validou durante o atendimento.
static func _describe_feat(results: Dictionary) -> String:
	var parts := PackedStringArray()
	if int(results.get("jumps", 0)) > 0:
		parts.append(("Maior salto: %.1f m" % results.get("longest_jump", 0.0)).replace(".", ","))
	var rotations: int = results.get("rotations", 0)
	if rotations > 0:
		parts.append("1 giro" if rotations == 1 else "%d giros" % rotations)
	var combo: int = results.get("best_combo", 0)
	if combo >= 2:
		parts.append("melhor combo: %d façanhas" % combo)
	return " · ".join(parts)
