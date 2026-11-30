#!/usr/bin/env python3
"""Re-encode assets/photos/*.jpg above ~250 KB (needs Pillow); keeps 1280 px width."""
import glob
import os

from PIL import Image

for f in sorted(glob.glob(os.path.join(os.path.dirname(__file__), '..', 'assets', 'photos', '*.jpg'))):
    if os.path.getsize(f) <= 250 * 1024:
        continue
    im = Image.open(f).convert('RGB')
    for q in (80, 74, 68, 62, 56):
        im.save(f, 'JPEG', quality=q, optimize=True, progressive=True)
        if os.path.getsize(f) <= 250 * 1024:
            break
    print(os.path.basename(f), q, os.path.getsize(f))
