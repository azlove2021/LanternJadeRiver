"""Rebuild the OFL-licensed River Text subset for mixed Latin/CJK labels.

A generated copy is provided; running this is optional. To change the game's
vocabulary use e.g. the Debian fonts-noto-cjk NotoSansCJK-Bold.ttc (face 2),
fontTools and the SIL Open Font License in art/OFL-RiverText.txt. Never subset
an already subsetted output to add new characters.
"""
from pathlib import Path
import argparse
from fontTools import subset
from fontTools.ttLib import TTFont
from hashlib import sha256

root=Path(__file__).resolve().parent.parent
def alphabet():
    chars={chr(i) for i in range(32,127)}
    chars.update("▸○●？！·，。—／＋−°（）《》“”「」：；、→…")
    for src in sorted(root.glob("*.gd")):
        chars.update(x for x in src.read_text(encoding="utf8") if ord(x)>=32)
    chars.discard("▸")
    return chars

def coverage(file):
    cmap=TTFont(file,lazy=True).getBestCmap()
    missing=sorted(x for x in alphabet() if ord(x) not in cmap)
    if missing:raise ValueError("Missing characters: "+''.join(missing))
    print(file.name, 'codepoints=',len(cmap),'all script glyphs covered;',file.stat().st_size,'bytes')

def main():
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument("--ttc",type=Path,default=Path("/usr/share/fonts/opentype/noto/NotoSansCJK-Bold.ttc"))
    p.add_argument("--check",action="store_true")
    args=p.parse_args()
    path=root/'art'/'RiverText.otf'
    if args.check:
        coverage(path)
        return
    if not args.ttc.is_file():raise SystemExit("Install fonts-noto-cjk or pass --ttc <NotoSansCJK-Bold.ttc>")
    opts=subset.Options()
    opts.recalc_timestamp=False
    opts.font_number=2
    opts.layout_features=[]
    opts.name_IDs=['*']
    opts.drop_tables+=['BASE','vert','vhea','vmtx']
    face=subset.load_font(str(args.ttc),opts)
    assert face["name"].getDebugName(1)=="Noto Sans CJK SC"
    assert "SIL Open Font License" in face["name"].getDebugName(13)
    face.recalcTimestamp=False
    task=subset.Subsetter(options=opts)
    task.populate(text="".join(sorted(alphabet())))
    task.subset(face)
    names=face["name"]
    for entry in list(names.names):
        value={1:"River Text",2:"Bold",3:"River Text Bold 1.0",4:"River Text Bold",6:"RiverText-Bold",16:"River Text",17:"Bold",18:"River Text Bold"}.get(entry.nameID)
        if value:names.setName(value,entry.nameID,entry.platformID,entry.platEncID,entry.langID)
    cff=face["CFF "].cff
    cff.fontNames=["RiverText-Bold"]
    cff.topDictIndex[0].FamilyName="River Text"
    cff.topDictIndex[0].FullName="River Text Bold"
    for i,fd in enumerate(cff.topDictIndex[0].FDArray):fd.FontName="RiverText-Bold-%d"%i
    subset.save_font(face,str(path),opts)
    print("source sha256",sha256(args.ttc.read_bytes()).hexdigest())
    coverage(path)
if __name__=="__main__":main()

