extends "res://scripts/loading_sequence.gd"
## Instalação do módulo na captação (WP-12D): o mesmo içamento do pátio no sentido contrário. O pórtico
## tira o módulo do bagageiro e o encaixa no berço do conjunto de bombeamento, atrás da vaga.

## Câmera a leste do pórtico: a van, o módulo no ar e o berço.
const INSTALL_VIEW := [Vector3(6.0, 5.0, -9.8), Vector3(-8.0, 2.4, -14.0), Vector3(4.0, 4.4, -11.8), Vector3(-8.0, 2.0, -16.8), 56.0]

var _effects: Effects


func setup_install(intake: Node3D, effects: Effects, van: VanController, controller: SessionController) -> void:
	setup(intake, van, controller)
	_effects = effects
	_seated_text = "Módulo instalado"


# O módulo do teto passa a ser o do pórtico no mesmo quadro: nunca há dois nem nenhum.
func _prepare() -> void:
	_from = _van.global_transform * Transform3D(Basis.IDENTITY, Effects.ROOF)
	_to = _yard.socket()
	_effects.unload_module()
	_yard.module.global_transform = _from
	_yard.module.show()


func _view() -> Array:
	return [_world(INSTALL_VIEW[0]), _world(INSTALL_VIEW[1]), _world(INSTALL_VIEW[2]), _world(INSTALL_VIEW[3]), INSTALL_VIEW[4]]


func _apply_final() -> void:
	super()
	_yard.module.global_transform = _to
	_yard.confirm_module()


func _handover() -> void:
	pass


# Encaixado, mas ainda sem pressão: o indicador do berço acende e a estação segue em âmbar.
func _seat() -> void:
	super()
	_yard.confirm_module()
