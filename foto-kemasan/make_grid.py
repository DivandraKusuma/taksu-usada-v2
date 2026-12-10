"""Before/after enhancement demo for Taksu-Usada preprocessing pitch.

Per foto:
  1. "before" = versi degraded (gelapkan + shift suhu warna + noise) -> simulasi
               input kamera dunia nyata yang cahayanya tidak diketahui.
  2. "after"  = hasil pipeline preprocessing (gray-world WB + auto-contrast
                + lift shadow + sharpen).

Output:
  - <nama>_before.jpg / <nama>_after.jpg  (pair per foto)
  - grid_comparison.png  (1 gambar besar: baris per foto, 2 kolom)
"""
import os
import numpy as np
from PIL import Image, ImageOps, ImageEnhance, ImageDraw, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "demo-output")
os.makedirs(OUT, exist_ok=True)

FILES = [f"kemasan-{i}.jpg" for i in range(1, 6)]
W = 520        # lebar per kolom
PAD = 12       # celah antar kolom
LABEL_H = 34   # tinggi label di bawah tiap panel

def _font(size: int = 18) -> ImageDraw.ImageFont:
    for cand in ("C:/Windows/Fonts/arial.ttf", "arial.ttf"):
        try:
            return ImageFont.truetype(cand, size)
        except OSError:
            continue
    return ImageFont.load_default()


# ---------- degradation: simulasikan foto kamera yang jelek ----------
def make_bad(img: Image.Image, seed: int) -> Image.Image:
    """Gelapkan + cast cool + kontras turun + noise (sensor HP low-light)."""
    g = img.convert("RGB").copy()
    g = ImageEnhance.Brightness(g).enhance(0.45)
    arr = np.asarray(g, dtype=np.float32)
    arr[..., 0] *= 0.85   # R turun
    arr[..., 2] *= 1.15   # B naik -> cast kebiruan
    g = Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8))
    g = ImageEnhance.Contrast(g).enhance(0.9)
    rng = np.random.default_rng(seed)
    noise = rng.normal(0, 7, g.size[::-1] + (3,)).astype(np.float32)
    g = Image.fromarray(np.clip(np.asarray(g, np.float32) + noise, 0, 255).astype(np.uint8))
    return g


# ---------- pipeline preprocessing ----------
def gray_world(img: Image.Image) -> Image.Image:
    """Asumsi dunia abu: skala tiap channel agar mean channel == mean global."""
    a = np.asarray(img.convert("RGB"), dtype=np.float32)
    ch_mean = a.reshape(-1, 3).mean(axis=0)
    global_mean = ch_mean.mean()
    scale = np.where(ch_mean > 1e-6, global_mean / ch_mean, 1.0)
    a = np.clip(a * scale, 0, 255).astype(np.uint8)
    return Image.fromarray(a)


def autocontrast_percentiles(img: Image.Image, lo=2.0, hi=99.0) -> Image.Image:
    """Seret range 2-99 persenil ke 0-255 per channel (lift shadow, hindar clip)."""
    a = np.asarray(img.convert("RGB"), dtype=np.float32)
    p_lo = np.percentile(a, lo, axis=(0, 1))
    p_hi = np.percentile(a, hi, axis=(0, 1))
    rng_ = p_hi - p_lo
    rng_[rng_ < 1e-6] = 1.0
    a = (a - p_lo) * (255.0 / rng_)
    return Image.fromarray(np.clip(a, 0, 255).astype(np.uint8))


def preprocess(bad: Image.Image) -> Image.Image:
    """gray-world -> auto-contrast -> sharpen -> sedikit saturasi -> jaga brightness."""
    g = gray_world(bad)
    g = autocontrast_percentiles(g)
    g = ImageEnhance.Sharpness(g).enhance(1.4)
    g = ImageEnhance.Color(g).enhance(1.15)
    if np.asarray(g, np.float32).mean() < 90:
        g = ImageEnhance.Brightness(g).enhance(1.15)
    return g


def make_panel(img: Image.Image, h: int, label: str, color: tuple) -> Image.Image:
    """Pasang img di panel Wxh + strip label bawahnya."""
    body = ImageOps.contain(img, (W, h)).resize((W, h), Image.LANCZOS)
    canvas = Image.new("RGB", (W, h + LABEL_H), color)
    canvas.paste(body, (0, 0))
    d = ImageDraw.Draw(canvas)
    d.text((10, h + 6), label, fill="white", font=_font())
    return canvas


def main() -> None:
    pairs = []
    for i, fn in enumerate(FILES):
        path = os.path.join(HERE, fn)
        if not os.path.exists(path):
            print(f"skip (tidak ada): {fn}")
            continue
        orig = Image.open(path).convert("RGB")
        if orig.width > W:
            ratio = W / orig.width
            orig = orig.resize((W, int(orig.height * ratio)), Image.LANCZOS)
        bad = make_bad(orig, seed=i)
        good = preprocess(bad)
        stem = fn.rsplit(".", 1)[0]
        bad.save(os.path.join(OUT, f"{stem}_before.jpg"), quality=90)
        good.save(os.path.join(OUT, f"{stem}_after.jpg"), quality=90)
        pairs.append((bad, good, fn))
        print(f"{fn} -> {stem}_before.jpg + {stem}_after.jpg")

    if not pairs:
        print("tidak ada foto untuk diproses")
        return

    # grid: 1 baris per foto, 2 panel (before | after)
    row_imgs = []
    for bad, good, fn in pairs:
        h = max(bad.height, good.height)
        b = make_panel(bad, h, "BEFORE - cahaya jelek", (50, 50, 50))
        a = make_panel(good, h, "AFTER - setelah preprocess", (20, 90, 40))
        row = Image.new("RGB", (W * 2 + PAD, h + LABEL_H + PAD), (0, 0, 0))
        row.paste(b, (0, 0))
        row.paste(a, (W + PAD, 0))
        row_imgs.append(row)

    grid = Image.new("RGB", (W * 2 + PAD, sum(r.height for r in row_imgs)), (0, 0, 0))
    y = 0
    for r in row_imgs:
        grid.paste(r, (0, y))
        y += r.height
    grid_path = os.path.join(OUT, "grid_comparison.png")
    grid.save(grid_path)
    print(f"\ngrid: {grid_path}  ({grid.width}x{grid.height})")
    print(f"selesai: {len(pairs)} foto -> {len(pairs)*2} pair + 1 grid besar di {OUT}")


if __name__ == "__main__":
    main()
