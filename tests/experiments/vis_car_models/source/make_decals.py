# VIS-LAB-002 — Decalques de teste (FIXTURES EXPERIMENTAIS, não são arte aprovada).
#
# Números do piloto, placa genérica de patrocinador e um decalque de orientação
# (metade esquerda vermelha, metade direita verde, seta para cima), usados para
# verificar no Godot que nenhum decalque aparece espelhado ou girado.
# Fonte: DejaVu Sans Bold (licença livre Bitstream Vera/DejaVu), só rasterizada.
#
# Uso: python make_decals.py <pasta_saida> [arquivo_fonte_ttf]
import os
import sys

from PIL import Image, ImageDraw, ImageFont

FONT = "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf"


def number(text, font_path, out):
	w, h = 256, 192
	img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
	d = ImageDraw.Draw(img)
	font = ImageFont.truetype(font_path, 150)
	bbox = d.textbbox((0, 0), text, font=font, stroke_width=10)
	x = (w - (bbox[2] - bbox[0])) / 2 - bbox[0]
	y = (h - (bbox[3] - bbox[1])) / 2 - bbox[1]
	d.text((x, y), text, font=font, fill=(255, 255, 255, 255), stroke_width=10,
		   stroke_fill=(10, 10, 10, 255))
	img.save(out)


def sponsor(font_path, out):
	w, h = 512, 128
	img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
	d = ImageDraw.Draw(img)
	d.rounded_rectangle([4, 4, w - 5, h - 5], radius=22, fill=(245, 245, 245, 255),
						outline=(20, 20, 20, 255), width=6)
	font = ImageFont.truetype(font_path, 62)
	text = "PATROCÍNIO"
	bbox = d.textbbox((0, 0), text, font=font)
	d.text(((w - (bbox[2] - bbox[0])) / 2 - bbox[0], (h - (bbox[3] - bbox[1])) / 2 - bbox[1]),
		   text, font=font, fill=(20, 20, 20, 255))
	img.save(out)


def orientation(out):
	w, h = 128, 64
	img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
	d = ImageDraw.Draw(img)
	d.rectangle([0, 0, w // 2 - 1, h - 1], fill=(255, 0, 0, 255))
	d.rectangle([w // 2, 0, w - 1, h - 1], fill=(0, 255, 0, 255))
	# faixa azul no topo: indica a "parte de cima" do decalque
	d.rectangle([0, 0, w - 1, h // 4 - 1], fill=(0, 0, 255, 255))
	img.save(out)


def main(argv):
	out = argv[0]
	font_path = argv[1] if len(argv) > 1 else FONT
	os.makedirs(out, exist_ok=True)
	for n in ("07", "36", "88"):
		number(n, font_path, os.path.join(out, f"decal_number_{n}.png"))
	sponsor(font_path, os.path.join(out, "decal_sponsor_generic.png"))
	orientation(os.path.join(out, "decal_orientation_test.png"))
	print("[decals] OK")


if __name__ == "__main__":
	main(sys.argv[1:])
