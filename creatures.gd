extends RefCounted
# Sculpts the island's animals for wildlife.gd. They face negative Z. Birds, fish and crabs are
# drawn many at a time and move in flock.gdshader. Larger animals move in beast.gdshader.
# UV2.x names the moving part and UV2.y says how far it follows.
const EYE="100e0c"
const WING=1.35           # Birds are drawn larger than life, to read from the air.
const BIRDS={
 # body: length and girth. wing: half span and chord. tail: length and width at the end.
 "gull":{"body":[.46,.075],"wing":[.72,.20],"tail":[.16,.13],"back":"aeb4b8","belly":"f2f1ec","head":"f4f3ee","wings":"a9b0b5","tips":"24272a","beak":"e3a22c","leg":.15,"legs":"d98a3a","neck":.05},
 "parrot":{"body":[.44,.080],"wing":[.52,.19],"tail":[.52,.035],"back":"c22a1e","belly":"c8301f","head":"c8301f","wings":"e0b02a","tips":"1f55a5","tailtint":"b02a24","beak":"efe6d0","leg":.07,"legs":"3a3632","neck":.03,"hook":true},
 "egret":{"body":[.52,.085],"wing":[.78,.27],"tail":[.14,.12],"back":"f5f4ee","belly":"fbfaf5","head":"f7f6f0","wings":"f7f6f0","tips":"ecebe4","beak":"e2b336","leg":.46,"legs":"26241f","neck":.42,"spear":true},
 "kite":{"body":[.56,.090],"wing":[1.05,.31],"tail":[.34,.25],"back":"5a3f28","belly":"8a6239","head":"c8b08a","wings":"5e422b","tips":"231a13","beak":"2b2723","leg":.12,"legs":"c99a35","neck":.04,"hook":true,"fork":true},
 "bat":{"body":[.20,.050],"wing":[.36,.19],"tail":[.05,.06],"back":"2b2420","belly":"3b302a","head":"2b2420","wings":"241d1a","tips":"1a1513","beak":"2b2420","leg":.02,"legs":"1a1513","neck":.01}
}
# tall: shoulder height. long: shoulder to hip. girth: half width and half height of the chest.
const BEASTS={
 "goat":{"tall":.68,"long":.56,"girth":Vector2(.150,.185),"rump":Vector2(.140,.165),"leg":.036,"neck":Vector2(.27,.24),"head":.20,"coat":"cfc4ac","under":"e6dfcd","sock":"5b4a38","hoof":"2a241e","horn":"goat","tail":.12,"patch":["6b4a2f",.56]},
 "cow":{"tall":1.16,"long":1.02,"girth":Vector2(.290,.345),"rump":Vector2(.285,.320),"leg":.066,"neck":Vector2(.17,.44),"head":.36,"coat":"e0d6c2","under":"efe8d8","sock":"cdbfa4","hoof":"2a241e","horn":"cow","tail":.62,"hump":.15,"patch":["7a4527",.52]},
 "deer":{"tall":.84,"long":.70,"girth":Vector2(.140,.190),"rump":Vector2(.145,.180),"leg":.030,"neck":Vector2(.42,.24),"head":.22,"coat":"a5713f","under":"e9d9bb","sock":"8d6238","hoof":"241d17","horn":"","tail":.13,"patch":["b98450",.62]},
 "buck":{"tall":.92,"long":.76,"girth":Vector2(.155,.205),"rump":Vector2(.150,.190),"leg":.032,"neck":Vector2(.46,.25),"head":.24,"coat":"94623a","under":"e0ceae","sock":"7d5632","hoof":"241d17","horn":"antlers","tail":.13,"patch":["a5713f",.60]},
 "jaguar":{"tall":.68,"long":.80,"girth":Vector2(.168,.202),"rump":Vector2(.156,.184),"leg":.053,"neck":Vector2(.05,.22),"head":.265,"coat":"b4854a","under":"d3bd92","sock":"ae8049","hoof":"a67b47","horn":"cat","tail":.70,"patch":["19110c",2.]},
 "monkey":{"tall":.40,"long":.34,"girth":Vector2(.085,.100),"rump":Vector2(.080,.095),"leg":.026,"neck":Vector2(.10,.10),"head":.12,"coat":"6f5638","under":"b79a72","sock":"59442c","hoof":"3a2c20","horn":"face","tail":.62,"patch":["5c4730",.62]}
}

static func ring(c:Vector3,w:float,h:float,n=8) -> PackedVector3Array:
 var row=PackedVector3Array()
 for i in n+1:
  var a=TAU*(i%n)/n
  row.append(c+Vector3(cos(a)*w,sin(a)*h,0.))
 return row

# A thin plate with a top and an underside. Each row runs from the leading to the trailing edge.
static func sheet(f,rows:Array,weights:Array,part:float,up:Vector3,top:Array,under:Array):
 for face in 2:
  var way=up if face==0 else -up
  var first:int=f.points.size()
  var n:int=rows[0].size()
  for j in rows.size():
   f.joint=Vector2(part,weights[j])
   f.cloth(top[j] if face==0 else under[j])
   for p in rows[j]: f.put(p+way*.005,way,Vector2(p.x,p.z))
  for j in rows.size()-1:
   for i in n-1:
    var a=first+j*n+i
    f.tri(a,a+1,a+n+1)
    f.tri(a,a+n+1,a+n)
 f.joint=Vector2.ZERO

# ---- Birds: the middle of the body is the origin ----

static func bird(f,b:Dictionary):
 f.rigged=true
 f.frame=f.frame.scaled_local(Vector3.ONE*WING)
 var l:float=b.body[0]
 var r:float=b.body[1]
 var rows=[]
 for s in [[-.42,.30],[-.30,.72],[-.12,1.],[.10,.96],[.28,.66],[.44,.30],[.50,.06]]: rows.append(ring(Vector3(0.,r*.15*s[1],s[0]*l),r*s[1],r*s[1]))
 f.cloth(b.back).skin(rows)
 # Pale underneath.
 f.cloth(b.belly).ball(Vector3(0.,-r*.20,-.02*l),Vector3(r*.90,r*.86,l*.36),Vector3.ZERO,8)
 var root:float=r*.70
 for side in [-1.,1.]:
  var spread=[]
  var weights=[]
  var tints=[]
  var under=[]
  for j in 6:
   var t=j/5.
   var x:float=root+(b.wing[0]-root)*t
   var chord:float=b.wing[1]*(1.-.16*t-.66*t*t*t)
   var lead:float=-.24*b.wing[1]-.42*b.wing[1]*sin(t*PI*.62)+t*t*t*.30*b.wing[0]
   spread.append([Vector3(side*x,r*.45,lead),Vector3(side*x,r*.45+.012,lead+chord*.35),Vector3(side*x,r*.45-.006,lead+chord)])
   weights.append(t)
   tints.append(b.tips if t>.7 else b.wings if t>.15 else b.back)
   under.append(b.tips if t>.85 else b.belly)
  sheet(f,spread,weights,1. if side>0. else 2.,Vector3.UP,tints,under)
 # Tail.
 var wide:float=b.tail[1]
 var end:float=l*.44+b.tail[0]
 var notch:float=b.tail[0]*(.34 if b.has("fork") else -.06)
 var tint:String=b.get("tailtint",b.back)
 sheet(f,[[Vector3(-r*.34,r*.12,l*.36),Vector3(0.,r*.14,l*.36),Vector3(r*.34,r*.12,l*.36)],[Vector3(-wide*.5,r*.10,end),Vector3(0.,r*.12,end-notch),Vector3(wide*.5,r*.10,end)]],[0.,0.],0.,Vector3.UP,[tint,b.tips if b.has("fork") else tint],[b.belly,b.belly])
 # Neck and head. A long neck folds into an S.
 var n:float=b.neck
 var hr:float=r*(.62 if n<.2 else .44)
 var base=Vector3(0.,r*.30,-l*.34)
 var crown=base+Vector3(0.,n*.78+hr*.5,-n*.34-hr*.4)
 f.cloth(b.head)
 if n>.2:
  var path=[base+Vector3(0.,-.02,.04),base+Vector3(0.,n*.16,-n*.28),base+Vector3(0.,n*.40,-n*.26),base+Vector3(0.,n*.62,-n*.12),crown]
  var start:int=f.points.size()
  f.limb(path,[r*.48,r*.34,r*.27,r*.25,r*.30],7)
  for i in range(start,f.points.size()): f.joints[i]=Vector2(4.,clampf((f.points[i].y/WING-base.y)/(n*.7),0.,1.))
 f.joint=Vector2(4.,1.)
 f.ball(crown,Vector3(hr*.92,hr*.95,hr*1.12),Vector3.ZERO,8)
 var beak:float=hr*(3.4 if b.has("spear") else 1.5)
 var tip=crown+Vector3(0.,-hr*(.75 if b.has("hook") else .22),-hr*.8-beak)
 f.cloth(b.beak)
 f.limb([crown+Vector3(0.,-hr*.05,-hr*.7),crown+Vector3(0.,-hr*.08,-hr*.9-beak*.45),tip],[hr*.40,hr*.28,hr*.05],5)
 f.cloth(EYE)
 for side in [-1.,1.]: f.ball(crown+Vector3(side*hr*.80,hr*.18,-hr*.42),Vector3.ONE*hr*.20,Vector3.ZERO,5)
 # Legs fold back in flight.
 f.cloth(b.legs)
 for side in [-1.,1.]:
  f.joint=Vector2(3.,1.)
  var x:float=side*r*.42
  f.limb([Vector3(x,-r*.55,l*.06),Vector3(x,-r*.8-b.leg*.5,l*.09),Vector3(x,-r*.9-b.leg,l*.05),Vector3(x,-r*.9-b.leg,l*.05-.05)],[.011,.008,.007,.006],4)
 f.joint=Vector2.ZERO

static func standing(b:Dictionary) -> float: return (b.body[1]*.9+b.leg+.006)*WING

# ---- Four legs ----

static func beast(f,q:Dictionary):
 f.rigged=true
 var g:Vector2=q.girth
 var w:Vector2=q.rump
 var h:float=q.tall
 var half:float=q.long*.5
 var mid:float=h-g.y*.86          # Height of the middle of the chest.
 var hump:float=q.get("hump",0.)
 # Chest to rump.
 var path=[]
 var radii=[]
 for s in [[-1.34,.42,.06],[-1.18,.78,.03],[-.86,1.,0.],[-.35,1.02,-.02],[.20,1.,-.03],[.66,.98,0.],[1.02,.92,.02],[1.24,.62,.01],[1.34,.26,0.]]:
  var size:Vector2=g.lerp(w,clampf(s[0]*.5+.5,0.,1.))*s[1]
  path.append(Vector3(0.,mid+s[2]*h,s[0]*half))
  radii.append(size)
 f.cloth(q.coat).limb(path,radii,12)
 f.cloth(q.under).ball(Vector3(0.,mid-g.y*.34,half*.05),Vector3(g.x*.86,g.y*.74,half*1.02),Vector3.ZERO,10)
 if hump>0.: f.cloth(q.coat).ball(Vector3(0.,h-hump*.35,-half*.76),Vector3(g.x*.66,hump*1.25,half*.46),Vector3.ZERO,12)
 # Legs: thigh, knee, shin and hoof.
 var t:float=q.leg
 for i in 4:
  var front=i<2
  var side=-1. if i%2==0 else 1.
  f.joint=Vector2(i+1.,1.)
  var z=-half*.80 if front else half*.86
  var x=side*(g.x if front else w.x)*.58
  var top=mid-g.y*.10
  var back=.0 if front else t*1.5
  var start:int=f.points.size()
  f.cloth(q.coat).limb([Vector3(x,top+t,z),Vector3(x,lerpf(top,0.,.28),z-(0. if front else t*.9)),Vector3(x*1.02,h*.34,z+(.0 if front else t*.7)),Vector3(x*1.02,h*.27,z+back*.8)],[Vector2(t*1.5,t*(2.0 if front else 2.9)),Vector2(t*1.35,t*(1.6 if front else 2.2)),Vector2(t*.92,t*1.1),Vector2(t*.80,t*.90)],7)
  f.cloth(q.sock).limb([Vector3(x*1.02,h*.29,z+back*.8),Vector3(x*1.02,h*.14,z+back*.35),Vector3(x*1.02,h*.055,z+back*.1)],[Vector2(t*.80,t*.90),Vector2(t*.62,t*.66),Vector2(t*.74,t*.78)],6)
  f.cloth(q.hoof).limb([Vector3(x*1.02,h*.062,z+back*.1),Vector3(x*1.02,0.,z+back*.1-t*.35)],[Vector2(t*.80,t*.86),Vector2(t*.98,t*1.15)],6)
  if q.horn=="cat": f.cloth(q.hoof).ball(Vector3(x*1.02,t*.62,z+back*.1-t*.55),Vector3(t*1.05,t*.66,t*1.35),Vector3.ZERO,8)
  for k in range(start,f.points.size()): f.joints[k]=Vector2(i+1.,smoothstep(top+t*.5,lerpf(top,0.,.25),f.points[k].y))
 neck(f,q,mid,half)
 # Tail.
 f.joint=Vector2(6.,1.)
 var root=Vector3(0.,mid+w.y*.55,half*1.28)
 if q.horn=="cat":
  # Long and heavy. It hangs down and turns up at the end.
  f.cloth(q.coat).limb([root+Vector3(0.,-.02,-.05),root+Vector3(0.,-.06,.10),root+Vector3(0.,-.26,.22),root+Vector3(0.,-.40,.36),root+Vector3(0.,-.41,.52),root+Vector3(0.,-.34,.62)],[t*1.0,t*.86,t*.74,t*.68,t*.64,t*.40],8)
 elif q.horn=="face":
  f.cloth(q.coat).limb([root,root+Vector3(0.,.06,.12),root+Vector3(0.,.22,.24),root+Vector3(0.,.42,.26),root+Vector3(0.,.52,.18),root+Vector3(0.,.50,.10)],[t*.8,t*.72,t*.62,t*.56,t*.5,t*.35],6)
 elif q.horn=="cow":
  f.cloth(q.coat).limb([root,root+Vector3(0.,-.10,.06),root+Vector3(0.,-q.tail*.75,.07)],[t*.42,t*.34,t*.26],5)
  f.cloth("3a2a1e").ball(root+Vector3(0.,-q.tail*.92,.07),Vector3(t*.62,q.tail*.18,t*.62),Vector3.ZERO,6)
 else:
  f.cloth("f3ede0" if q.horn!="goat" else q.coat).limb([root+Vector3(0.,-.01,-.03),root+Vector3(0.,.02,q.tail*.5),root+Vector3(0.,-.02,q.tail)],[t*1.1,t*1.0,t*.35],6)
 f.joint=Vector2.ZERO

static func neck(f,q:Dictionary,mid:float,half:float):
 var g:Vector2=q.girth
 var size:float=q.head
 var base=Vector3(0.,mid+g.y*.30,-half*1.06)
 var poll=base+Vector3(0.,q.neck.x,-q.neck.y)
 var start:int=f.points.size()
 f.joint=Vector2(5.,1.)
 f.cloth(q.coat).limb([base+Vector3(0.,-g.y*.10,half*.30),base,base.lerp(poll,.5)+Vector3(0.,.01,0.),poll],[Vector2(g.x*.70,g.y*.80),Vector2(g.x*.60,g.y*.68),Vector2(size*.27,size*.40),Vector2(size*.25,size*.32)],9)
 for k in range(start,f.points.size()): f.joints[k]=Vector2(5.,clampf((base.z+half*.16-f.points[k].z)/(q.neck.y*.8+half*.16),0.,1.))
 f.joint=Vector2(5.,1.)
 if q.horn=="cat":
  feline(f,q,poll)
  return
 if q.horn=="face":
  # A round head with a pale face, for a monkey.
  f.cloth(q.coat).ball(poll+Vector3(0.,size*.15,-size*.10),Vector3(size*.54,size*.55,size*.55),Vector3.ZERO,10)
  f.cloth("c9a582").ball(poll+Vector3(0.,size*.06,-size*.42),Vector3(size*.40,size*.42,size*.28),Vector3.ZERO,9).ball(poll+Vector3(0.,-size*.10,-size*.62),Vector3(size*.24,size*.19,size*.18),Vector3.ZERO,8)
  for side in [-1.,1.]:
   f.cloth("c9a582").ball(poll+Vector3(side*size*.55,size*.18,-size*.06),Vector3(size*.09,size*.17,size*.15),Vector3.ZERO,6)
   f.cloth(EYE).ball(poll+Vector3(side*size*.17,size*.16,-size*.66),Vector3.ONE*size*.07,Vector3.ZERO,5)
  return
 var muzzle=poll+Vector3(0.,-size*.52,-size*.86)
 f.cloth(q.coat).limb([poll+Vector3(0.,size*.05,size*.14),poll+Vector3(0.,size*.02,-size*.14),poll.lerp(muzzle,.45)+Vector3(0.,size*.02,0.),muzzle],[Vector2(size*.20,size*.22),Vector2(size*.27,size*.31),Vector2(size*.21,size*.24),Vector2(size*.17,size*.16)],9)
 f.cloth("3a2c24" if q.horn!="cow" else "c79a86").ball(muzzle+Vector3(0.,-size*.02,-size*.05),Vector3(size*.15,size*.11,size*.10),Vector3.ZERO,8)
 for side in [-1.,1.]:
  f.cloth(EYE).ball(poll.lerp(muzzle,.26)+Vector3(side*size*.245,size*.10,0.),Vector3.ONE*size*.055,Vector3.ZERO,5)
  f.cloth(q.coat).limb([poll+Vector3(side*size*.20,size*.14,size*.02),poll+Vector3(side*size*.42,size*.16,size*.06),poll+Vector3(side*size*.64,size*(.06 if q.horn=="cow" else .22),size*.10)],[Vector2(size*.07,size*.05),Vector2(size*.12,size*.05),Vector2(size*.03,size*.02)],5,Vector3.UP)
  match q.horn:
   "goat": f.cloth("6e5f4c").limb([poll+Vector3(side*size*.11,size*.24,-size*.02),poll+Vector3(side*size*.16,size*.68,size*.16),poll+Vector3(side*size*.24,size*.88,size*.56),poll+Vector3(side*size*.30,size*.80,size*.86)],[size*.085,size*.07,size*.05,size*.015],6)
   "cow": f.cloth("d6c9a8").limb([poll+Vector3(side*size*.18,size*.22,0.),poll+Vector3(side*size*.52,size*.34,-size*.02),poll+Vector3(side*size*.72,size*.66,-size*.10),poll+Vector3(side*size*.66,size*.94,-size*.16)],[size*.075,size*.065,size*.045,size*.012],6)
   "antlers":
    var at=poll+Vector3(side*size*.12,size*.24,0.)
    f.cloth("8a7355").limb([at,at+Vector3(side*size*.34,size*.50,size*.26),at+Vector3(side*size*.66,size*1.10,size*.22),at+Vector3(side*size*.58,size*1.66,-size*.06)],[size*.075,size*.062,size*.050,size*.014],6)
    f.limb([at+Vector3(side*size*.18,size*.28,size*.14),at+Vector3(side*size*.22,size*.62,-size*.28)],[size*.050,size*.012],5)
    f.limb([at+Vector3(side*size*.52,size*.86,size*.24),at+Vector3(side*size*.92,size*1.22,size*.52)],[size*.046,size*.012],5)
 if q.horn=="goat": f.cloth(q.sock).limb([muzzle+Vector3(0.,-size*.05,size*.14),muzzle+Vector3(0.,-size*.42,size*.16)],[size*.08,size*.015],5)

# A broad head with a short muzzle and small round ears.
static func feline(f,q:Dictionary,poll:Vector3):
 var s:float=q.head
 f.cloth(q.coat).ball(poll+Vector3(0.,s*.02,-s*.12),Vector3(s*.44,s*.42,s*.50),Vector3.ZERO,12)
 f.limb([poll+Vector3(0.,s*.08,-s*.34),poll+Vector3(0.,-s*.01,-s*.56),poll+Vector3(0.,-s*.07,-s*.70)],[Vector2(s*.34,s*.32),Vector2(s*.27,s*.25),Vector2(s*.20,s*.16)],9)
 for side in [-1.,1.]:
  f.cloth(q.under).ball(poll+Vector3(side*s*.10,-s*.14,-s*.63),Vector3(s*.135,s*.10,s*.135),Vector3.ZERO,8)
  f.cloth(q.coat).ball(poll+Vector3(side*s*.32,s*.38,-s*.06),Vector3(s*.13,s*.14,s*.06),Vector3.ZERO,8)
  f.cloth("2a1c12").ball(poll+Vector3(side*s*.32,s*.37,-s*.105),Vector3(s*.075,s*.085,s*.03),Vector3.ZERO,6)
  f.cloth("d9c75a").ball(poll+Vector3(side*s*.19,s*.15,-s*.53),Vector3(s*.065,s*.050,s*.05),Vector3.ZERO,7)
  f.cloth(EYE).ball(poll+Vector3(side*s*.195,s*.15,-s*.565),Vector3(s*.030,s*.036,s*.03),Vector3.ZERO,5)
 f.cloth(q.under).ball(poll+Vector3(0.,-s*.24,-s*.52),Vector3(s*.13,s*.08,s*.16),Vector3.ZERO,8)
 f.cloth("5a2f2a").ball(poll+Vector3(0.,-s*.04,-s*.755),Vector3(s*.080,s*.055,s*.045),Vector3.ZERO,6)

# A jaguar at rest: on its belly with the forelegs out, and the head up.
static func lounging(f):
 var q:Dictionary=BEASTS.jaguar
 var t:float=q.leg
 f.rigged=true
 f.cloth(q.coat).limb([Vector3(0.,.30,-.52),Vector3(0.,.25,-.42),Vector3(0.,.21,-.18),Vector3(0.,.19,.10),Vector3(0.,.19,.36),Vector3(0.,.17,.52),Vector3(0.,.13,.58)],
  [Vector2(.085,.09),Vector2(.135,.16),Vector2(.158,.185),Vector2(.152,.17),Vector2(.165,.172),Vector2(.12,.13),Vector2(.05,.06)],12)
 f.cloth(q.under).ball(Vector3(0.,.13,-.10),Vector3(.13,.12,.34),Vector3.ZERO,9)
 for side in [-1.,1.]:
  f.cloth(q.coat).limb([Vector3(side*.11,.20,-.34),Vector3(side*.155,.07,-.28),Vector3(side*.125,.05,-.48),Vector3(side*.105,.045,-.70)],[Vector2(t*1.3,t*1.7),t*1.15,t*.92,t*.86],8)
  f.cloth(q.hoof).ball(Vector3(side*.105,.038,-.76),Vector3(t*1.05,t*.72,t*1.5),Vector3.ZERO,8)
  f.cloth(q.coat).ball(Vector3(side*.15,.15,.34),Vector3(.085,.15,.18),Vector3(.25,0.,0.),10)
  f.limb([Vector3(side*.19,.07,.42),Vector3(side*.20,.05,.22),Vector3(side*.19,.04,.10)],[t*1.1,t*.9,t*.8],7)
  f.cloth(q.hoof).ball(Vector3(side*.19,.036,.05),Vector3(t*1.0,t*.70,t*1.5),Vector3.ZERO,8)
 f.cloth(q.coat).limb([Vector3(0.,.13,.54),Vector3(.05,.05,.70),Vector3(.20,.035,.84),Vector3(.42,.035,.82),Vector3(.56,.04,.68),Vector3(.60,.045,.54)],[t*1.0,t*.86,t*.76,t*.70,t*.62,t*.38],8)
 var poll=Vector3(0.,.47,-.66)
 var start:int=f.points.size()
 f.cloth(q.coat).limb([Vector3(0.,.24,-.36),Vector3(0.,.33,-.50),Vector3(0.,.42,-.59),poll],[Vector2(.115,.14),Vector2(.095,.115),Vector2(.080,.095),Vector2(.075,.085)],9)
 for k in range(start,f.points.size()): f.joints[k]=Vector2(5.,clampf((f.points[k].y-.28)/.16,0.,1.))
 f.joint=Vector2(5.,1.)
 feline(f,q,poll)
 f.joint=Vector2.ZERO

# ---- On the river bank: the belly on the ground ----

static func crocodile(f):
 f.rigged=true
 const BACK="555a3e"
 const PALE="b3a87c"
 # Neck to the end of the tail.
 var path=[]
 var radii=[]
 for s in [[-1.02,.185,.120,.100],[-.84,.200,.155,.128],[-.56,.225,.235,.165],[-.18,.225,.285,.185],[.16,.215,.262,.175],[.44,.200,.190,.150],[.74,.175,.132,.128],[1.10,.145,.086,.108],[1.50,.110,.046,.082],[1.86,.080,.020,.046],[2.02,.065,.005,.012]]:
  path.append(Vector3(0.,s[1],s[0]))
  radii.append(Vector2(s[2],s[3]))
 f.cloth(BACK).limb(path,radii,12)
 f.cloth(PALE).ball(Vector3(0.,.135,-.20),Vector3(.24,.118,.62),Vector3.ZERO,12)
 # Rows of horn plates along the back, one keel on the tail.
 f.cloth("434931")
 for k in 13:
  var z=-.80+k*.112
  var wide=.050+.045*sin(clampf((z+.9)/1.5,0.,1.)*PI)
  var high=.298+.110*sin(clampf((z+.95)/1.75,0.,1.)*PI)
  for side in [-1.,1.]:
   for lane in 2: plate(f,Vector3(side*wide*(1.+lane*1.5),high-.010-lane*.042*(1.+lane*.2),z),.024,.020,.050)
 for k in 13:
  var u=k/12.
  plate(f,Vector3(0.,lerpf(.296,.112,u),.66+u*1.18),.016,.050-.022*u,.056)
 # Lower jaw.
 f.cloth(PALE).limb([Vector3(0.,.135,-1.00),Vector3(0.,.118,-1.16),Vector3(0.,.106,-1.38),Vector3(0.,.106,-1.58),Vector3(0.,.112,-1.66)],[Vector2(.135,.062),Vector2(.138,.042),Vector2(.104,.030),Vector2(.092,.026),Vector2(.045,.012)],10)
 f.cloth("c98d78").limb([Vector3(0.,.150,-1.06),Vector3(0.,.134,-1.34),Vector3(0.,.128,-1.58)],[Vector2(.100,.016),Vector2(.078,.012),Vector2(.060,.008)],7)
 teeth(f,.124,.036,1.)
 # Upper jaw and the top of the head. They lift together.
 f.joint=Vector2(5.,1.)
 f.cloth(BACK).limb([Vector3(0.,.200,-.98),Vector3(0.,.214,-1.10),Vector3(0.,.198,-1.22),Vector3(0.,.172,-1.38),Vector3(0.,.168,-1.57),Vector3(0.,.160,-1.69)],[Vector2(.142,.072),Vector2(.146,.068),Vector2(.122,.056),Vector2(.096,.040),Vector2(.100,.040),Vector2(.045,.018)],12)
 f.ball(Vector3(0.,.206,-1.615),Vector3(.050,.020,.036),Vector3.ZERO,8)
 for side in [-1.,1.]:
  f.cloth(BACK).ball(Vector3(side*.080,.270,-1.095),Vector3(.040,.036,.060),Vector3.ZERO,8)
  f.cloth("b9973a").ball(Vector3(side*.104,.273,-1.108),Vector3(.017,.018,.024),Vector3.ZERO,6)
  f.cloth(EYE).ball(Vector3(side*.116,.273,-1.110),Vector3(.006,.015,.007),Vector3.ZERO,5)
  f.cloth(EYE).ball(Vector3(side*.022,.222,-1.625),Vector3(.009,.006,.012),Vector3.ZERO,5)
 teeth(f,.146,-.036,-1.)
 # Short legs out to the sides.
 for i in 4:
  var front=i<2
  var side=-1. if i%2==0 else 1.
  f.joint=Vector2(i+1.,1.)
  var z=-.60 if front else .36
  var thick=.050 if front else .066
  var start:int=f.points.size()
  f.cloth(BACK).limb([Vector3(side*.15,.190,z),Vector3(side*.33,.155,z+(.07 if front else -.09)),Vector3(side*.415,.085,z+.01),Vector3(side*.42,.030,z-(.05 if front else -.03))],[thick*1.6,thick*1.15,thick*.86,thick*.62],7)
  f.ball(Vector3(side*.435,.020,z-(.10 if front else .03)),Vector3(.058,.020,.082 if front else .105),Vector3(0.,side*-.35,0.),7)
  for k in range(start,f.points.size()): f.joints[k]=Vector2(i+1.,smoothstep(.16,.36,absf(f.points[k].x)))
 f.joint=Vector2.ZERO

# One horn plate: a ridge with its high end to the back.
static func plate(f,p:Vector3,wide:float,high:float,long:float):
 var a=p+Vector3(0.,-.004,-long)
 var top=p+Vector3(0.,high,long*.55)
 var l=p+Vector3(-wide,-.008,long*.3)
 var r=p+Vector3(wide,-.008,long*.3)
 var back=p+Vector3(0.,-.006,long)
 f.face([a,top,l],Vector3(-1.,1.,0.))
 f.face([a,r,top],Vector3(1.,1.,0.))
 f.face([top,back,l],Vector3(-1.,.5,1.))
 f.face([top,r,back],Vector3(1.,.5,1.))

static func teeth(f,y:float,long:float,shift:float):
 f.cloth("ddd3b4")
 for side in [-1.,1.]:
  for k in 6:
   var z=-1.17-k*.076+shift*.019
   var x=lerpf(.126,.094,smoothstep(-1.14,-1.36,z))
   var tip=Vector3(side*x*1.02,y+long*(.7+.4*(k%3)*.5),z)
   var base=[Vector3(side*x-.008,y,z-.008),Vector3(side*x+.008,y,z-.008),Vector3(side*x,y,z+.010)]
   for i in 3: f.face([base[i],base[(i+1)%3],tip],(base[i]+base[(i+1)%3])*.5-Vector3(side*x,y,z))

# A monkey at rest, sitting upright with its hands in its lap.
static func sitting(f):
 var q:Dictionary=BEASTS.monkey
 f.rigged=true
 f.cloth(q.coat).limb([Vector3(0.,.04,.05),Vector3(0.,.12,.05),Vector3(0.,.24,.02),Vector3(0.,.33,-.01),Vector3(0.,.38,-.02)],[Vector2(.08,.08),Vector2(.105,.100),Vector2(.088,.085),Vector2(.078,.070),Vector2(.040,.040)],10)
 f.cloth(q.under).ball(Vector3(0.,.18,-.035),Vector3(.066,.11,.055),Vector3.ZERO,8)
 for side in [-1.,1.]:
  f.cloth(q.coat).limb([Vector3(side*.07,.09,.03),Vector3(side*.11,.19,-.11),Vector3(side*.095,.09,-.15),Vector3(side*.09,.025,-.15)],[.046,.036,.026,.022],6)
  f.limb([Vector3(side*.07,.325,-.01),Vector3(side*.12,.23,-.04),Vector3(side*.07,.19,-.13),Vector3(side*.03,.20,-.155)],[.030,.025,.021,.018],6)
  f.cloth(q.hoof).ball(Vector3(side*.092,.018,-.18),Vector3(.022,.015,.040),Vector3.ZERO,6).ball(Vector3(side*.022,.20,-.165),Vector3(.018,.018,.022),Vector3.ZERO,6)
 f.cloth(q.coat).limb([Vector3(0.,.05,.10),Vector3(.03,.03,.22),Vector3(.12,.02,.34),Vector3(.24,.025,.34),Vector3(.30,.04,.26)],[.022,.020,.018,.016,.010],6)
 f.joint=Vector2(5.,1.)
 var size:float=q.head
 var poll=Vector3(0.,.415,-.03)
 f.cloth(q.coat).ball(poll+Vector3(0.,size*.15,0.),Vector3(size*.54,size*.55,size*.55),Vector3.ZERO,10)
 f.cloth("c9a582").ball(poll+Vector3(0.,size*.06,-size*.32),Vector3(size*.40,size*.42,size*.28),Vector3.ZERO,9).ball(poll+Vector3(0.,-size*.10,-size*.52),Vector3(size*.24,size*.19,size*.18),Vector3.ZERO,8)
 for side in [-1.,1.]:
  f.cloth("c9a582").ball(poll+Vector3(side*size*.55,size*.18,size*.04),Vector3(size*.09,size*.17,size*.15),Vector3.ZERO,6)
  f.cloth(EYE).ball(poll+Vector3(side*size*.17,size*.16,-size*.56),Vector3.ONE*size*.07,Vector3.ZERO,5)
 f.joint=Vector2.ZERO

# ---- Sea and shore ----

static func dolphin(f):
 f.rigged=true
 var rows=[]
 for s in [[-1.12,.012,-.05],[-1.08,.035,-.05],[-.92,.050,-.045],[-.88,.095,-.02],[-.74,.160,0.],[-.46,.215,.01],[-.10,.235,.01],[.24,.205,.02],[.56,.130,.03],[.84,.062,.04],[1.00,.030,.045],[1.04,.006,.045]]: rows.append(ring(Vector3(0.,s[2],s[0]),s[1]*.94,s[1],14))
 f.cloth("5f7787").skin(rows)
 f.cloth("cfd8da").ball(Vector3(0.,-.085,-.22),Vector3(.172,.150,.58),Vector3.ZERO,12)
 f.cloth("4f6675")
 f.limb([Vector3(0.,.18,.00),Vector3(0.,.34,.13),Vector3(0.,.44,.27)],[Vector2(.030,.15),Vector2(.020,.09),Vector2(.006,.02)],6)
 for side in [-1.,1.]:
  f.joint=Vector2(1. if side<0. else 2.,1.)
  f.limb([Vector3(side*.15,-.08,-.38),Vector3(side*.33,-.18,-.24),Vector3(side*.42,-.23,-.12)],[Vector2(.018,.085),Vector2(.014,.060),Vector2(.005,.014)],6,Vector3.UP)
  f.joint=Vector2.ZERO
  f.limb([Vector3(side*.02,.045,.96),Vector3(side*.17,.045,1.08),Vector3(side*.30,.045,1.22)],[Vector2(.020,.085),Vector2(.013,.060),Vector2(.004,.012)],6,Vector3.UP)
  f.cloth(EYE).ball(Vector3(side*.125,.000,-.79),Vector3.ONE*.017,Vector3.ZERO,5)
  f.cloth("4f6675")

static func turtle(f):
 f.rigged=true
 f.cloth("56603a").ball(Vector3(0.,.10,.02),Vector3(.30,.17,.37),Vector3.ZERO,14,-.25,1.)
 # Plates of the shell.
 for row in [[-.19,0.],[.02,0.],[.22,0.],[-.10,.15],[.12,.15],[-.10,-.15],[.12,-.15]]:
  var p=Vector3(row[1],0.,row[0])
  var y=.10+.17*sqrt(maxf(.05,1.-pow(p.x/.30,2.)-pow((p.z-.02)/.37,2.)))
  f.cloth("7c8750" if row[1]==0. else "6e7945").ball(Vector3(p.x,y-.012,p.z),Vector3(.070,.022,.088),Vector3((p.z-.02)*1.3,0.,-p.x*3.6),8)
 f.cloth("c9bd88").ball(Vector3(0.,.075,.02),Vector3(.27,.05,.34),Vector3.ZERO,12)
 f.cloth("7c8456").limb([Vector3(0.,.10,-.30),Vector3(0.,.13,-.42),Vector3(0.,.14,-.53),Vector3(0.,.12,-.60)],[.065,.062,.072,.030],8)
 for side in [-1.,1.]:
  f.cloth(EYE).ball(Vector3(side*.062,.155,-.545),Vector3.ONE*.014,Vector3.ZERO,5)
  f.cloth("7c8456")
  f.joint=Vector2(1. if side<0. else 2.,1.)
  f.limb([Vector3(side*.20,.08,-.20),Vector3(side*.38,.07,-.26),Vector3(side*.56,.06,-.12),Vector3(side*.64,.055,.02)],[Vector2(.030,.080),Vector2(.022,.085),Vector2(.014,.060),Vector2(.005,.014)],6,Vector3.UP)
  f.joint=Vector2(3. if side<0. else 4.,1.)
  f.limb([Vector3(side*.17,.07,.28),Vector3(side*.28,.06,.40),Vector3(side*.32,.055,.50)],[Vector2(.022,.060),Vector2(.016,.055),Vector2(.005,.014)],6,Vector3.UP)
  f.joint=Vector2.ZERO

static func fish(f):
 f.rigged=true
 var rows=[]
 for s in [[-.17,.006,.010],[-.14,.020,.034],[-.05,.030,.056],[.05,.024,.046],[.13,.010,.018],[.15,.004,.010]]: rows.append(ring(Vector3(0.,0.,s[0]),s[1],s[2],7))
 f.cloth("e0b23c").skin(rows)
 f.cloth("2c6a8c").limb([Vector3(0.,.045,-.06),Vector3(0.,.075,.0),Vector3(0.,.040,.07)],[Vector2(.006,.02),Vector2(.006,.03),Vector2(.004,.01)],5)
 f.face([Vector3(0.,0.,.13),Vector3(0.,.065,.22),Vector3(0.,0.,.185),Vector3(0.,-.065,.22)],Vector3.RIGHT)
 f.face([Vector3(-.002,0.,.13),Vector3(-.002,.065,.22),Vector3(-.002,0.,.185),Vector3(-.002,-.065,.22)],Vector3.LEFT)

static func crab(f):
 f.rigged=true
 f.cloth("c4492c").ball(Vector3(0.,.075,0.),Vector3(.095,.042,.070),Vector3.ZERO,9)
 f.cloth("8e3120")
 for side in [-1.,1.]:
  for k in 4:
   f.joint=Vector2(1. if (k+int(side>0.))%2 else 2.,1.)
   var z=-.035+k*.028
   f.limb([Vector3(side*.07,.07,z),Vector3(side*.135,.105,z*1.5),Vector3(side*.175,0.,z*1.9)],[.010,.008,.004],4)
  f.joint=Vector2(3.,1.)
  f.cloth("d65a38").limb([Vector3(side*.07,.08,-.05),Vector3(side*.12,.09,-.10),Vector3(side*.085,.10,-.145)],[.013,.014,.012],5)
  f.ball(Vector3(side*.065,.105,-.165),Vector3(.030,.020,.036),Vector3(0.,side*.5,0.),7)
  f.joint=Vector2.ZERO
  f.cloth(EYE).ball(Vector3(side*.030,.130,-.055),Vector3.ONE*.011,Vector3.ZERO,5)
  f.cloth("8e3120")

const KEYS=["gull","parrot","egret","kite","bat","goat","cow","deer","buck","monkey","jaguar","crocodile","sitting","lounging","dolphin","turtle","fish","crab"]
const MANY=["gull","parrot","egret","kite","bat","fish","crab"] # Drawn as one batch a kind.

static func catalogue() -> Dictionary:
 return {"name":"creatures","keys":KEYS,"shape":shape,"sources":["res://forge.gd","res://creatures.gd"]}

static func shape(key:String) -> RefCounted:
 var f=preload("res://forge.gd").new()
 if BIRDS.has(key): bird(f,BIRDS[key])
 elif BEASTS.has(key): beast(f,BEASTS[key])
 else:
  match key:
   "sitting": sitting(f)
   "lounging": lounging(f)
   "crocodile": crocodile(f)
   "dolphin": dolphin(f)
   "turtle": turtle(f)
   "fish": fish(f)
   "crab": crab(f)
 return f

# ---- Materials ----

static func coat(key:String) -> ShaderMaterial:
 var m=ShaderMaterial.new()
 m.shader=preload("res://flock.gdshader") if key in MANY else preload("res://beast.gdshader")
 dress(m,key)
 return m

static func dress(m:ShaderMaterial,key:String):
 if BIRDS.has(key):
  var b:Dictionary=BIRDS[key]
  m.set_shader_parameter("kind",0)
  m.set_shader_parameter("root",b.body[1]*.70*WING)
  m.set_shader_parameter("hip",Vector2(-b.body[1]*.55,b.body[0]*.06)*WING)
  m.set_shader_parameter("nape",Vector2(b.body[1]*.30,-b.body[0]*.34)*WING)
  return
 if key in ["fish","crab"]:
  m.set_shader_parameter("kind",1 if key=="fish" else 2)
  return
 m.set_shader_parameter("wear",preload("res://wear.png"))
 if key in ["dolphin","turtle","crocodile"]:
  m.set_shader_parameter("kind",{"dolphin":1,"turtle":2,"crocodile":3}[key])
  m.set_shader_parameter("nape",Vector2(.150,-1.02))
  return
 var q:Dictionary=BEASTS[{"sitting":"monkey","lounging":"jaguar"}.get(key,key)]
 var half:float=q.long*.5
 var mid:float=q.tall-q.girth.y*.86
 m.set_shader_parameter("joints",Vector4(-half*.80,half*.86,mid-q.girth.y*.10,q.tall*.32))
 if q.horn=="cat": m.set_shader_parameter("rosettes",Vector2(.20 if key=="lounging" else mid,1.))
 m.set_shader_parameter("nape",Vector2(.40,-.03) if key=="sitting" else Vector2(.34,-.52) if key=="lounging" else Vector2(mid+q.girth.y*.20,-half*.92))
 m.set_shader_parameter("patches",Color(q.patch[0]))
 m.set_shader_parameter("spread",q.patch[1])
