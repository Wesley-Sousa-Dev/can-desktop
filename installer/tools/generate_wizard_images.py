"""Gera as imagens do instalador (Inno Setup) com a identidade visual da Can.

Uso, na raiz do projeto (precisa do Pillow):
    python installer/tools/generate_wizard_images.py

As imagens saem em installer/images, em várias escalas, para o Inno Setup
escolher a mais nítida conforme o DPI do Windows. Usa só as cores e as fontes
do manual (AGENTS.md) e o emblema de assets/brand.
"""

from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[2]
OUTPUT = ROOT / "installer" / "images"
EMBLEM = Image.open(ROOT / "assets" / "brand" / "can-emblem.png").convert("RGBA")
RAJDHANI = ROOT / "assets" / "fonts" / "Rajdhani-SemiBold.ttf"
ROBOTO = ROOT / "assets" / "fonts" / "Roboto-Regular.ttf"

# Cores do manual: fundo base, painel, primária, títulos e subtítulo.
BACKGROUND_BASE = (0x09, 0x0D, 0x16)
PANEL = (0x13, 0x1B, 0x2E)
PRIMARY = (0x7C, 0x3A, 0xED)
TITLE = (0xF8, 0xFA, 0xFC)
SUBTITLE = (0x94, 0xA3, 0xB8)

# Tamanho base das imagens do estilo "modern" a 100% de DPI.
WIZARD_SIZE = (164, 314)
SMALL_SIZE = 55
SCALES = {100: 1.0, 125: 1.25, 150: 1.5, 200: 2.0, 250: 2.5}


def vertical_gradient(size, top, bottom):
    width, height = size
    image = Image.new("RGBA", size)
    draw = ImageDraw.Draw(image)
    for y in range(height):
        ratio = y / max(height - 1, 1)
        color = tuple(round(top[i] + (bottom[i] - top[i]) * ratio) for i in range(3))
        draw.line([(0, y), (width, y)], fill=color + (255,))
    return image


def purple_glow(size, center, radius):
    """Brilho roxo suave atrás do emblema."""
    glow = Image.new("RGBA", size, (0, 0, 0, 0))
    draw = ImageDraw.Draw(glow)
    steps = 40
    for step in range(steps, 0, -1):
        current = radius * step / steps
        alpha = round(70 * (1 - step / steps) ** 2)
        draw.ellipse(
            [center[0] - current, center[1] - current, center[0] + current, center[1] + current],
            fill=PRIMARY + (alpha,),
        )
    return glow


def draw_centered_text(draw, text, font, center_x, top, color):
    left, _, right, _ = draw.textbbox((0, 0), text, font=font)
    draw.text((center_x - (right - left) / 2 - left, top), text, font=font, fill=color)


def wizard_image(scale):
    width, height = (round(value * scale) for value in WIZARD_SIZE)
    image = vertical_gradient((width, height), PANEL, BACKGROUND_BASE)
    center_x = width / 2
    emblem_size = round(104 * scale)
    emblem_center_y = round(118 * scale)
    image.alpha_composite(purple_glow((width, height), (center_x, emblem_center_y), 96 * scale))
    emblem = EMBLEM.resize((emblem_size, emblem_size), Image.LANCZOS)
    image.alpha_composite(emblem, (round(center_x - emblem_size / 2), round(emblem_center_y - emblem_size / 2)))

    draw = ImageDraw.Draw(image)
    draw_centered_text(draw, "Can", ImageFont.truetype(str(RAJDHANI), round(44 * scale)), center_x, 182 * scale, TITLE)
    tagline_font = ImageFont.truetype(str(ROBOTO), round(12 * scale))
    draw_centered_text(draw, "Loja e biblioteca", tagline_font, center_x, 236 * scale, SUBTITLE)
    draw_centered_text(draw, "de jogos", tagline_font, center_x, 254 * scale, SUBTITLE)
    bar_width, bar_height = 32 * scale, max(2, round(3 * scale))
    draw.rounded_rectangle(
        [center_x - bar_width / 2, 286 * scale, center_x + bar_width / 2, 286 * scale + bar_height],
        radius=bar_height / 2,
        fill=PRIMARY,
    )
    return image.convert("RGB")


def small_image(scale):
    size = round(SMALL_SIZE * scale)
    image = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    emblem_size = round(size * 0.9)
    offset = (size - emblem_size) // 2
    image.alpha_composite(EMBLEM.resize((emblem_size, emblem_size), Image.LANCZOS), (offset, offset))
    return image


def main():
    OUTPUT.mkdir(parents=True, exist_ok=True)
    for percent, scale in SCALES.items():
        wizard_image(scale).save(OUTPUT / f"wizard-{percent}.png")
        small_image(scale).save(OUTPUT / f"wizard-small-{percent}.png")
    print(f"Imagens geradas em {OUTPUT}")


if __name__ == "__main__":
    main()
