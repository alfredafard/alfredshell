#!/usr/bin/env python3
import subprocess
import os
import json
import sys

def main():
    cache_dir = "/tmp/cliphist_cache"
    os.makedirs(cache_dir, exist_ok=True)

    try:
        p = subprocess.run(["cliphist", "list"], capture_output=True, text=True, timeout=2)
        raw_lines = p.stdout.strip().split("\n")
    except Exception:
        print("[]")
        return

    items = []
    # Keep only images referenced by the top 50 clipboard items
    active_imgs = set()
    # Limit to top 50 items for speed
    for line in raw_lines[:50]:
        if not line.strip():
            continue
        parts = line.split("\t", 1)
        if len(parts) < 2:
            continue
        cid = parts[0].strip()
        content = parts[1].strip()
        is_img = content.startswith("[[ binary data") or content.startswith("[image ")
        img_path = ""
        if is_img:
            img_name = f"{cid}.png"
            active_imgs.add(img_name)
            img_path = f"{cache_dir}/{img_name}"
            if not os.path.exists(img_path):
                try:
                    dec = subprocess.run(
                        ["cliphist", "decode"],
                        input=f"{cid}\t".encode(),
                        capture_output=True,
                        timeout=1
                    )
                    with open(img_path, "wb") as f:
                        f.write(dec.stdout)
                except Exception:
                    pass
        items.append({
            "id": cid,
            "text": content,
            "isImage": is_img,
            "imagePath": img_path
        })

    # Prune stale cached images so /tmp does not grow unbounded
    try:
        for fname in os.listdir(cache_dir):
            if fname.endswith(".png") and fname not in active_imgs:
                os.remove(os.path.join(cache_dir, fname))
    except Exception:
        pass

    print(json.dumps(items))

if __name__ == "__main__":
    main()
