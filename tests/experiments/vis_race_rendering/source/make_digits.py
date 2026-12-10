# VIS-LAB-003 — Atlas de algarismos para os números dos carros (FIXTURE EXPERIMENTAL,
# não é arte aprovada). Uma faixa com os dígitos 0–9, cada célula 128 x 192,
# branco com contorno escuro, no mesmo estilo dos números de teste do VIS-LAB-002.
# O shader compõe números de 1 ou 2 algarismos a partir deste atlas, com uma
# única textura para todos os carros.
# Fonte: DejaVu Sans Bold (licença livre Bitstream Vera/DejaVu), só rasterizada.
#
# Uso: python make_digits.py <arquivo_saida.png> [arquivo_fonte_ttf]
import sys

from PIL import Image, ImageDraw, ImageFont

FONT = "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf"
CELL_W, CELL_H = 128, 192


def main(argv):
	out = argv[0]
	font = ImageFont.truetype(argv[1] if len(argv) > 1 else FONT, 150)
	img = Image.new("RGBA", (CELL_W * 10, CELL_H), (0, 0, 0, 0))
	d = ImageDraw.Draw(img)
	for i in range(10):
		t = str(i)
		bbox = d.textbbox((0, 0), t, font=font, stroke_width=10)
		x = i * CELL_W + (CELL_W - (bbox[2] - bbox[0])) / 2 - bbox[0]
		y = (CELL_H - (bbox[3] - bbox[1])) / 2 - bbox[1]
		d.text((x, y), t, font=font, fill=(255, 255, 255, 255), stroke_width=10, stroke_fill=(10, 10, 10, 255))
	img.save(out)
	print("[digits] OK", img.size)


if __name__ == "__main__":
	main(sys.argv[1:])
