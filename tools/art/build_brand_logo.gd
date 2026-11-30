extends SceneTree
## Recorta o logo da Low Gear Games da arte original (fundo escuro) e troca o fundo por
## transparência, pela luminosidade. A arte original fica fora do repositório.
##   godot --headless --path game --script <caminho deste arquivo> -- <arte original>

const OUTPUT := "res://assets/ui/brand/low_gear_games.png"
## Região da engrenagem com o nome do estúdio, em fração da arte.
const REGION := Rect2(0.325, 0.06, 0.35, 0.50)
## Abaixo de DARK é fundo; acima de LIGHT é tinta.
const DARK: float = 0.22
const LIGHT: float = 0.50
const HEIGHT: int = 320


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var art := Image.load_from_file(args[0]) if not args.is_empty() else null
	if art == null:
		push_error("build_brand_logo: informe a arte original depois de --.")
		quit(1)
		return
	art.convert(Image.FORMAT_RGBA8)
	var size := Vector2(art.get_size())
	var logo: Image = art.get_region(Rect2i(Vector2i(REGION.position * size), Vector2i(REGION.size * size)))
	for y in logo.get_height():
		for x in logo.get_width():
			var color: Color = logo.get_pixel(x, y)
			var ink: float = maxf(color.r, maxf(color.g, color.b))
			color.a = smoothstep(DARK, LIGHT, ink)
			logo.set_pixel(x, y, color)
	var used: Rect2i = logo.get_used_rect()
	logo = logo.get_region(used)
	logo.resize(roundi(float(logo.get_width()) * HEIGHT / logo.get_height()), HEIGHT, Image.INTERPOLATE_LANCZOS)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUTPUT.get_base_dir()))
	var error: Error = logo.save_png(OUTPUT)
	print("logo: ", OUTPUT, " ", logo.get_size(), " ", error_string(error))
	quit(0 if error == OK else 1)
