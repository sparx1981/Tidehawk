extends RefCounted

const PAPER=Color("ddbc90")
const INK=Color("372319")
const EDGE=Color("8b6042")
const GOLD=Color("fbb14e")
const ART_PATH="res://branding/title-art.webp"
var art:Texture2D

func backdrop(canvas:Control):
 if art==null and ResourceLoader.exists(ART_PATH):
  art=load(ART_PATH)
 canvas.draw_rect(Rect2(Vector2.ZERO,canvas.size),EDGE.darkened(.28))
 if art==null: return
 # Keep the studio credit in frame on ultrawide phones. The controls use
 # a separate panel below the art and stay in viewport coordinates.
 var scale=minf(canvas.size.x/art.get_width(),canvas.size.y/art.get_height())
 var size=art.get_size()*scale
 canvas.draw_texture_rect(art,Rect2((canvas.size-size)*.5,size),false)

func paper(canvas:Control,area:Rect2):
 canvas.draw_rect(area,PAPER)
 canvas.draw_rect(area,EDGE,false,3.)
 for x in range(int(area.position.x)+6,int(area.end.x)-2,8):
  canvas.draw_line(Vector2(x,area.position.y+2),Vector2(x+2,area.position.y+11),EDGE.darkened(.1),2.)

func caption(canvas:Control,at:Vector2,value:String,font_size:int,width:float=-1.,color=INK):
 var font=ThemeDB.fallback_font
 var alignment=HORIZONTAL_ALIGNMENT_CENTER if width>0. else HORIZONTAL_ALIGNMENT_LEFT
 canvas.draw_string(font,at,value,alignment,width,font_size,color)

func button(canvas:Control,area:Rect2,value:String,primary=false):
 canvas.draw_rect(Rect2(area.position+Vector2(0,4),area.size),EDGE)
 canvas.draw_rect(area,GOLD if primary else Color("f0d9b4"))
 canvas.draw_rect(area,INK,false,2.)
 caption(canvas,Vector2(area.position.x,area.get_center().y+7),value,23 if primary else 17,area.size.x)
