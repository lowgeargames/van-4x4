#!/usr/bin/env python3
"""WP-03C: gera game/scenes/world/oficina_serra.tscn (composicao ambiental da oficina).

Le as dimensoes reais dos GLB selecionados (em game/assets/environment/serra/workshop) e escreve a cena em texto.
Coordenadas em metros, relativas ao marcador Sites/Oficina (patio plano de 34 x 26 m: x -17..17, z -13..13).
A estrada passa pelo patio na diagonal: chega por +x/+z (ESE) e sai por -x/-z (NO). Verificacoes impressas no fim.

Uso: python3 tools/art/build_oficina_scene.py <raiz_do_repositorio>
"""
import json
import math
import struct
import sys
from pathlib import Path

REPO = Path(sys.argv[1])
WORKSHOP = REPO / "game/assets/environment/serra/workshop"
OUT = REPO / "game/scenes/world/oficina_serra.tscn"
RES = "res://assets/environment/serra/workshop"

# (nome, kit, modelo, x, z, yaw em graus, escala, y, colisao)
ITEMS = [
	("Garagem", "city", "building-s", 9.2, -9.6, 0, 6.0, 0.0, True),
	("Escritorio", "city", "building-p", 13.8, -2.4, -90, 4.5, 0.0, True),
	("Galpao", "city", "building-i", -12.6, 8.3, 90, 5.0, 0.0, True),
	("CaixaDagua", "city", "water-tower", -15.3, -3.8, 0, 4.0, 0.0, True),
	("ContainerA", "city", "shipping-container-a", -11.4, 0.8, 0, 2.0, 0.0, True),
	("ContainerB", "city", "shipping-container-b", -11.4, 0.8, 6, 2.0, 2.58, False),
	("TanqueA", "city", "detail-tank-large", -4.6, 10.9, 0, 3.0, 0.0, True),
	("TanqueB", "city", "detail-tank-large", 0.6, 10.9, 180, 3.0, 0.0, True),
	("Duto", "factory", "pipe-large-long", -2.0, 10.9, 0, 1.3, 0.9, False),
	("Silo", "factory", "hopper-round", -15.8, 5.0, 0, 2.5, 0.0, True),
	("Compressor", "factory", "machine", 6.3, -4.2, 0, 2.0, 0.0, True),
	("CaixaGrande", "factory", "box-large", 3.5, -5.6, 0, 1.5, 0.0, True),
	("CaixaLarga", "factory", "box-wide", 3.5, -5.6, 20, 1.4, 0.83, False),
	("CaixaPequena", "factory", "box-small", 3.7, -4.0, 35, 1.3, 0.0, True),
	("Placa1", "factory", "warning-traffic", -3.5, -12.5, 0, 1.5, 0.0, False),
	("Placa2", "factory", "warning-orange", -10.2, -3.2, 0, 1.4, 0.0, False),
]
# Cones e barreiras nos ombros da estrada de entrada e de saida.
for i, (x, z) in enumerate([(10.2, 0.3), (5.6, 8.5), (10.8, 11.4), (-2.8, -10.65), (-9.9, -4.8)]):
	ITEMS.append((f"Cone{i + 1}", "factory", "cone", x, z, i * 37, 2.4, 0.0, False))
for i in range(5):
	ITEMS.append((f"Barreira{i + 1}", "factory", "structure-yellow-short", 5.8 + i * 1.9, 13.0, 90, 1.6, 0.0, False))

ROAD_IN = (68.0, 38.0)    # direcao da estrada que chega (relativa ao patio)
ROAD_OUT = (-42.0, -51.0)  # direcao da estrada que sai
HALF_ROAD = 3.5
SPAWN_CLEAR = 4.3


def glb_box(path):
	data = path.read_bytes()
	length = struct.unpack("<I", data[12:16])[0]
	gltf = json.loads(data[20:20 + length])
	lo, hi = [1e9] * 3, [-1e9] * 3
	for mesh in gltf["meshes"]:
		for prim in mesh["primitives"]:
			acc = gltf["accessors"][prim["attributes"]["POSITION"]]
			lo = [min(a, b) for a, b in zip(lo, acc["min"])]
			hi = [max(a, b) for a, b in zip(hi, acc["max"])]
	return lo, hi


def rot(x, z, yaw):
	# Rotacao em Y do Godot: +x gira para -z.
	a = math.radians(yaw)
	return x * math.cos(a) + z * math.sin(a), -x * math.sin(a) + z * math.cos(a)


def dist_to_ray(px, pz, d):
	n = math.hypot(*d)
	dx, dz = d[0] / n, d[1] / n
	t = px * dx + pz * dz
	if t <= 0:
		return math.hypot(px, pz)
	return abs(px * dz - pz * dx)


def basis_cols(yaw, s):
	a = math.radians(yaw)
	c, sn = math.cos(a) * s, math.sin(a) * s
	return f"{c:.5f}, 0, {-sn:.5f}, 0, {s:.5f}, 0, {sn:.5f}, 0, {c:.5f}"


def main():
	ext, subs, nodes, cols = [], [], [], []
	ext_ids = {}
	ext.append('[ext_resource type="Script" path="res://scripts/oficina_serra.gd" id="1_script"]')
	ext.append('[ext_resource type="FontFile" path="res://assets/ui/fonts/BarlowCondensed-Bold.ttf" id="2_font"]')
	problems = []
	rects = []
	for name, kit, model, x, z, yaw, s, y, collide in ITEMS:
		key = (kit, model)
		if key not in ext_ids:
			ext_ids[key] = f"m{len(ext_ids) + 3}"
			ext.append(f'[ext_resource type="PackedScene" path="{RES}/{kit}/{model}.glb" id="{ext_ids[key]}"]')
		lo, hi = glb_box(WORKSHOP / kit / f"{model}.glb")
		nodes.append(f'[node name="{name}" parent="." instance=ExtResource("{ext_ids[key]}")]\n'
			f'transform = Transform3D({basis_cols(yaw, s)}, {x}, {y}, {z})\n')
		# Pegada no plano (cantos girados) para as verificacoes.
		corners = []
		for cx in (lo[0] * s, hi[0] * s):
			for cz in (lo[2] * s, hi[2] * s):
				rx, rz = rot(cx, cz, yaw)
				corners.append((x + rx, z + rz))
		xs, zs = [c[0] for c in corners], [c[1] for c in corners]
		rects.append((name, min(xs), max(xs), min(zs), max(zs), y, y + hi[1] * s))
		probe = corners + [((a[0] + b[0]) / 2, (a[1] + b[1]) / 2) for a in corners for b in corners]
		need = SPAWN_CLEAR if collide else 3.6
		near = min(min(dist_to_ray(px, pz, ROAD_IN), dist_to_ray(px, pz, ROAD_OUT)) for px, pz in probe)
		if near < need:
			problems.append(f"{name}: {near:.1f} m da estrada (minimo {need})")
		if max(abs(px) for px, _ in probe) > 19.5 or max(abs(pz) for _, pz in probe) > 14.5:
			problems.append(f"{name}: fora do patio por mais de 2,5 m")
		if collide:
			cxm, czm = (lo[0] + hi[0]) / 2 * s, (lo[2] + hi[2]) / 2 * s
			rx, rz = rot(cxm, czm, yaw)
			sid = f"Box_{name}"
			subs.append(f'[sub_resource type="BoxShape3D" id="{sid}"]\nsize = Vector3({(hi[0] - lo[0]) * s:.3f}, {(hi[1] - lo[1]) * s:.3f}, {(hi[2] - lo[2]) * s:.3f})\n')
			cols.append(f'[node name="Col_{name}" type="CollisionShape3D" parent="Colisoes"]\n'
				f'transform = Transform3D({basis_cols(yaw, 1.0)}, {x + rx:.3f}, {y + (hi[1] + lo[1]) / 2 * s:.3f}, {z + rz:.3f})\n'
				f'shape = SubResource("{sid}")\n')
	# Sobreposicoes entre pegadas de objetos solidos (ignora empilhados: y diferente).
	solid = [r for r, it in zip(rects, ITEMS) if it[8] and it[7] == 0.0]
	for i, a in enumerate(solid):
		for b in solid[i + 1:]:
			if a[1] < b[2] and b[1] < a[2] and a[3] < b[4] and b[3] < a[4]:
				problems.append(f"sobreposicao: {a[0]} x {b[0]}")
	letreiro = ('[node name="Letreiro" type="Label3D" parent="."]\n'
		'transform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, 9.2, 4.0, -6.72)\n'
		'modulate = Color(0.98, 0.92, 0.76, 1)\noutline_modulate = Color(0.16, 0.12, 0.08, 1)\n'
		'text = "OFICINA 4X4"\nfont = ExtResource("2_font")\nfont_size = 96\noutline_size = 16\npixel_size = 0.011\n')
	body = ('[node name="Colisoes" type="StaticBody3D" parent="."]\n')
	text = ("[gd_scene format=3]\n\n" + "\n".join(ext) + "\n\n" + "\n".join(subs) + "\n"
		'[node name="OficinaSerra" type="Node3D"]\nscript = ExtResource("1_script")\n\n'
		+ "\n".join(nodes) + "\n" + letreiro + "\n" + body + "\n" + "\n".join(cols))
	OUT.parent.mkdir(parents=True, exist_ok=True)
	OUT.write_text(text, encoding="utf-8", newline="\n")
	print("cena:", OUT, "|", len(ITEMS), "itens,", len(cols), "colisoes")
	for r in rects:
		print(f"  {r[0]:14} x[{r[1]:6.1f},{r[2]:6.1f}] z[{r[3]:6.1f},{r[4]:6.1f}] topo {r[6]:.1f} m")
	print("PROBLEMAS:" if problems else "verificacoes ok (distancia das estradas, patio, sobreposicao)")
	for p in problems:
		print("  -", p)


main()
