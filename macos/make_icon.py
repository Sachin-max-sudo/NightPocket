from PIL import Image, ImageDraw
from pathlib import Path
src = Image.open('approved-icon.png').convert('RGBA')
# The chosen source includes an opaque presentation backdrop; preserve its actual
# tile and silver mark, making only the exterior transparent for native icon use.
mask=Image.new('L',src.size,0)
ImageDraw.Draw(mask).rounded_rectangle((139,123,1108,1102), radius=235, fill=255)
src.putalpha(mask)
icon=src.resize((1024,1024),Image.Resampling.LANCZOS)
icon.save('KeepMoon-Icon.png')
out=Path('KeepMoon.iconset');out.mkdir(exist_ok=True)
for n in (16,32,128,256,512):
  icon.resize((n,n),Image.Resampling.LANCZOS).save(out/f'icon_{n}x{n}.png')
  icon.resize((2*n,2*n),Image.Resampling.LANCZOS).save(out/f'icon_{n}x{n}@2x.png')
