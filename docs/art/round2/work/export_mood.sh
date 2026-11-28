#!/bin/zsh
# export_mood.sh <mood>: recolour skin if needed, save docs copy + 512 game portrait
cd ~/Skybreaker/docs/art/round2; P=~/.venvs/qshot/bin/python
$P work/skin_recolor.py work/cg/kai_$1_1.png kai/kai_$1.png 380
$P work/skinhex.py kai/kai_$1.png
$P -c "from PIL import Image; Image.open('kai/kai_$1.png').convert('RGB').resize((512,512),Image.LANCZOS).save('/Users/yanivshimoy/Skybreaker/assets/sprites/pilot/kai_portrait_$1.png')"
