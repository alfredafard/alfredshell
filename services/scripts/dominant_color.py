#!/usr/bin/env python3
import colorsys
import os
import subprocess
import sys
import urllib.parse
import urllib.request
import tempfile


def boost_color(r, g, b):
    h, s, v = colorsys.rgb_to_hsv(r / 255.0, g / 255.0, b / 255.0)
    if s < 0.18:
        s = 0.25
    else:
        s = min(0.75, max(0.38, s * 1.15))
    v = min(0.95, max(0.70, v))
    rr, gg, bb = colorsys.hsv_to_rgb(h, s, v)
    return f"#{int(rr * 255):02x}{int(gg * 255):02x}{int(bb * 255):02x}"


def extract_with_pil(path):
    from PIL import Image
    img = Image.open(path).convert("RGB").resize((48, 48))
    pixels = list(img.getdata())
    # Ignore very dark or near-white pixels
    candidates = []
    for r, g, b in pixels:
        mx = max(r, g, b)
        mn = min(r, g, b)
        sat = 0 if mx == 0 else (mx - mn) / mx
        if 35 < mx < 245 and sat > 0.15:
            candidates.append((r, g, b, sat))
    if not candidates:
        avg_r = sum(p[0] for p in pixels) // len(pixels)
        avg_g = sum(p[1] for p in pixels) // len(pixels)
        avg_b = sum(p[2] for p in pixels) // len(pixels)
        return boost_color(avg_r, avg_g, avg_b)
    # Weight slightly toward higher-saturation hues
    w_sum = sum(c[3] for c in candidates) or 1.0
    r = int(sum(c[0] * c[3] for c in candidates) / w_sum)
    g = int(sum(c[1] * c[3] for c in candidates) / w_sum)
    b = int(sum(c[2] * c[3] for c in candidates) / w_sum)
    return boost_color(r, g, b)


def extract_with_ffmpeg(path):
    out = subprocess.check_output(
        [
            "ffmpeg", "-v", "error", "-i", path,
            "-vf", "scale=1:1", "-f", "rawvideo", "-pix_fmt", "rgb24", "-"
        ],
        stderr=subprocess.DEVNULL,
        timeout=3,
    )
    if len(out) >= 3:
        return boost_color(out[0], out[1], out[2])
    return ""


def main():
    if len(sys.argv) < 2:
        return
    src = sys.argv[1].strip()
    if not src:
        return

    tmp_file = None
    path = ""
    try:
        if src.startswith("file://"):
            path = urllib.parse.unquote(src[7:])
        elif src.startswith("http://") or src.startswith("https://"):
            fd, tmp_file = tempfile.mkstemp(suffix=".img")
            os.close(fd)
            urllib.request.urlretrieve(src, tmp_file)
            path = tmp_file
        elif src.startswith("/"):
            path = src
        if not path or not os.path.exists(path):
            return
        try:
            color = extract_with_pil(path)
        except Exception:
            color = extract_with_ffmpeg(path)
        if color:
            print(color)
    except Exception:
        pass
    finally:
        if tmp_file and os.path.exists(tmp_file):
            try:
                os.remove(tmp_file)
            except Exception:
                pass


if __name__ == "__main__":
    main()
