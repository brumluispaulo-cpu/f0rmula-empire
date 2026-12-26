"""Monta pranchas por categoria a partir da saída de validar_godot.sh capturas."""
from pathlib import Path
import sys

from PIL import Image, ImageDraw


def main(raw, evidence):
    for category in ("bronze", "silver", "gold"):
        sheet = Image.new("RGB", (1260, 620), "#303640")
        draw = ImageDraw.Draw(sheet)
        for row, side in enumerate((1, -1)):
            for col, label in enumerate(("antes", "depois")):
                x, y = col * 630, row * 310
                path = raw / f"{category}_{side}_{label}.png"
                with Image.open(path) as capture:
                    crop = capture.crop((150, 145, 850, 455))
                    sheet.paste(crop.resize((630, 279), Image.Resampling.LANCZOS), (x, y + 26))
                draw.text((x + 12, y + 8), f"{category.title()} | lado {row+1} | {label} | Godot 4.7.2",
                          fill="white")
        sheet.save(evidence / f"{category}_godot.png")


if __name__ == "__main__":
    main(Path(sys.argv[1]), Path(sys.argv[2]))
