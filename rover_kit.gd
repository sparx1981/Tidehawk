extends RefCounted
# Meshes for the player's land vehicles. Their shapes start from the three big
# off-roaders in Paper Rally, folded smaller to suit this world's people and roads.
# Front is -Z and the tyres rest on y=0.
const Kit=preload("res://hostile_kit.gd")
const STEEL="2b2f2f"
const BLACK="171918"
const GLASS="1b2d36"
const CREAM="e6dcc0"
const GOLD="d9a441"
const LAMP="ffe9bd"
# long, wide: outside size. belt: top of the body sides. roof: top of the cab.
# front, back: where the cab's base starts and ends. rake, lean: how far its top is set in.
# axle: distance of each axle from the middle. mount: where the gun turns.
const SHAPES={
 "badger":{"long":3.5,"wide":1.68,"sill":.40,"belt":1.07,"roof":1.66,"front":-.52,"back":1.60,"rake":.30,"lean":.07,
  "axle":1.06,"r":.40,"tyre":.27,"paint":"56633f","dark":"3b452d","mount":Vector3(0.,1.67,.52),"tip":Vector3(0.,.36,-1.02)},
 "drover":{"long":4.0,"wide":1.86,"sill":.42,"belt":1.16,"roof":1.82,"front":-.66,"back":1.86,"rake":.22,"lean":.05,
  "axle":1.24,"r":.43,"tyre":.30,"paint":"6a6c52","dark":"44473a","mount":Vector3(0.,1.84,.34),"tip":Vector3(0.,.20,-1.20)},
 "mule":{"long":4.3,"wide":1.92,"sill":.56,"belt":1.20,"roof":1.86,"front":-.98,"back":.40,"rake":.36,"lean":.05,
  "axle":1.36,"r":.50,"tyre":.34,"paint":"8d7a50","dark":"57492f","mount":Vector3(0.,1.02,1.26),"tip":Vector3(0.,.86,-1.28)}
}
var meshes={}

func mesh(id:String,part:String) -> ArrayMesh:
 var key=id+part
 if not meshes.has(key):
  var f=Kit.Forge.new()
  call(part,f,id,SHAPES[id])
  meshes[key]=f.commit()
 return meshes[key]

# ---- Small tools ----

static func rod(f,from:Vector3,to:Vector3,r:float,sides=6):
 f.tube((from+to)*.5,r,r,from.distance_to(to),Basis(Quaternion(Vector3.UP,from.direction_to(to))).get_euler(),sides)

# A solid with a convex side outline of (z,y) points. It can narrow toward the top.
static func hull(f,outline:Array,low:float,high:float):
 var bottom=INF
 var top=-INF
 var middle=Vector2.ZERO
 for p in outline:
  bottom=minf(bottom,p.y)
  top=maxf(top,p.y)
  middle+=p/outline.size()
 var half=func(y): return lerpf(low,high,(y-bottom)/maxf(top-bottom,.001))*.5
 for side in [-1.,1.]:
  f.face(outline.map(func(p): return Vector3(side*half.call(p.y),p.y,p.x)),Vector3(side,0.,0.))
 for i in outline.size():
  var a:Vector2=outline[i]
  var b:Vector2=outline[(i+1)%outline.size()]
  var out=(a+b)*.5-middle
  f.face([Vector3(-half.call(a.y),a.y,a.x),Vector3(half.call(a.y),a.y,a.x),Vector3(half.call(b.y),b.y,b.x),Vector3(-half.call(b.y),b.y,b.x)],Vector3(0.,out.y,out.x))

# Points on the cab's outside. u runs across or along, v from belt to roof.
static func cab_half(s:Dictionary,v:float) -> float: return lerpf(.43,.375,v)*s.wide

static func screen(s:Dictionary,u:float,v:float,out=.014) -> Vector3:
 return Vector3(u*cab_half(s,v),lerpf(s.belt,s.roof,v)+out*.5,lerpf(s.front,s.front+s.rake,v)-out)

static func rear(s:Dictionary,u:float,v:float,out=.014) -> Vector3:
 return Vector3(u*cab_half(s,v),lerpf(s.belt,s.roof,v),lerpf(s.back,s.back-s.lean,v)+out)

static func flank(s:Dictionary,side:float,u:float,v:float,out=.014) -> Vector3:
 return Vector3(side*(cab_half(s,v)+out),lerpf(s.belt,s.roof,v),lerpf(lerpf(s.front,s.front+s.rake,v),lerpf(s.back,s.back-s.lean,v),u))

static func pane(f,corners:Array,out:Vector3): f.face(corners,out)

# ---- Shared bodywork ----

func shell(f,s:Dictionary):
 var half:float=s.long*.5
 var a:float=s.axle
 var gap:float=s.r+.10
 var arch:float=s.r*2.+.07
 var w:float=s.wide
 # Frame, engine and inner arches, seen through the wheel openings.
 f.tint(BLACK).box(Vector3(0.,(s.r+arch)*.5,0.),Vector3(w-s.tyre*2.-.16,arch-s.r+.04,s.long-.24))
 for z in [-a,a]: f.tint(STEEL).tube(Vector3(0.,s.r,z),.07,.07,w-s.tyre*2.,Vector3(0.,0.,PI*.5),8).box(Vector3(.06,s.r,z),Vector3(.24,.22,.24))
 # Upper sides and bonnet, one folded profile.
 f.tint(s.paint)
 hull(f,[Vector2(-half,arch-.02),Vector2(-half,s.belt-.21),Vector2(-half+.13,s.belt-.085),Vector2(s.front-.05,s.belt),Vector2(half-.05,s.belt),Vector2(half,s.belt-.06),Vector2(half,arch-.02)],w,w*.985)
 # Doors between the arches, then the short skirts ahead of and behind the wheels.
 hull(f,[Vector2(-(a-gap),s.sill),Vector2(-(a-gap*.60),arch),Vector2(a-gap*.60,arch),Vector2(a-gap,s.sill)],w*.97,w)
 for end in [-1.,1.]:
  if half-a-gap<.04: continue
  hull(f,[Vector2(end*half,s.sill+.08),Vector2(end*half,arch),Vector2(end*(a+gap*.60),arch),Vector2(end*(a+gap),s.sill+.08)],w*.97,w)
 # Flared arches.
 f.tint(s.dark)
 for side in [-1.,1.]:
  for z in [-a,a]:
   f.box(Vector3(side*(w*.5+.022),arch+.022,z),Vector3(.11,.055,gap*1.26))
   for end in [-1.,1.]:
    var top=Vector2(gap*.61,arch+.01)
    var foot=Vector2(gap*1.02,s.sill+.02)
    var run=foot-top
    f.box(Vector3(side*(w*.5+.022),(top.y+foot.y)*.5,z+end*(top.x+foot.x)*.5),Vector3(.11,run.length(),.055),Vector3(-end*atan2(run.x,-run.y),0.,0.))
  # Rocker guard and mud flaps.
  f.box(Vector3(side*(w*.5-.01),s.sill+.02,0.),Vector3(.07,.10,(a-gap)*2.))
  f.tint(BLACK)
  for z in [-a,a]: f.box(Vector3(side*(w*.5-s.tyre*.5-.03),s.sill-.02,z+gap+.04),Vector3(s.tyre,.30,.025),Vector3(.10,0.,0.))
  f.tint(s.dark)

func cab(f,s:Dictionary):
 f.tint(s.paint)
 hull(f,[Vector2(s.front,s.belt-.01),Vector2(s.front+s.rake,s.roof),Vector2(s.back-s.lean,s.roof),Vector2(s.back,s.belt-.01)],s.wide*.86,s.wide*.75)
 f.tint(s.dark).box(Vector3(0.,s.roof+.012,(s.front+s.rake+s.back-s.lean)*.5),Vector3(s.wide*.77,.045,s.back-s.lean-s.front-s.rake+.05))
 # Two flat panes with a pillar between them.
 f.tint(GLASS)
 for side in [-1.,1.]:
  pane(f,[screen(s,side*.05,.10),screen(s,side*.90,.10),screen(s,side*.88,.88),screen(s,side*.05,.88)],Vector3(0.,.4,-1.))
 f.tint(BLACK)
 for side in [-1.,1.]: rod(f,screen(s,side*.44,.03,.03),screen(s,side*.60,.58,.03),.011,5)

func side_windows(f,s:Dictionary,spans:Array,low=.12,high=.86):
 for side in [-1.,1.]:
  for span in spans:
   var lean=.05 if span==spans[0] else 0.
   f.tint(BLACK)
   pane(f,[flank(s,side,span.x-.012,low-.05,.008),flank(s,side,span.y+.012,low-.05,.008),flank(s,side,span.y+.012,high+.05,.008),flank(s,side,span.x+lean-.012,high+.05,.008)],Vector3(side,0.,0.))
   f.tint(GLASS)
   pane(f,[flank(s,side,span.x,low),flank(s,side,span.y,low),flank(s,side,span.y,high),flank(s,side,span.x+lean,high)],Vector3(side,0.,0.))

func face_kit(f,s:Dictionary,bars:int,lamp:float):
 var z:float=-s.long*.5
 var y:float=(s.belt-.21+s.sill+.15)*.5
 f.tint(BLACK).box(Vector3(0.,y,z-.008),Vector3(s.wide*.44,s.belt-.27-s.sill-.13,.03))
 f.tint(s.dark)
 for i in bars: f.box(Vector3(lerpf(-.195,.195,i/float(bars-1))*s.wide,y,z-.026),Vector3(.030,s.belt-.27-s.sill-.13,.03))
 for side in [-1.,1.]:
  f.tint(BLACK).tube(Vector3(side*s.wide*.345,y+.03,z-.018),lamp+.028,lamp+.028,.05,Vector3(PI*.5,0.,0.),14)
  f.tint(LAMP,true).tube(Vector3(side*s.wide*.345,y+.03,z-.040),lamp,lamp*.86,.03,Vector3(-PI*.5,0.,0.),14)
  f.tint("e08a2c").box(Vector3(side*s.wide*.455,y+.03,z-.012),Vector3(.07,.09,.03))
  # Tail lamps, shackles and the seams of the doors.
  f.tint("ff3b22",true).box(Vector3(side*s.wide*.43,s.belt-.24,-z+.012),Vector3(.11,.09,.025))
  f.tint("d88b45").box(Vector3(side*s.wide*.43,s.belt-.33,-z+.012),Vector3(.11,.05,.025))
  for end in [-1.,1.]: f.tint(GOLD).tube(Vector3(side*s.wide*.27,s.sill+.10,end*(-z+.05)),.045,.045,.03,Vector3(0.,0.,PI*.5),8)
  # Mirrors.
  f.tint(BLACK)
  rod(f,Vector3(side*s.wide*.43,s.belt+.05,s.front+.06),Vector3(side*(s.wide*.5+.10),s.belt+.14,s.front+.02),.012,5)
  f.box(Vector3(side*(s.wide*.5+.13),s.belt+.17,s.front+.01),Vector3(.11,.17,.05))

func seams(f,s:Dictionary,cuts:Array):
 for side in [-1.,1.]:
  f.tint(s.dark)
  for z in cuts: f.box(Vector3(side*(s.wide*.5+.001),(s.belt+s.sill)*.5+.08,z),Vector3(.012,s.belt-s.sill-.16,.018))
  f.tint(BLACK)
  for i in cuts.size()-1: f.box(Vector3(side*(s.wide*.5+.010),s.belt-.12,cuts[i+1]-.13),Vector3(.022,.030,.13))

func bonnet(f,s:Dictionary,slats:int):
 var half:float=s.long*.5
 var tip=Vector2(-half+.13,s.belt-.085)
 var base=Vector2(s.front-.05,s.belt)
 var lie=atan2(base.y-tip.y,base.x-tip.x)
 var at=func(t,up): return Vector3(0.,lerpf(tip.y,base.y,t)+up,lerpf(tip.x,base.x,t))
 var run=tip.distance_to(base)
 f.tint(s.dark).box(at.call(.52,.014),Vector3(s.wide*.50,.03,run*.80),Vector3(-lie,0.,0.),Vector2(.95,.97))
 f.tint(BLACK)
 for i in slats: f.box(at.call(.34+i*.085,.032),Vector3(s.wide*.34,.012,.030),Vector3(-lie,0.,0.))
 f.tint(STEEL)
 for side in [-1.,1.]: f.box(at.call(.10,.02)+Vector3(side*s.wide*.33,0.,0.),Vector3(.05,.03,.09),Vector3(-lie,0.,0.))

# A cream ring with a gold wing mark, the same badge the helicopter wears.
func badge(f,p:Vector3,out:Vector3,r:float):
 var turn=Basis(Quaternion(Vector3.UP,out))
 f.tint(CREAM).tube(p+out*.003,r,r,.010,turn.get_euler(),20)
 f.tint("24454a").tube(p+out*.006,r*.80,r*.80,.012,turn.get_euler(),20)
 var up=Vector3.UP if absf(out.y)<.5 else Vector3.FORWARD
 var across=up.cross(out).normalized()
 var lift=p+out*.016
 f.tint(GOLD)
 for side in [-1.,1.]:
  f.face([lift+up*r*.44,lift+across*side*r*.60-up*r*.22,lift+across*side*r*.34-up*r*.34,lift-up*r*.02],out)

func whip(f,p:Vector3,tall:float):
 f.tint(BLACK).tube(p+Vector3.UP*.04,.03,.022,.08,Vector3.ZERO,8)
 rod(f,p,p+Vector3(0.,tall,.18),.008,4)

func cans(f,p:Vector3,count:int,step:Vector3,tone:String):
 for i in count:
  var q=p+step*i
  f.tint(tone).box(q,Vector3(.11,.34,.25))
  f.tint(BLACK).box(q+Vector3(0.,.185,-.03),Vector3(.05,.04,.12))
  f.box(q,Vector3(.118,.025,.258))

func spare(f,p:Vector3,out:Vector3,r:float,wide:float,s:Dictionary):
 var turn=Basis(Quaternion(Vector3.UP,out)).get_euler()
 f.tint("1d1c1b").tube(p,r,r,wide,turn,16)
 f.tint(s.dark).tube(p+out*(wide*.5+.004),r*.55,r*.48,.03,turn,12)

func chest(f,p:Vector3,size:Vector3,tone:String):
 f.tint(tone).box(p,size)
 f.tint(BLACK).box(p+Vector3(0.,size.y*.18,0.),Vector3(size.x+.01,.02,size.z+.01))
 for x in [-.3,.3]: f.box(p+Vector3(x*size.x,0.,0.),Vector3(.03,size.y+.012,size.z+.012))

# ---- Scout 4x4 ----

func body(f,id:String,s:Dictionary):
 shell(f,s)
 cab(f,s)
 call(id,f,s)

func badger(f,s:Dictionary):
 side_windows(f,s,[Vector2(.13,.42),Vector2(.47,.70),Vector2(.75,.94)])
 face_kit(f,s,7,.095)
 seams(f,s,[-.47,.28,.60])
 bonnet(f,s,4)
 var half:float=s.long*.5
 f.tint(GLASS)
 pane(f,[rear(s,-.78,.16),rear(s,.78,.16),rear(s,.72,.84),rear(s,-.72,.84)],Vector3(0.,0.,1.))
 # Hoop bar with a winch, then four covered lamps above the grille.
 f.tint(BLACK).box(Vector3(0.,s.sill+.10,-half-.10),Vector3(s.wide*.92,.15,.16)).box(Vector3(0.,s.sill+.10,half+.07),Vector3(s.wide*.90,.14,.12))
 f.tint(STEEL).tube(Vector3(0.,s.sill+.22,-half-.10),.055,.055,.34,Vector3(0.,0.,PI*.5),10)
 f.tint(BLACK)
 for side in [-1.,1.]:
  rod(f,Vector3(side*.42,s.sill+.14,-half-.15),Vector3(side*.42,s.belt+.03,-half-.13),.028)
  rod(f,Vector3(side*.42,s.belt+.03,-half-.13),Vector3(side*.42,s.belt-.02,-half+.16),.022)
 rod(f,Vector3(-.44,s.belt+.03,-half-.13),Vector3(.44,s.belt+.03,-half-.13),.028)
 rod(f,Vector3(-.42,s.belt-.28,-half-.14),Vector3(.42,s.belt-.28,-half-.14),.020)
 for i in 4:
  var x=lerpf(-.33,.33,i/3.)
  f.tint(BLACK).tube(Vector3(x,s.belt+.125,-half-.10),.082,.068,.09,Vector3(-PI*.5,0.,0.),12)
  f.tint(LAMP,true).tube(Vector3(x,s.belt+.125,-half-.150),.066,.066,.012,Vector3(PI*.5,0.,0.),12)
 # Snorkel up the right pillar.
 f.tint(BLACK).box(Vector3(s.wide*.5-.01,s.belt-.05,s.front-.16),Vector3(.07,.12,.20))
 rod(f,Vector3(s.wide*.5-.02,s.belt-.02,s.front-.09),Vector3(s.wide*.40,s.roof+.05,s.front+s.rake-.04),.032,8)
 f.box(Vector3(s.wide*.40,s.roof+.10,s.front+s.rake-.07),Vector3(.10,.10,.13))
 # Roof rack: rails, a sand ladder on one side, bedrolls and a chest at the back.
 var z0:float=s.front+s.rake+.10
 var z1:float=s.back-s.lean-.04
 f.tint(BLACK)
 for side in [-1.,1.]:
  rod(f,Vector3(side*.58,s.roof+.13,z0),Vector3(side*.58,s.roof+.13,z1),.016)
  for z in [z0,(z0+z1)*.5,z1]: rod(f,Vector3(side*.58,s.roof+.02,z),Vector3(side*.58,s.roof+.13,z),.014,5)
 rod(f,Vector3(-.58,s.roof+.13,z0),Vector3(.58,s.roof+.13,z0),.016)
 rod(f,Vector3(-.58,s.roof+.13,z1),Vector3(.58,s.roof+.13,z1),.016)
 chest(f,Vector3(-.30,s.roof+.13,1.30),Vector3(.46,.18,.34),"6b5a3a")
 f.tint("8b7c56").tube(Vector3(.28,s.roof+.12,1.24),.095,.095,.50,Vector3(0.,0.,PI*.5),10).tube(Vector3(.28,s.roof+.12,1.43),.085,.085,.46,Vector3(0.,0.,PI*.5),10)
 f.tint(STEEL).box(Vector3(-s.wide*.5-.035,s.belt-.28,.10),Vector3(.035,.24,1.02))
 f.tint(BLACK)
 for i in 6: f.box(Vector3(-s.wide*.5-.056,s.belt-.28,-.32+i*.17),Vector3(.012,.15,.085))
 # Gun ring in the roof.
 f.tint(BLACK).tube(Vector3(0.,s.roof+.035,s.mount.z),.36,.34,.06,Vector3.ZERO,18)
 # Spare wheel and fuel on the tail.
 spare(f,Vector3(.14,s.belt-.02,half+.13),Vector3.BACK,.37,.22,s)
 cans(f,Vector3(-.58,s.belt-.12,half+.14),2,Vector3(.14,0.,0.),"49543a")
 whip(f,Vector3(-.62,s.belt,half-.14),1.55)
 whip(f,Vector3(.66,s.belt,half-.14),1.05)
 badge(f,Vector3(s.wide*.5+.006,s.belt-.27,-.11),Vector3.RIGHT,.15)
 f.tint(CREAM).box(Vector3(0.,s.belt-.49,half+.012),Vector3(.34,.10,.012))

# ---- Armored patrol wagon ----

func drover(f,s:Dictionary):
 # Narrow slits behind bolted plates.
 side_windows(f,s,[Vector2(.10,.34),Vector2(.39,.60),Vector2(.66,.90)],.34,.76)
 face_kit(f,s,9,.088)
 seams(f,s,[-.60,.24,.94])
 bonnet(f,s,5)
 var half:float=s.long*.5
 for side in [-1.,1.]:
  for spec in [[-.18,.72],[.60,.58]]:
   f.tint(s.dark).box(Vector3(side*(s.wide*.5+.034),s.belt-.25,spec[0]),Vector3(.055,.40,spec[1]))
   f.tint(STEEL)
   for y in [-.15,.15]:
    for z in [-.42,.42]: f.tube(Vector3(side*(s.wide*.5+.066),s.belt-.25+y,spec[0]+z*spec[1]),.016,.016,.016,Vector3(0.,0.,PI*.5),6)
  # Plates over the cab pillars and the running board.
  f.tint(s.dark)
  var p=flank(s,side,.5,.10,.02)
  f.box(p,Vector3(.03,.13,s.back-s.front-.40),Vector3(0.,0.,side*.155))
  f.tint(BLACK).box(Vector3(side*(s.wide*.5+.06),s.sill-.02,0.),Vector3(.20,.045,1.18))
  for z in [-.45,0.,.45]: f.box(Vector3(side*(s.wide*.5+.02),s.sill+.03,z),Vector3(.10,.09,.05))
  # Smoke tubes on the front corners.
  for k in 3: f.tint(STEEL).tube(Vector3(side*(.60+k*.085),s.belt+.10,s.front-.20+k*.03),.034,.034,.17,Vector3(-.75,0.,-side*.35),8)
  f.tint(s.dark).box(Vector3(side*.685,s.belt+.03,s.front-.17),Vector3(.30,.07,.14))
 # Ram: a folded blade with teeth, held out on two beams.
 f.tint(BLACK)
 for side in [-1.,1.]: f.box(Vector3(side*.44,s.sill+.14,-half-.14),Vector3(.11,.13,.34))
 for side in [-1.,1.]:
  f.tint(STEEL)
  var inner=[Vector3(0.,s.sill-.10,-half-.56),Vector3(0.,s.sill+.42,-half-.42)]
  var outer=[Vector3(side*(s.wide*.5+.05),s.sill-.10,-half-.20),Vector3(side*(s.wide*.5+.05),s.sill+.42,-half-.12)]
  f.face([inner[0],outer[0],outer[1],inner[1]],Vector3(side*.5,.1,-1.))
  f.face([inner[0]+Vector3.BACK*.05,outer[0]+Vector3.BACK*.05,outer[1]+Vector3.BACK*.05,inner[1]+Vector3.BACK*.05],Vector3(-side*.5,-.1,1.))
  f.face([inner[1],outer[1],outer[1]+Vector3.BACK*.05,inner[1]+Vector3.BACK*.05],Vector3.UP)
  for k in 4:
   var t=(k+.5)/4.
   var low=inner[0].lerp(outer[0],t)
   var high=inner[1].lerp(outer[1],t)
   f.tint(GOLD if k%2==0 else BLACK)
   var along=(outer[0]-inner[0]).normalized()*.075
   f.face([low.lerp(high,.06)-along+Vector3(side*.004,0.,-.010),low.lerp(high,.06)+along+Vector3(side*.004,0.,-.010),low.lerp(high,.34)+along*1.6+Vector3(side*.004,0.,-.010),low.lerp(high,.34)-along*.4+Vector3(side*.004,0.,-.010)],Vector3(side*.5,.1,-1.))
 f.tint(BLACK).box(Vector3(0.,s.sill+.10,half+.07),Vector3(s.wide*.94,.16,.13))
 # Back doors with a spare, a ladder and a jack.
 f.tint(s.dark).box(Vector3(0.,s.belt-.20,half+.008),Vector3(.016,.66,.02))
 f.tint(GLASS)
 for side in [-1.,1.]: pane(f,[rear(s,side*.20,.40),rear(s,side*.72,.40),rear(s,side*.70,.78),rear(s,side*.20,.78)],Vector3(0.,0.,1.))
 spare(f,Vector3(-.42,s.belt-.10,half+.13),Vector3.BACK,.38,.22,s)
 f.tint(BLACK)
 for x in [.34,.66]: rod(f,Vector3(x,s.sill+.18,half+.07),Vector3(x,s.roof+.06,half-.03),.016)
 for i in 6: rod(f,Vector3(.34,s.sill+.34+i*.22,half+.055-i*.014),Vector3(.66,s.sill+.34+i*.22,half+.055-i*.014),.013,5)
 # Roof: turret ring, hatches, rack of chests and rolled netting.
 f.tint(BLACK).tube(Vector3(0.,s.roof+.04,s.mount.z),.50,.47,.06,Vector3.ZERO,20)
 f.tint(s.dark).box(Vector3(-.38,s.roof+.05,-.24),Vector3(.38,.05,.36)).box(Vector3(.38,s.roof+.05,-.24),Vector3(.38,.05,.36))
 chest(f,Vector3(-.40,s.roof+.14,1.42),Vector3(.50,.20,.42),"5d5135")
 chest(f,Vector3(.16,s.roof+.12,1.44),Vector3(.48,.16,.38),"454c38")
 f.tint("77704f").tube(Vector3(0.,s.roof+.13,1.12),.10,.10,1.20,Vector3(0.,0.,PI*.5),10)
 f.tint(BLACK)
 for side in [-1.,1.]: rod(f,Vector3(side*.68,s.roof+.10,1.02),Vector3(side*.68,s.roof+.10,1.74),.015)
 whip(f,Vector3(-.78,s.belt,half-.12),1.9)
 whip(f,Vector3(.78,s.belt,half-.12),1.4)
 f.tint("ff8a2a",true).tube(Vector3(.54,s.roof+.11,.02),.05,.04,.10,Vector3.ZERO,10)
 for side in [-1.,1.]: badge(f,Vector3(side*(s.wide*.5+.068),s.belt-.25,-.26),Vector3(side,0.,0.),.15)

# ---- Fast supply truck ----

func mule(f,s:Dictionary):
 side_windows(f,s,[Vector2(.20,.66),Vector2(.73,.93)])
 face_kit(f,s,8,.095)
 seams(f,s,[-.86,.16])
 bonnet(f,s,5)
 var half:float=s.long*.5
 f.tint(GLASS)
 pane(f,[rear(s,-.78,.20),rear(s,.78,.20),rear(s,.72,.84),rear(s,-.72,.84)],Vector3(0.,0.,1.))
 # Open bed: floor, ribbed sides and tailgate.
 var z0:float=s.back+.05
 f.tint(BLACK).box(Vector3(0.,s.belt+.012,(z0+half)*.5),Vector3(s.wide*.88,.02,half-z0))
 f.tint(STEEL)
 for i in 7: f.box(Vector3(-.60+i*.20,s.belt+.026,(z0+half)*.5),Vector3(.05,.014,half-z0-.08))
 for side in [-1.,1.]:
  f.tint(s.paint).box(Vector3(side*(s.wide*.5-.045),s.belt+.13,(z0+half)*.5),Vector3(.08,.27,half-z0))
  f.tint(s.dark).box(Vector3(side*(s.wide*.5-.045),s.belt+.275,(z0+half)*.5),Vector3(.11,.035,half-z0+.02))
  for i in 5: f.box(Vector3(side*(s.wide*.5+.004),s.belt+.12,lerpf(z0+.14,half-.14,i/4.)),Vector3(.026,.25,.045))
 f.tint(s.paint).box(Vector3(0.,s.belt+.13,half-.04),Vector3(s.wide*.90,.27,.07))
 f.tint(CREAM).box(Vector3(0.,s.belt+.14,half+.003),Vector3(.70,.11,.012))
 f.tint(BLACK)
 for side in [-1.,1.]: rod(f,Vector3(side*.78,s.belt+.02,half-.02),Vector3(side*.78,s.belt+.27,half-.02),.018)
 # Cage behind the cab, with a lamp bar across the top.
 for side in [-1.,1.]:
  rod(f,Vector3(side*.78,s.belt,z0+.08),Vector3(side*.66,s.roof+.10,z0+.06),.034)
  rod(f,Vector3(side*.66,s.roof+.10,z0+.06),Vector3(side*.82,s.belt+.24,z0+.80),.028)
 rod(f,Vector3(-.68,s.roof+.10,z0+.06),Vector3(.68,s.roof+.10,z0+.06),.034)
 rod(f,Vector3(-.74,s.belt+.10,z0+.08),Vector3(.66,s.roof+.06,z0+.06),.022)
 var bar:float=s.front+s.rake+.02
 f.box(Vector3(0.,s.roof+.055,bar),Vector3(s.wide*.66,.03,.07))
 for i in 5:
  var x=lerpf(-.52,.52,i/4.)
  f.tint(BLACK).tube(Vector3(x,s.roof+.145,bar+.02),.088,.074,.10,Vector3(-PI*.5,0.,0.),12)
  f.tint(LAMP,true).tube(Vector3(x,s.roof+.145,bar-.034),.070,.070,.012,Vector3(PI*.5,0.,0.),12)
 # Slanted bash plate and a light front bar.
 f.tint(STEEL).box(Vector3(0.,s.sill-.02,-half-.02),Vector3(s.wide*.62,.03,.52),Vector3(.55,0.,0.))
 f.tint(BLACK)
 for side in [-1.,1.]:
  rod(f,Vector3(side*.50,s.sill+.04,-half-.16),Vector3(side*.46,s.belt-.02,-half-.18),.030)
  rod(f,Vector3(side*.50,s.sill+.04,-half-.16),Vector3(side*.50,s.sill+.04,-half+.06),.026)
  rod(f,Vector3(side*.46,s.belt-.02,-half-.18),Vector3(side*.46,s.belt-.10,-half+.10),.024)
  rod(f,Vector3(side*.50,s.sill+.04,-half-.16),Vector3(side*.84,s.sill+.16,-half-.02),.026)
 rod(f,Vector3(-.46,s.belt-.02,-half-.18),Vector3(.46,s.belt-.02,-half-.18),.030)
 rod(f,Vector3(-.50,s.sill+.04,-half-.16),Vector3(.50,s.sill+.04,-half-.16),.030)
 rod(f,Vector3(-.48,s.belt-.30,-half-.17),Vector3(.48,s.belt-.30,-half-.17),.022)
 f.box(Vector3(0.,s.sill+.05,half+.05),Vector3(s.wide*.80,.11,.10))
 # Long springs and arms, in racing colors, above each wheel.
 for side in [-1.,1.]:
  for z in [-s.axle,s.axle]:
   var foot=Vector3(side*.50,s.r+.02,z+.16)
   var head=Vector3(side*.44,s.belt-.10,z+.16)
   f.tint(STEEL)
   rod(f,foot,head,.026)
   f.tint("c6532c")
   for k in 7: f.tube(foot.lerp(head,.16+k*.115),.062,.062,.026,Vector3(0.,0.,-side*.07),10)
   f.tint(GOLD).tube(foot.lerp(head,.95),.066,.066,.05,Vector3.ZERO,10)
   f.tint(BLACK)
   rod(f,Vector3(side*.16,s.r+.05,z-.20),Vector3(side*.64,s.r-.02,z),.030)
 # Gun post, ammunition, spares and a folded cover in the bed.
 f.tint(STEEL).tube(Vector3(0.,s.belt+.22,s.mount.z),.11,.075,.44,Vector3.ZERO,10)
 f.tint(BLACK).tube(Vector3(0.,s.belt+.035,s.mount.z),.24,.22,.035,Vector3.ZERO,14)
 chest(f,Vector3(-.58,s.belt+.15,.78),Vector3(.38,.24,.46),"5d5135")
 chest(f,Vector3(.60,s.belt+.13,.74),Vector3(.34,.20,.40),"454c38")
 f.tint("9a8a62").tube(Vector3(0.,s.belt+.13,z0+.20),.11,.11,1.20,Vector3(0.,0.,PI*.5),10)
 spare(f,Vector3(.58,s.belt+.15,1.62),Vector3(0.,.94,.34).normalized(),.36,.24,s)
 cans(f,Vector3(-.74,s.belt+.20,1.40),3,Vector3(.14,0.,.0),"6e2f22")
 whip(f,Vector3(-.80,s.belt+.28,half-.10),1.5)
 for side in [-1.,1.]: badge(f,Vector3(side*(s.wide*.5+.006),s.belt-.29,-.36),Vector3(side,0.,0.),.17)

# ---- Guns ----

func gunner(f,y:float):
 f.tint("4c5639").box(Vector3(0.,y+.20,.40),Vector3(.42,.46,.27),Vector3.ZERO,Vector2(1.10,.92))
 f.tint("37402a").box(Vector3(0.,y+.22,.27),Vector3(.34,.32,.05))
 f.tint(Kit.SKIN).box(Vector3(0.,y+.52,.37),Vector3(.20,.20,.20))
 f.tint("3a4530").box(Vector3(0.,y+.64,.39),Vector3(.32,.16,.35),Vector3.ZERO,Vector2(.66,.66))
 f.tint(BLACK).box(Vector3(0.,y+.55,.265),Vector3(.22,.07,.03))
 for side in [-1.,1.]:
  f.tint("4c5639")
  rod(f,Vector3(side*.23,y+.36,.36),Vector3(side*.15,y+.26,.08),.055,7)
  f.tint("2f2b22").box(Vector3(side*.10,y+.27,.03),Vector3(.08,.08,.09))

# The part that turns: cradle, shield and the crew member at the gun.
func cradle(f,id:String,_s:Dictionary):
 match id:
  "badger":
   gunner(f,0.)
   f.tint(STEEL).tube(Vector3(0.,.14,-.20),.05,.04,.28,Vector3.ZERO,8)
   f.tint("3b452d")
   for side in [-1.,1.]: f.box(Vector3(side*.25,.33,-.30),Vector3(.30,.40,.035),Vector3(.08,-side*.30,0.),Vector2(.80,1.))
  "drover":
   # A low turret with no one exposed.
   f.tint("6a6c52").box(Vector3(0.,.16,.06),Vector3(.96,.30,1.06),Vector3.ZERO,Vector2(.72,.70))
   f.tint("44473a").box(Vector3(0.,.18,-.45),Vector3(.44,.28,.22))
   f.box(Vector3(0.,.33,.16),Vector3(.44,.04,.44))
   f.tint(GLASS).box(Vector3(-.27,.30,-.26),Vector3(.15,.11,.10)).box(Vector3(.27,.30,-.26),Vector3(.15,.11,.10))
   f.tint("ff4a22",true).box(Vector3(.27,.31,-.315),Vector3(.05,.05,.01))
   f.tint("5d5135").box(Vector3(0.,.16,.66),Vector3(.66,.20,.20))
  "mule":
   gunner(f,.50)
   f.tint(BLACK).tube(Vector3(0.,.60,-.06),.07,.055,.34,Vector3.ZERO,8)
   f.tint("57492f")
   for side in [-1.,1.]:
    f.box(Vector3(side*.27,.86,-.34),Vector3(.38,.62,.04),Vector3(.10,-side*.34,0.),Vector2(.84,1.))
    f.tint(GLASS).box(Vector3(side*.25,1.05,-.375),Vector3(.19,.10,.03),Vector3(.10,-side*.34,0.))
    f.tint("57492f")
   f.box(Vector3(0.,.56,-.32),Vector3(.30,.10,.04))

# The part that tips up and down. It turns about the same point as the cradle's pin.
func barrel(f,id:String,_s:Dictionary):
 match id:
  "badger":
   f.tint(BLACK).box(Vector3(0.,0.,-.06),Vector3(.085,.12,.52)).tube(Vector3(0.,.02,-.58),.028,.024,.62,Vector3(-PI*.5,0.,0.),8).tube(Vector3(0.,.02,-.94),.040,.036,.12,Vector3(-PI*.5,0.,0.),8)
   f.tint("49543a").box(Vector3(-.13,-.01,-.04),Vector3(.14,.17,.22))
   f.tint(GOLD).box(Vector3(-.055,.045,-.06),Vector3(.07,.03,.06))
  "drover":
   for x in [-.065,.065]:
    f.tint(BLACK).tube(Vector3(x,0.,-.72),.034,.028,.86,Vector3(-PI*.5,0.,0.),8).tube(Vector3(x,0.,-1.14),.046,.042,.14,Vector3(-PI*.5,0.,0.),8)
   f.tint(STEEL).box(Vector3(0.,0.,-.42),Vector3(.24,.15,.26))
  "mule":
   f.tint(BLACK).box(Vector3(0.,0.,-.05),Vector3(.13,.17,.66)).tube(Vector3(0.,.02,-.74),.046,.038,.82,Vector3(-PI*.5,0.,0.),10).tube(Vector3(0.,.02,-1.18),.060,.054,.18,Vector3(-PI*.5,0.,0.),10)
   for k in 5: f.tint(STEEL).tube(Vector3(0.,.02,-.46-k*.07),.056,.056,.018,Vector3(-PI*.5,0.,0.),10)
   f.tint("49543a").box(Vector3(-.19,-.02,-.04),Vector3(.20,.24,.30))
   f.tint(GOLD).box(Vector3(-.08,.06,-.06),Vector3(.09,.035,.08))

# ---- Wheels ----

func wheel(f,id:String,s:Dictionary):
 var r:float=s.r
 var t:float=s.tyre
 var flat=Vector3(0.,0.,PI*.5)
 f.tint("201f1e").tube(Vector3.ZERO,r*.955,r*.955,t*.76,flat,20)
 for side in [-1.,1.]: f.tube(Vector3(side*t*.43,0.,0.),r*.95 if side<0. else r*.80,r*.80 if side<0. else r*.95,t*.14,Vector3(0.,0.,-PI*.5),20)
 # Two staggered rows of tread blocks.
 f.tint("151514")
 var count=18 if id!="mule" else 20
 for i in count:
  for side in [-1.,1.]:
   var a=TAU*(i+(.5 if side>0. else 0.))/count
   f.box(Vector3(side*t*.24,sin(a)*r*.965,cos(a)*r*.965),Vector3(t*.42,r*.075,TAU*r/count*.56),Vector3(PI*.5-a,0.,0.))
 # Dish, rim bolts and hub cap on both faces.
 for side in [-1.,1.]:
  f.tint(BLACK).tube(Vector3(side*t*.44,0.,0.),r*.60,r*.60,.02,flat,18)
  f.tint(s.paint).tube(Vector3(side*t*.45,0.,0.),r*.54,r*.54,.03,flat,18)
  f.tint(s.dark).tube(Vector3(side*t*.47,0.,0.),r*.34,r*.34,.03,flat,14)
  f.tint(STEEL).tube(Vector3(side*t*.50,0.,0.),r*.15,r*.15,.05,flat,10)
  for k in 6:
   var a=TAU*k/6.
   f.tint(CREAM if k==0 else STEEL).tube(Vector3(side*t*.49,sin(a)*r*.25,cos(a)*r*.25),.020,.020,.03,flat,6)
  f.tint(BLACK)
  for k in 8:
   var a=TAU*(k+.5)/8.
   f.tube(Vector3(side*(t*.45+.016),sin(a)*r*.44,cos(a)*r*.44),r*.050,r*.050,.006,flat,8)
