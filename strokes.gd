extends RefCounted
# How the pilot's arms swim, seen through their own eyes: breaststroke, front crawl, and treading water.
# A row is a moment of the stroke: when (0 to 1), the wrist, where the fingers point, where the back of
# the hand faces, and how much the hand closes. For the right arm, in metres, with the eye at zero and
# the water .27 below it. The left arm mirrors it.
const LEVEL=-.27
const BREAST=[
 [.00,Vector3(.075,-.265,-.50),Vector3(-.06,-.03,-1.),Vector3(.30,.95,0.),.10],   # Glide, both arms out in front.
 [.20,Vector3(.085,-.270,-.52),Vector3(.02,-.04,-1.),Vector3(.10,1.,0.),.08],
 [.36,Vector3(.300,-.295,-.47),Vector3(.42,-.16,-.90),Vector3(-.42,.85,-.30),.14],  # Sweep out.
 [.50,Vector3(.400,-.345,-.37),Vector3(.02,-.50,-.85),Vector3(-.10,.72,-.68),.20],  # Catch the water and pull.
 [.62,Vector3(.275,-.385,-.30),Vector3(-.62,-.22,-.75),Vector3(.48,.35,-.80),.26],  # Round under the chin.
 [.74,Vector3(.100,-.345,-.33),Vector3(-.20,.10,-1.),Vector3(.85,.52,0.),.22],
 [.88,Vector3(.060,-.275,-.42),Vector3(-.06,.02,-1.),Vector3(.55,.84,0.),.12]]     # And out to the front again.
const CRAWL=[
 [.00,Vector3(.110,-.255,-.50),Vector3(-.05,-.22,-1.),Vector3(-.12,1.,-.15),.08],   # The hand goes in.
 [.10,Vector3(.115,-.300,-.55),Vector3(0.,-.10,-1.),Vector3(-.05,1.,0.),.08],
 [.24,Vector3(.150,-.375,-.47),Vector3(.02,-.72,-.70),Vector3(0.,.70,-.72),.14],   # Catch.
 [.38,Vector3(.125,-.460,-.25),Vector3(-.12,-.97,-.20),Vector3(0.,.22,-.98),.16],  # Pull past the chest.
 [.50,Vector3(.240,-.470,.20),Vector3(.05,-.95,.25),Vector3(.20,-.20,-.95),.22],
 [.62,Vector3(.400,-.200,.20),Vector3(.10,-.80,-.10),Vector3(.90,.20,-.10),.34],   # Out of the water, elbow high.
 [.76,Vector3(.370,-.055,-.12),Vector3(-.05,-.52,-.85),Vector3(.45,.75,-.40),.32],  # Forward over it.
 [.89,Vector3(.215,-.080,-.40),Vector3(-.16,-.42,-.90),Vector3(.10,.90,-.35),.16]]
const TREAD=[
 [.00,Vector3(.190,-.315,-.34),Vector3(-.28,-.10,-.95),Vector3(.30,.93,0.),.20],
 [.25,Vector3(.290,-.335,-.35),Vector3(.10,-.12,-1.),Vector3(.38,.90,.05),.18],
 [.50,Vector3(.370,-.325,-.31),Vector3(.34,-.10,-.93),Vector3(.10,.99,0.),.18],
 [.75,Vector3(.280,-.345,-.30),Vector3(.02,-.14,-1.),Vector3(-.34,.92,-.05),.20]]

# The moment t of a stroke, smoothly between the rows: [wrist, fingers, back, closed].
static func moment(rows:Array,t:float) -> Array:
 var n=rows.size()
 t=fposmod(t,1.)
 var i=n-1
 while i>0 and rows[i][0]>t: i-=1
 var a=rows[i]
 var b=rows[(i+1)%n]
 var before=rows[(i+n-1)%n]
 var after=rows[(i+2)%n]
 var to:float=b[0]+(1. if i==n-1 else 0.)
 var back:float=before[0]-(1. if i==0 else 0.)
 var next:float=after[0]+(1. if i+2>=n else 0.)
 var s=(t-a[0])/(to-a[0])
 var out=[]
 for k in range(1,4): out.append(a[k].cubic_interpolate_in_time(b[k],before[k],after[k],s,to-a[0],back-a[0],next-a[0]))
 out.append(lerpf(a[4],b[4],s))
 return out

static func blend(a:Array,b:Array,t:float) -> Array:
 if t<=0.: return a
 if t>=1.: return b
 return [a[0].lerp(b[0],t),a[1].lerp(b[1],t),a[2].lerp(b[2],t),lerpf(a[3],b[3],t)]

# The hand of one arm. side is 1 for the right and -1 for the left.
static func hand(m:Array,side:float) -> Transform3D:
 var flip=Vector3(side,1.,1.)
 var x:Vector3=(m[1]*flip).normalized()
 var back:Vector3=m[2]*flip
 var z:Vector3=(back-x*back.dot(x)).normalized()*side
 return Transform3D(Basis(x,z.cross(x),z),m[0]*flip)

# How far the head rides above its mean and how much the picture rolls, for the breaststroke and the crawl.
static func lift(crawl:float,t:float) -> float:
 var breast=.055*(smoothstep(.38,.60,t)*(1.-smoothstep(.66,.90,t)))-.020
 return lerpf(breast,.014*sin(t*TAU*2.+.6)-.012,crawl)

static func roll(crawl:float,t:float) -> float: return crawl*sin(t*TAU-.5)*.075
