extends RefCounted

const PAPER=Color("ddbc90")
const INK=Color("372319")
const EDGE=Color("8b6042")
const GOLD=Color("fbb14e")
const ART_PATH="res://branding/title-art.webp"
const SHEET_PATH="res://branding/title-rotor.png"
const SHEET=Vector2(512.,256.)
# Where the rotors were painted, in pixels of the picture. across and along are the two
# halves of the disc as it is seen, and near is how much closer the viewer's side looks.
const HUB=Vector2(802.,411.)
const ACROSS=Vector2(265.,-88.)
const ALONG=Vector2(273.,-22.)
const NEAR=Vector2(.115,-.114)
const MAST=Vector2(740.,380.)
const TAIL=Vector2(681.,437.)
# The flight behind: hub, half a blade to the right, tail rotor and its size.
const FLIGHT=[[Vector2(1228.,382.),Vector2(37.,-4.5),Vector2(1273.2,381.6),9.4],[Vector2(1332.,353.),Vector2(24.,-3.),Vector2(1359.2,352.6),6.4],
 [Vector2(1389.,382.5),Vector2(29.,-3.5),Vector2(1421.4,383.4),6.4],[Vector2(1325.,406.2),Vector2(17.,-1.6),Vector2(1345.2,409.),5.2]]
var art:Texture2D
var sheet:Texture2D
var place=Transform2D()     # From pixels of the picture to the screen.

func backdrop(canvas:Control,calm=false):
 if art==null and ResourceLoader.exists(ART_PATH):
  art=load(ART_PATH)
  sheet=load(SHEET_PATH)
 canvas.draw_rect(Rect2(Vector2.ZERO,canvas.size),EDGE.darkened(.28))
 if art==null: return
 # Keep the studio credit in frame on ultrawide phones. The controls use
 # a separate panel below the art and stay in viewport coordinates.
 var scale=minf(canvas.size.x/art.get_width(),canvas.size.y/art.get_height())
 var size=art.get_size()*scale
 canvas.draw_texture_rect(art,Rect2((canvas.size-size)*.5,size),false)
 place=Transform2D(0.,Vector2(scale,scale),0.,(canvas.size-size)*.5)
 turn(canvas,Time.get_ticks_msec()*.001*(.35 if calm else 1.))

# ---- The rotors, which really turn ----

# A point of the big disc: the angle, and how far out from 0 to 1.
func disc(angle:float,r:float) -> Vector2:
 var c=cos(angle)
 var s=sin(angle)
 return HUB+(ACROSS*c+ALONG*s)*r/(1.+(NEAR.x*c+NEAR.y*s)*r)

# A strip of the sheet, bent along a list of [left, right, how far along the sheet, color].
func strip(canvas:Control,row:Rect2,cuts:Array):
 var points=PackedVector2Array()
 var uvs=PackedVector2Array()
 var colors=PackedColorArray()
 var order=PackedInt32Array()
 for i in cuts.size():
  for side in 2:
   points.append(place*cuts[i][side])
   uvs.append(Vector2(row.position.x+row.size.x*cuts[i][2],row.position.y+.75+(row.size.y-1.5)*side)/SHEET)
   colors.append(cuts[i][3])
  if i>0:
   var n=i*2
   order.append_array([n-2,n-1,n,n-1,n+1,n])
 RenderingServer.canvas_item_add_triangle_array(canvas.get_canvas_item(),order,points,colors,uvs,PackedInt32Array(),PackedFloat32Array(),sheet.get_rid())

# Square to a line on the screen, and pointing up.
func normal(line:Vector2) -> Vector2:
 var n=line.orthogonal().normalized()
 return n if n.y<0. else -n

func blade(canvas:Control,angle:float,from:float,to:float,row:Rect2,chord:float,rise:float,tone:Color):
 var cuts=[]
 for i in 7:
  var r=lerpf(from,to,i/6.)
  var mid=disc(angle,r)
  # Flat in the disc, and tilted so that the painter's view always shows some of its face.
  var wide=(disc(angle+.02,maxf(r,.3))-disc(angle-.02,maxf(r,.3)))/(.04*maxf(r,.3))*chord
  var up=normal(disc(angle,1.)-disc(angle,.1))
  wide+=up*(absf(wide.dot(up))+rise-wide.dot(up))
  cuts.append([mid+wide,mid-wide,i/6.,tone])
 strip(canvas,row,cuts)

# The wind off a tip: three pale rings that trail the blade and fade.
func wind(canvas:Control,angle:float):
 for ring in [[.97,.085,2.3,.85],[.80,.055,1.9,.7],[.56,.065,1.4,.5]]:
  var cuts=[]
  for i in 23:
   var k=i/22.
   var at=angle-k*ring[2]
   var thin=ring[1]*pow(sin(PI*pow(1.-k,.72)),.8)
   var outer=disc(at,ring[0]+thin*.5)
   var inner=disc(at,ring[0]-thin*.5)
   # Seen at a flat angle a ring is a hair. Keep it as wide as a brush stroke.
   var slim=normal(disc(at+.03,ring[0])-disc(at-.03,ring[0]))*(1.1 if (outer-inner).dot(normal(disc(at+.03,ring[0])-disc(at-.03,ring[0])))>0. else -1.1)*minf(1.,thin*40.)
   cuts.append([outer+slim,inner-slim,k,Color(1.,1.,1.,ring[3]*(1.-k)*minf(1.,k*9.))])
  strip(canvas,Rect2(0.,96.,512.,32.),cuts)

func big_blade(canvas:Control,angle:float):
 var row=Rect2(0.,0.,512.,64.)
 for ghost in range(4,0,-1): blade(canvas,angle-ghost*.045,.15,.97,row,.040,3.2,Color(1.,1.,1.,.16-.03*ghost))
 blade(canvas,angle,.15,.97,row,.040,3.2,Color.WHITE)
 blade(canvas,angle,.02,.20,Rect2(0.,64.,512.,32.),.052,5.2,Color.WHITE)

func turn(canvas:Control,clock:float):
 if sheet==null: return
 var zoom:float=place.get_scale().x
 # The tail rotor, seen almost edge-on beside the fin.
 canvas.draw_line(place*Vector2(661.,447.),place*(TAIL+Vector2(-3.,2.)),Color("57502f"),7.*zoom,true)
 for i in 4:
  for ghost in range(3,-1,-1):
   var a=clock*17.+i*PI*.5-ghost*.10
   var tip=Vector2(17.,6.)*cos(a)+Vector2(15.5,50.5)*sin(a)
   canvas.draw_line(place*(TAIL+tip*.10),place*(TAIL+tip),Color(.20,.19,.21,1. if ghost==0 else .22-.05*ghost),6.4*zoom,true)
 canvas.draw_circle(place*TAIL,6.2*zoom,Color("3a373c"),true,-1.,true)
 canvas.draw_circle(place*(TAIL+Vector2(1.,-1.)),3.*zoom,Color("77716f"),true,-1.,true)
 # Far blades pass behind the mast, near blades in front of it.
 var angle=clock*7.5
 for i in [0,2]: wind(canvas,angle+i*PI*.5)
 var far=[]
 var near=[]
 for i in 4:
  var at=angle+i*PI*.5
  if disc(at,.5).y-HUB.y-(disc(at,.5).x-HUB.x)*-.2<0.: far.append(at)
  else: near.append(at)
 for at in far: big_blade(canvas,at)
 canvas.draw_texture_rect_region(sheet,Rect2(place*MAST,Vector2(128.,96.)*zoom),Rect2(168.,144.,128.,96.))
 for at in near: big_blade(canvas,at)
 canvas.draw_texture_rect_region(sheet,Rect2(place*MAST,Vector2(128.,96.)*zoom),Rect2(8.,144.,128.,96.))
 for n in FLIGHT.size():
  var one=FLIGHT[n]
  var paint=Color(.37,.23,.18,.9)
  canvas.draw_line(place*one[0],place*(one[0]+Vector2(0.,one[3]*.7)),paint,one[3]*.5*zoom,true)
  for i in 4:
   for ghost in range(3,-1,-1):
    var a=clock*(9.+n*.7)+n+i*PI*.5-ghost*.14
    var tip=one[1]*cos(a)+Vector2(one[1].y*.1,absf(one[1].x)*.13)*sin(a)
    canvas.draw_line(place*one[0],place*(one[0]+tip),Color(paint,1. if ghost==0 else .28-.07*ghost),maxf(1.,one[3]*.15*zoom),true)
    a=clock*21.+n*2.+i*PI*.5-ghost*.2
    canvas.draw_line(place*one[2],place*(one[2]+Vector2(cos(a),sin(a))*one[3]),Color(paint,1. if ghost==0 else .28-.07*ghost),maxf(.9,one[3]*.14*zoom),true)
  canvas.draw_circle(place*one[0],one[3]*.28*zoom,paint,true,-1.,true)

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
