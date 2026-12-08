extends SceneTree
## Grava a licença da Godot e os avisos de terceiros, lidos do próprio motor, na pasta dada depois
## de "--". Chamado por build_release.ps1; nada aqui entra no jogo.


func _init() -> void:
	var dir: String = OS.get_cmdline_user_args()[0]
	_write(dir.path_join("Godot-LICENSE.txt"), "Godot Engine %s\n\n%s" % [Engine.get_version_info().string, Engine.get_license_text()])
	var text := "Componentes de terceiros distribuídos com a Godot Engine %s.\n" % Engine.get_version_info().string
	text += "Lista informada pelo próprio motor (inclui componentes usados só pelo editor).\n"
	for component: Dictionary in Engine.get_copyright_info():
		text += "\n%s\n" % component.name
		for part: Dictionary in component.parts:
			for line: String in part.copyright:
				text += "  Copyright %s\n" % line
			text += "  Licença: %s\n" % part.license
	var licenses: Dictionary = Engine.get_license_info()
	for license_name: String in licenses:
		text += "\n======================================================================\n%s\n\n%s\n" % [license_name, licenses[license_name]]
	_write(dir.path_join("Godot-TERCEIROS.txt"), text)
	quit()


func _write(path: String, text: String) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(text)
	file.close()
