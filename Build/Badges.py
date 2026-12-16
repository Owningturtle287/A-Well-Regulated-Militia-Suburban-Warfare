"""Stitched name tapes and unit marks from the bundled display face."""
from pathlib import Path
from fontTools.ttLib import TTFont
from fontTools.pens.svgPathPen import SVGPathPen
from fontTools.pens.transformPen import TransformPen
font=TTFont("Game/Display.ttf")
glyphs=font.getGlyphSet()
cmap=font.getBestCmap()
def letters(s,x,y,w,h,tracking):
    run=[glyphs[cmap[ord(c)]] for c in s]
    scale=w/(sum(g.width for g in run)+(len(run)-1)*tracking)
    pen=SVGPathPen(glyphs)
    for glyph in run:
        glyph.draw(TransformPen(pen,(scale,0,0,-h/font['OS/2'].sCapHeight,x,y+h)))
        x+=(glyph.width+tracking)*scale
    return '<path fill="#fff" d="'+pen.getCommands()+'"/>'
art=[]
for i,name in enumerate(['LAKE','VALE','KITE','JUNE','FINCH','MOSS','HALE','NORTH']):
    y=i*128
    art.append(letters(name,42,y+28,260,72,70))
    art.append(letters("0"+str(i+1),370,y+29,96,70,31))
    art.append(f'<path fill="white" d="M333 {y+22}h6v84h-6Z"/>')
Path('Art/Tapes.svg').write_text('<svg xmlns="http://www.w3.org/2000/svg" width="512" height="1024" viewBox="0 0 512 1024"><rect width="512" height="1024" fill="#000"/>'+''.join(art)+'</svg>')
