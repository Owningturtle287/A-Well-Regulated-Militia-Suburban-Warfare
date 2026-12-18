"""Distance-independent art masks for the two curved display surfaces."""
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
art=[letters("RUGER",54,22,916,84,75),letters("RUGER  BX-25",38,146,948,92,25),letters("NEWPORT, NH   USA",110,292,804,50,95),letters("RUGER   MODEL   10/22",47,413,930,72,55)]
Path('Art/Marks.svg').write_text('<svg xmlns="http://www.w3.org/2000/svg" width="1024" height="512" viewBox="0 0 1024 512"><rect width="1024" height="512" fill="#000"/>'+''.join(art)+'</svg>')
