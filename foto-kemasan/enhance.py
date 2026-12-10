"""Enhance foto kemasan asli supaya teksnya lebih jelas.

Hanya memproses foto yang gelap (rata-rata brightness < threshold) atau
kontras rendah. Foto yang sudah terang disimpan apa adanya.
Output: foto-enhanced/<nama>.jpg  +  laporan per file.
"""
import os
import sys
import numpy as np
from PIL import Image, ImageOps, ImageEnhance

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "foto-enhanced")
os.makedirs(OUT, exist_ok=True)

DARK_THRESHOLD = 150.0  # rata-rata brightness di bawah ini = perlu enhance
                        # (foto terang / kontras sudah baik dibiarkan apa adanya)
MIN_SATURATION_SHIFT = 0  # reserved


def brightness(img: Image.Image) -> float:
    """Rata-rata brightness (L dari YCbCr)."""
    return float(np.asarray(img.convert("RGB"), np.float32).mean())


def gray_world(img: Image.Image) -> Image.Image:
    """White balance: skala tiap channel agar mean channel == mean global."""
    a = np.asarray(img.convert("RGB"), dtype=np.float32)
    ch_mean = a.reshape(-1, 3).mean(axis=0)
    global_mean = ch_mean.mean()
    scale = np.where(ch_mean > 1e-6, global_mean / ch_mean, 1.0)
    a = np.clip(a * scale, 0, 255).astype(np.uint8)
    return Image.fromarray(a)


def autocontrast_percentiles(img: Image.Image, lo=2.0, hi=99.0) -> Image.Image:
    a = np.asarray(img.convert("RGB"), dtype=np.float32)
    p_lo = np.percentile(a, lo, axis=(0, 1))
    p_hi = np.percentile(a, hi, axis=(0, 1))
    rng_ = p_hi - p_lo
    rng_[rng_ < 1e-6] = 1.0
    a = (a - p_lo) * (255.0 / rng_)
    return Image.fromarray(np.clip(a, 0, 255).astype(np.uint8))


def enhance(img: Image.Image) -> Image.Image:
    """gray-world -> auto-contrast -> sharpen -> saturasi ringan."""
    g = gray_world(img)
    g = autocontrast_percentiles(g)
    g = ImageEnhance.Sharpness(g).enhance(1.3)
    g = ImageEnhance.Color(g).enhance(1.1)
    return g


def main() -> None:
    files = sorted(f for f in os.listdir(HERE)
                   if f.lower().endswith((".jpg", ".jpeg", ".png")) and f.startswith("kemasan-"))
    if not files:
        print(f"tidak ada foto di {HERE}")
        sys.exit(1)

    for fn in files:
        path = os.path.join(HERE, fn)
        img = Image.open(path).convert("RGB")
        bright = brightness(img)
        stem = os.path.splitext(fn)[0]

        if bright < DARK_THRESHOLD:
            out = enhance(img)
            status = f"ENHANCE (brightness {bright:.0f} -> {brightness(out):.0f})"
        else:
            out = img
            status = f"OK (brightness {bright:.0f}, tidak diproses)"

        out_path = os.path.join(OUT, f"{stem}.jpg")
        out.save(out_path, quality=92)
        print(f"{fn}: {status}  ->  {out_path}")

    print(f"\nselesai: {len(files)} foto diproses, hasil di {OUT}")


if __name__ == "__main__":
    main()
