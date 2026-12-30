#!/usr/bin/env python3
import sys
import os
import subprocess
import urllib.parse
import hashlib

def find_matching_player(player_id):
    if not player_id:
        return ""
    try:
        players = subprocess.check_output(["playerctl", "-l"], stderr=subprocess.DEVNULL).decode().split()
        pid_clean = player_id.lower().replace(" ", "").replace("-", "")
        for p in players:
            p_clean = p.lower().replace(" ", "").replace("-", "")
            if pid_clean in p_clean or p_clean in pid_clean or (("zen" in pid_clean or "mozilla" in pid_clean) and "firefox" in p_clean):
                return p
    except Exception:
        pass
    return player_id

def is_valid_image(path):
    if not path or not os.path.exists(path) or os.path.getsize(path) < 128:
        return False
    try:
        with open(path, "rb") as f:
            header = f.read(16)
            if header.startswith(b"\xff\xd8\xff"): # JPEG
                return True
            if header.startswith(b"\x89PNG\r\n\x1a\n"): # PNG
                return True
            if header.startswith(b"RIFF") and b"WEBP" in header[:16]: # WEBP
                return True
            if header.startswith(b"GIF87a") or header.startswith(b"GIF89a"): # GIF
                return True
            if header.startswith(b"BM"): # BMP
                return True
    except Exception:
        pass
    return False

def resolve_art(player_id=""):
    cmd = ["playerctl"]
    matched = find_matching_player(player_id)
    if matched:
        cmd.extend(["-p", matched])
    cmd.extend(["metadata", "--format", "{{mpris:artUrl}}|||{{xesam:url}}"])
    
    try:
        out = subprocess.check_output(cmd, stderr=subprocess.DEVNULL).decode("utf-8", errors="ignore").strip()
    except Exception:
        out = ""

    parts = out.split("|||")
    art_url = parts[0].strip() if len(parts) > 0 else ""
    xesam_url = parts[1].strip() if len(parts) > 1 else ""

    # 1. Local track file verification
    if xesam_url:
        local_path = urllib.parse.unquote(xesam_url[7:]) if xesam_url.startswith("file://") else xesam_url
        if os.path.exists(local_path):
            # Check if this local audio file actually has embedded artwork
            # We strictly check for attached_pic or video stream in an audio container
            try:
                probe_cmd = [
                    "ffprobe", "-v", "error",
                    "-select_streams", "v",
                    "-show_entries", "stream=codec_name",
                    "-of", "csv=p=0",
                    local_path
                ]
                probe_out = subprocess.check_output(probe_cmd, stderr=subprocess.DEVNULL).decode().strip()
                has_embedded = len(probe_out) > 0
            except Exception:
                has_embedded = False

            if has_embedded:
                # Extract embedded cover via ffmpeg to cache
                h = hashlib.md5(local_path.encode()).hexdigest()[:12]
                cached = f"/tmp/mpris_art_{h}.jpg"
                if is_valid_image(cached):
                    return "file://" + cached

                sub = subprocess.run([
                    "ffmpeg", "-y", "-i", local_path,
                    "-an", "-vcodec", "copy", cached
                ], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
                if sub.returncode == 0 and is_valid_image(cached):
                    return "file://" + cached
            else:
                # The local file has NO embedded artwork!
                # Even if mpris:artUrl has a data:image from a previous track (Elisa bug), ignore it!
                return ""

    # 2. Remote / streaming media (Spotify, Web, etc.)
    if art_url:
        if art_url.startswith("data:image") or art_url.startswith("http://") or art_url.startswith("https://"):
            return art_url
        if art_url.startswith("file://"):
            p = urllib.parse.unquote(art_url[7:])
            if is_valid_image(p):
                return art_url
        if art_url.startswith("/") and is_valid_image(art_url):
            return "file://" + urllib.parse.quote(art_url)

    return ""

def prune_art_cache(max_files=30):
    try:
        files = []
        for name in os.listdir("/tmp"):
            if name.startswith("mpris_art_") and name.endswith(".jpg"):
                p = os.path.join("/tmp", name)
                files.append((os.path.getmtime(p), p))
        if len(files) > max_files:
            files.sort(reverse=True)
            for _, p in files[max_files:]:
                try:
                    os.remove(p)
                except Exception:
                    pass
    except Exception:
        pass

if __name__ == "__main__":
    player_id = sys.argv[1] if len(sys.argv) > 1 else ""
    res = resolve_art(player_id)
    if res:
        print(res)
    prune_art_cache()
