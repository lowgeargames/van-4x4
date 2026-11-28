#!/usr/bin/env python3
"""WP-03C: prepara os recursos de arte da Serra da Represa a partir da biblioteca externa.

Nao altera a biblioteca (somente leitura). Gera derivados dentro de game/assets/environment:
  - serra/textures/*.jpg        detalhes 512 px dos materiais Poly Haven (media neutra, contraste reduzido)
  - serra/workshop/{city,factory} GLB selecionados dos kits Kenney + colormap recolorido
  - quaternius_nature/          modelos extras do Stylized Nature MegaKit (copias sem alteracao)

Uso: python3 tools/art/prepare_serra_art_assets.py <pasta_Assets> <raiz_do_repositorio>
Requer Pillow e numpy. Idempotente: sobrescreve apenas os derivados listados aqui.
"""
import colorsys
import shutil
import sys
from pathlib import Path

import numpy as np
from PIL import Image

ASSETS = Path(sys.argv[1])
REPO = Path(sys.argv[2])
ENV = REPO / "game/assets/environment"
SERRA = ENV / "serra"
QUAT = ENV / "quaternius_nature"
NATURE = ASSETS / "Stylized Nature MegaKit[Standard]" / "glTF"

# nome final -> (pasta Poly Haven, mapa difuso, forca do detalhe)
POLYHAVEN = {
	"grass": ("grass_ground_1k.blend", "grass_ground_diff_1k.jpg", 0.70),
	"forest": ("forest_floor_1k.blend", "forest_floor_diff_1k.jpg", 0.70),
	"road": ("dirt_aerial_03_1k.blend", "dirt_aerial_03_diff_1k.jpg", 0.75),
	"gravel": ("gravel_ground_01_1k.blend", "gravel_ground_01_diff_1k.jpg", 0.70),
	"mud": ("red_dirt_mud_01_1k.blend", "red_dirt_mud_01_diff_1k.jpg", 0.70),
	"rock_ground": ("rock_ground_02_1k.blend", "rock_ground_02_diff_1k.jpg", 0.65),
	"rock_face": ("rock_face_1k.blend", "rock_face_diff_1k.jpg", 0.70),
}
CITY = ["building-s", "building-i", "building-p", "detail-tank-large", "detail-tank",
	"shipping-container-a", "shipping-container-b", "water-tower"]
FACTORY = ["box-large", "box-long", "box-small", "box-wide", "machine", "pipe-large-long",
	"pipe-large-bend", "pipe-large-valve", "hopper-round", "cone", "warning-orange",
	"warning-traffic", "structure-yellow-short", "structure-yellow-medium",
	"indicator-special-lines", "indicator-special-area"]
NATURE_EXTRA = ["CommonTree_2", "CommonTree_4", "Pine_2", "Pine_4", "Pine_5", "Plant_1", "Plant_1_Big",
	"Plant_7", "Flower_3_Group", "Flower_4_Group", "Clover_1", "Clover_2", "Grass_Common_Tall",
	"Grass_Wispy_Short", "Grass_Wispy_Tall", "Mushroom_Common", "Mushroom_Laetiporus"]


def detail_map(src: Path, dst: Path, strength: float) -> None:
	"""Guarda razao/2: media 0,5 por canal, de modo que o shader multiplique por 2 e mantenha a cor da paleta."""
	img = Image.open(src).convert("RGB").resize((512, 512), Image.LANCZOS)
	a = np.asarray(img, dtype=np.float32) / 255.0
	mean = a.reshape(-1, 3).mean(0)
	ratio = 1.0 + (a / mean - 1.0) * strength
	out = np.clip(ratio / 2.0, 0.0, 1.0)
	dst.parent.mkdir(parents=True, exist_ok=True)
	Image.fromarray((out * 255 + 0.5).astype(np.uint8)).save(dst, quality=92)


def warm_color(rgb):
	"""Paleta Kenney (roxo/azul) -> oficina de campo: cru, oliva e ferrugem; laranja de seguranca mantido."""
	r, g, b = [c / 255.0 for c in rgb]
	h, l, s = colorsys.rgb_to_hls(r, g, b)
	hd = h * 360.0
	if s < 0.08:
		# neutros: levemente quentes
		r, g, b = min(r * 1.04, 1.0), g * 1.0, b * 0.92
		return r, g, b
	if 196 <= hd <= 222 and (l > 0.78 or s >= 0.55):
		# vidros claros: azul esverdeado suave
		return colorsys.hls_to_rgb(195 / 360.0, l * 0.96, min(s, 0.42))
	if 225 <= hd <= 250 and s >= 0.38:
		# azul saturado de acento -> ferrugem
		return colorsys.hls_to_rgb(18 / 360.0, l, 0.42)
	if 196 <= hd <= 262:
		# cinza-azulado de estruturas: claros creme, medios salvia, escuros verde-musgo
		if l > 0.66:
			return colorsys.hls_to_rgb(42 / 360.0, min(l * 1.04, 0.93), 0.30)
		if l > 0.42:
			return colorsys.hls_to_rgb(88 / 360.0, l * 0.98, 0.17)
		return colorsys.hls_to_rgb(110 / 360.0, l * 0.95, 0.13)
	if 262 < hd <= 320:
		return colorsys.hls_to_rgb(38 / 360.0, l, min(s, 0.55))
	if 120 <= hd <= 175:
		return colorsys.hls_to_rgb(100 / 360.0, l * 0.9, s * 0.7)
	# laranja, amarelo, vermelho: apenas um pouco menos saturados
	return colorsys.hls_to_rgb(h, l, s * 0.92)


def recolor(src: Path, dst: Path) -> None:
	img = Image.open(src).convert("RGBA")
	px = np.asarray(img)
	flat = px.reshape(-1, 4)
	uniq, inv = np.unique(flat, axis=0, return_inverse=True)
	mapped = np.empty_like(uniq)
	for i, c in enumerate(uniq):
		r, g, b = warm_color(tuple(int(v) for v in c[:3]))
		mapped[i] = (round(r * 255), round(g * 255), round(b * 255), c[3])
	out = mapped[inv.reshape(-1)].reshape(px.shape)
	dst.parent.mkdir(parents=True, exist_ok=True)
	Image.fromarray(out.astype(np.uint8), "RGBA").save(dst, optimize=True)


def main() -> None:
	for name, (folder, file, strength) in POLYHAVEN.items():
		src = ASSETS / folder / "textures" / file
		detail_map(src, SERRA / "textures" / f"{name}.jpg", strength)
		print("textura", name, "<-", src.name)
	for kit, names, folder in (("kenney_city-kit-industrial_2.0", CITY, "city"), ("kenney_factory-kit_3.0", FACTORY, "factory")):
		root = ASSETS / kit / "Models" / "GLB format"
		out = SERRA / "workshop" / folder
		out.mkdir(parents=True, exist_ok=True)
		for n in names:
			shutil.copy2(root / f"{n}.glb", out / f"{n}.glb")
		recolor(root / "Textures" / "colormap.png", out / "Textures" / "colormap.png")
		shutil.copy2(ASSETS / kit / "License.txt", out / "License.txt")
		print("kit", kit, len(names), "modelos")
	for n in NATURE_EXTRA:
		for ext in (".gltf", ".bin"):
			shutil.copy2(NATURE / f"{n}{ext}", QUAT / f"{n}{ext}")
	shutil.copy2(NATURE / "Mushrooms.png", QUAT / "Mushrooms.png")
	print("quaternius extras", len(NATURE_EXTRA), "modelos + Mushrooms.png")


if __name__ == "__main__":
	main()
