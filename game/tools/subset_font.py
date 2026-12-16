"""Build a compact OFL font for the fixed Chinese UI; source remains unmodified in tools."""
from pathlib import Path
from fontTools import subset
p=Path(__file__).resolve().parent.parent
font_path=p/'tools'/'MaShanZheng-Regular.ttf'
src=''.join(f.read_text(encoding='utf8') for f in p.glob('*.gd'))
chars=''.join(sorted(set(src)|{chr(i) for i in range(32,127)}|set('●○？！·，。—／＋胜负平印明暗桥')))
opts=subset.Options()
opts.recalc_timestamp=False
opts.layout_features=['*']
opts.name_IDs=['*']
font=subset.load_font(str(font_path),opts)
font.recalcTimestamp=False
client=subset.Subsetter(options=opts)
client.populate(text=chars)
client.subset(font)
names=font['name']
for entry in list(names.names):
 if entry.nameID in (1,3,4,6,16):
  value='RiverBrush' if entry.nameID==6 else 'River Brush'
  if entry.nameID==3:value='River Brush v1 - Ma Shan Zheng subset'
  names.setName(value,entry.nameID,entry.platformID,entry.platEncID,entry.langID)
target=p/'art'/'RiverBrush.ttf'
subset.save_font(font,str(target),opts)
print(target.name, target.stat().st_size,len(chars))
