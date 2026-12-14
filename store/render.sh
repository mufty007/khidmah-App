#!/usr/bin/env bash
# Re-renders the Play Store graphics from store/src/*.html with headless Edge.
set -euo pipefail
cd "$(dirname "$0")"
EDGE="/c/Program Files (x86)/Microsoft/Edge/Application/msedge.exe"
render() { # name width height
  "$EDGE" --headless=new --disable-gpu --hide-scrollbars --force-device-scale-factor=1 \
    --virtual-time-budget=5000 --window-size="$2,$3" \
    --screenshot="$(cygpath -w "$PWD")/$1.png" "file:///$(cygpath -m "$PWD")/src/$1.html" >/dev/null 2>&1
}
render icon-512 512 512
render feature-graphic 1024 500
# Play wants the icon as a 32-bit PNG (with alpha channel).
python -c "from PIL import Image; Image.open('icon-512.png').convert('RGBA').save('icon-512.png')"
