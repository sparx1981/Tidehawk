# What helicopters carry inside and out. Each maker adds to a Craft. Invented shapes in the manner of the real ones.
import math
import numpy as np
from parts import *
from shell import body

TAU=2*math.pi
def chain(places,m): return [np.asarray(p)@m for p in places]
def sides(m): return [m,MIRROR@m]                 # A place and its mirror image.

# ---- Cockpit ----

def seat(c,places,group="body",armor=True,low=.0):
    """A crew seat. The floor lies at 0 and the sitter's hips at .35, as for the pilot in cast.gd."""
    add=lambda o,s,**k:c.add(o,s,group,places,favour=.5,**k)
    add(ease(box((0,.245,.015),(.42,.09,.42),(-.10,0,0)),.028,2),"cloth");add(ease(box((0,.60,.235),(.40,.58,.09),(.16,0,0)),.030,2),"cloth");add(ease(box((0,.985,.305),(.22,.15,.07),(.16,0,0)),.024,2),"cloth")
    add(ease(box((0,.60,.290),(.45,.66,.030),(.16,0,0)),.010),"inside");add(ease(box((0,.190,.03),(.46,.035,.46),(-.10,0,0)),.008),"inside")
    for x in (-.17,.17): add(bent([(x,low,-.10),(x,.18,-.06),(x,.22,.22),(x,low,.34)],.014,6,.05),"steel")
    if armor:
        for x in (-.245,.245): add(sheet([(-.10,.17),(.30,.17),(.36,.72),(.24,.76),(.12,.46),(-.10,.40)],.018,"x",x),"inside")
    for x in (-.10,.10): add(ease(box((x,.66,.178),(.042,.52,.006),(.16,0,0)),.001),"strap")

def controls(c,places,group="body"):
    """Stick, lever and pedals, where the hands and feet of the pilot rest."""
    add=lambda o,s,**k:c.add(o,s,group,places,favour=.4,**k)
    add(bent([(.015,.0,-.30),(.015,.20,-.34),(.0175,.50,-.285)],.011,7,.10),"steel");add(ease(sweep([(.0175,.46,-.29),(.0175,.57,-.285)],[.020,.017],8),.004),"black")
    add(bent([(-.235,.14,.10),(-.235,.30,-.02),(-.235,.41,-.20)],.012,7,.08),"steel");add(ease(sweep([(-.235,.37,-.15),(-.235,.43,-.23)],[.020,.020],8),.004),"black")
    for x in (-.113,.113): add(ease(box((x,.14,-.70),(.085,.12,.016),(.5,0,0)),.005),"steel");add(rod((x,.02,-.72),(x,.12,-.71),.008,sides=6),"steel")

def dash(c,z,y,half,deep=.20,tall=.26,screens=((-.24,.0),(.24,.0)),size=(.17,.13),group="body",lean=.22,places=(None,),foot=None):
    """An instrument panel that faces the crew, with a hood over it and lit screens."""
    m=at((0,y,z),(lean,0,0));add=lambda o,s,**k:c.add(o,s,group,chain([np.eye(4) if p is None else p for p in places],m),favour=.6,**k)
    w=half;out=[(-w,-tall*.5),(w,-tall*.5),(w,tall*.30),(w*.72,tall*.5),(-w*.72,tall*.5),(-w,tall*.30)]
    add(sheet(out,.035,"z",0.,.008),"black")
    hood=[(-w*1.03,tall*.30),(-w*.74,tall*.535),(w*.74,tall*.535),(w*1.03,tall*.30)];inner=[(x*.97,h-.014) for x,h in hood]
    add(ease(sections([[(x,h,-.10) for x,h in hood+inner[::-1]],[(x,h,deep*.55) for x,h in hood+inner[::-1]]]),.004),"black")
    add(ease(box((0,-.02,-.11),(w*1.5,tall*.70,.20)),.02),"inside")
    for x,h in screens:
        add(ease(box((x,h,.022),(size[0]+.030,size[1]+.030,.014)),.005),"steel");add(box((x,h,.0305),(size[0],size[1],.003)),"screen")
        for i in range(5):
            for e in (-1,1): add(box((x+(i-2)*size[0]*.19,h+e*(size[1]*.5+.0085),.031),(.014,.008,.004)),"strap")
    for i in range(7): add(rod(((i-3)*w*.24,-tall*.40,.016),((i-3)*w*.24,-tall*.40,.026),.009,sides=8),"steel")
    if foot is not None: add(ease(box((0,(foot-y)*.5-tall*.35,-.07),(w*.42,abs(foot-y)+.02-tall*.2,.20)),.02),"inside")

def console(c,p,size,group="body",places=(None,)):
    """The box between the seats, with rows of switches."""
    add=lambda o,s:c.add(o,s,group,places,favour=.5)
    add(ease(box(p,size),.012),"inside");top=p[1]+size[1]*.5
    for k in range(max(2,int(size[2]/.09))):
        z=p[2]-size[2]*.5+.05+k*.09;add(box((p[0],top+.002,z),(size[0]*.80,.006,.070)),"black")
        for x in (-.28,0.,.28): add(rod((p[0]+x*size[0],top+.004,z),(p[0]+x*size[0],top+.018,z),.008,sides=7),"steel")

def jug(c,p,r,long,group="body",places=(None,),stuff="red"):
    c.add(ease(turned([(0,r*.5),(.012,r),(long-.03,r),(long,r*.35),(long+.03,r*.30)],p,(0,1,0),12),.002),stuff,group,places,favour=.4)

# ---- Weapons ----

def rocket_pod(c,places,r=.155,long=1.06,tubes=7,group="body",loaded=True):
    """A drum of rocket tubes, its mouth at z = -long/2."""
    add=lambda o,s,**k:c.add(o,s,group,places,**k);a=-long*.5;b=long*.5
    drum=lathe([(a,r*.90),(a+.02,r),(b-.10,r),(b-.02,r*.86),(b,r*.80)],sides=26);seats=[(0,0)]*(tubes%2)+[(math.cos(TAU*(i+.5*(tubes==4))/(6 if tubes!=4 else 4))*r*.56,math.sin(TAU*(i+.5*(tubes==4))/(6 if tubes!=4 else 4))*r*.56) for i in range(6 if tubes!=4 else 4)]
    if tubes>7: seats=[(0,0)]+[(math.cos(TAU*i/6)*r*.38,math.sin(TAU*i/6)*r*.38) for i in range(6)]+[(math.cos(TAU*i/12+.13)*r*.74,math.sin(TAU*i/12+.13)*r*.74) for i in range(12)]
    bore=r*(.215 if tubes<=7 else .145);w=join([lathe([(a-.05,bore),(a+.16,bore)],q,14) for q in seats]);cut(drum,w)
    add(ease(drum,.004),"olive")
    for z in (a+.085,-long*.10,long*.10,b-.15): add(pipe([(z-.010,r+.005),(z+.010,r+.005)],r-.01,sides=26),"steel")
    if loaded: add(join([lathe([(a+.012,.004),(a+.03,bore*.45),(a+.06,bore*.72),(a+.15,bore*.76)],q,10) for q in seats]),"yellow",favour=.6)
    add(join([lathe([(b-.012,bore*.9),(b+.012,bore*.8)],q,12) for q in seats]),"black",favour=.5)
    for z in (-.13,.13): add(ease(box((0,r+.014,z),(.035,.04,.05)),.005),"steel")

def missile(c,places,r=.066,long=1.05,group="body",stuff="olive",nose="glass"):
    """A guided missile with a dark eye in front and four fins, pointing to -Z."""
    add=lambda o,s,**k:c.add(o,s,group,places,favour=.7,**k);a=-long*.5
    add(ease(turned([(0,r*.55),(.02,r*.80),(.06,r),(long-.03,r),(long,r*.85)],(0,0,a),(0,0,1),16),.002),stuff)
    add(turned([(-.028,r*.10),(-.018,r*.38),(.004,r*.58),(.02,r*.60)],(0,0,a),(0,0,1),12),"lens")
    add(pipe([(a+.16,r+.0015),(a+.185,r+.0015)],r-.004,sides=16),"yellow");add(pipe([(a+.34,r+.0015),(a+.352,r+.0015)],r-.004,sides=16),"steel")
    f=sheet([(long*.5-.26,0.),(long*.5-.02,0.),(long*.5-.02,r*1.6),(long*.5-.10,r*1.6)],.008,"x",0.,.002);f.data.transform(Matrix.Translation((0,r*.9,0)))
    c.add(f,stuff,group,[np.asarray(p if p is not None else np.eye(4))@q for p in places for q in ring(4,math.pi/4)],favour=.7)
    f=sheet([(-long*.5+.24,0.),(-long*.5+.36,0.),(-long*.5+.36,r*.9)],.007,"x",0.,.002);f.data.transform(Matrix.Translation((0,r*.9,0)))
    c.add(f,stuff,group,[np.asarray(p if p is not None else np.eye(4))@q for p in places for q in ring(4,math.pi/4)],favour=.7)

def minigun(c,places,group="body",long=.62,feed=True):
    """Six barrels that turn, a round housing behind them and a belt from a box. The muzzles lie at z = -long."""
    add=lambda o,s,**k:c.add(o,s,group,places,**k)
    add(join([pipe([(-long,.0125),(-.04,.0125)],.0078,(math.cos(TAU*i/6)*.034,math.sin(TAU*i/6)*.034),10) for i in range(6)]),"barrel")
    for z,r in ((-long+.045,.054),(-long*.58,.054),(-.10,.056)): add(ease(lathe([(z-.011,r),(z+.011,r)],sides=20),.002),"steel")
    add(ease(lathe([(-.07,.052),(-.04,.068),(.10,.068),(.12,.060),(.20,.060),(.21,.045),(.25,.045)],sides=22),.002),"black")
    add(ease(box((.075,.03,.10),(.075,.075,.17)),.008),"steel");add(ease(turned([(0,.036),(.15,.036),(.17,.026)],(-.062,-.04,.05),(0,0,1),14),.002),"steel")
    if feed: add(ease(sweep([(.11,.03,.10),(.17,.05,.12),(.22,.01,.16),(.24,-.06,.20)],[(.020,.040)]*4,6,up=(0,0,1),power=6.),.003),"brass")

def cannon(c,p,long=1.0,group="body",r=.030):
    """A single heavy barrel on a turret under the nose. p is where it turns; the muzzle lies at z = p.z - long."""
    x,y,z=p;add=lambda o,s,**k:c.add(o,s,group,**k)
    add(ease(turned([(0,.17),(.03,.19),(.09,.19),(.12,.15)],(x,y+.16,z),(0,-1,0),22),.004),"steel")
    for e in (-1,1): add(sheet([(z-.12,y+.06),(z+.12,y+.06),(z+.06,y-.06),(z-.06,y-.06)],.020,"x",x+e*.085),"steel")
    add(ease(box((x,y-.01,z+.02),(.13,.13,.46)),.014),"black");add(ease(box((x,y+.055,z+.10),(.09,.05,.24)),.010),"steel")
    add(ease(lathe([(z-long,r*1.55),(z-long+.10,r*1.55),(z-long+.105,r),(z-.36,r),(z-.34,r*1.5),(z-.20,r*1.5)],(x,y),16),.0015),"barrel")
    for k in range(3): add(rod((x-r*1.7,y,z-long+.025+k*.026),(x+r*1.7,y,z-long+.025+k*.026),.006,sides=6),"black")
    for e in (-1,1): add(rod((x+e*.030,y+.045,z-.52),(x+e*.030,y+.045,z-.16),.010,sides=8),"steel")
    add(ease(sweep([(x+.07,y+.02,z+.08),(x+.15,y+.05,z+.10),(x+.16,y+.15,z+.12)],[(.018,.045)]*3,6,up=(0,0,1),power=6.),.003),"brass")

def eye(c,p,r,group="body",stuff="black",turn=0.):
    """A ball with lenses that looks ahead, hung in a fork."""
    x,y,z=p;add=lambda o,s,**k:c.add(o,s,group,**k)
    o=turned([(-r,r*.05),(-r*.92,r*.39),(-r*.7,r*.71),(-r*.38,r*.925),(0,r),(r*.38,r*.925),(r*.7,r*.71),(r*.92,r*.39),(r,r*.05)],p,(0,1,0),24)
    cut(o,box((x,y,z-r*1.02),(r*1.5,r*1.3,r*.28)));add(ease(o,.003),stuff,sharp=40.)
    for dx,dy,q in ((-.34,.16,.30),(.36,.20,.24),(.30,-.30,.18),(-.30,-.34,.15)):
        add(ease(rod((x+dx*r,y+dy*r,z-r*.80),(x+dx*r,y+dy*r,z-r*.93),q*r*1.18,sides=18),.0015),"steel");add(rod((x+dx*r,y+dy*r,z-r*.92),(x+dx*r,y+dy*r,z-r*.945),q*r,sides=18),"lens")

# ---- Legs and wheels ----

def skids(c,half,low,front_z,back_z,struts,group="body",r=.032,top=-.5,rise=.20,inner=.24,step=True,stuff="black"):
    """Two tubes with turned-up toes on curved cross tubes."""
    add=lambda o,s,**k:c.pair(o,s,group,**k)
    toe=[(half,low+rise,front_z),(half,low+rise*.45,front_z+.10),(half,low+rise*.10,front_z+.26),(half,low,front_z+.46),(half,low,(front_z+back_z)*.5),(half,low,back_z)];add(ease(bent(toe,r,10,.14),.0),stuff)
    add(ease(turned([(0,r*1.06),(.02,r*.8)],(half,low,back_z),(0,0,1),10),.002),stuff)
    for z in struts:
        add(bent([(0.,top,z),(inner,top,z),(half*.90,low+.15,z),(half,low+.01,z)],r*.92,8,.22),stuff)
        add(ease(turned([(-.05,r*1.34),(.05,r*1.34)],(half,low,z),(0,0,1),12),.004),"steel")
    for z in (front_z+.62,back_z-.30): add(ease(box((half,low-r*.9,z),(r*1.5,.012,.34)),.004),"steel")
    if step: add(ease(box((half-.02,low+.045+r,(struts[0]+struts[-1])*.5),(.09,.010,.30)),.003),"steel")

def wheel(c,places,r=.24,w=.14,group="body"):
    """A tyre on a rim, turning about the x axis."""
    add=lambda o,s,**k:c.add(o,s,group,places,favour=.8,**k);h=w*.5
    add(ease(turned([(-h*.72,r*.60),(-h,r*.72),(-h*.96,r*.88),(-h*.66,r*.985),(-h*.2,r),(h*.2,r),(h*.66,r*.985),(h*.96,r*.88),(h,r*.72),(h*.72,r*.60)],(0,0,0),(1,0,0),30),.0),"rubber",sharp=60.)
    add(ease(turned([(-h*.80,r*.62),(-h*.62,r*.60),(-h*.45,r*.40),(-h*.78,r*.20),(-h*.80,r*.05),(h*.80,r*.05),(h*.78,r*.20),(h*.45,r*.40),(h*.62,r*.60),(h*.80,r*.62)],(0,0,0),(1,0,0),24),.002),"steel")
    for k in range(6):
        a=TAU*k/6;add(rod((-h*.70,math.cos(a)*r*.29,math.sin(a)*r*.29),(h*.70,math.cos(a)*r*.29,math.sin(a)*r*.29),r*.035,sides=6),"bright")

# ---- Rotors ----

def head(c,blades,reach,full,y=0.,group="rotor",r=.15,grip=.075,start=0.,tone="steel",cap=True,chord=.17):
    """The top of the mast: a star with a grip for each blade. Solid blade roots run out to reach, where the blur takes over.
    The group blades holds the rest of them, out to full, for when the rotor turns slowly."""
    add=lambda o,s,places=(None,),**k:c.add(o,s,group,places,**k);turns=ring(blades,start,"Y")
    add(ease(turned([(-.09,r*.55),(-.06,r*.86),(-.035,r),(.035,r),(.06,r*.86),(.09,r*.5)],(0,y,0),(0,1,0),24),.003),tone)
    if cap: add(ease(turned([(.08,r*.62),(.11,r*.60),(.135,r*.44),(.145,r*.10)],(0,y,0),(0,1,0),20),.003),"black")
    add(ease(box((r+.06,y,0),(.22,.060,grip*1.25)),.010),tone,turns);add(ease(turned([(0,grip*.62),(.03,grip*.72),(.20,grip*.66),(.26,grip*.50)],(r+.10,y,0),(1,0,0),14),.003),"black",turns)
    for e in (-1,1): add(ease(box((r+.42,y+e*.024,0),(.20,.014,grip*1.15)),.003),"bright",turns)
    for dz in (-.022,.022): add(rod((r+.44,y-.045,dz),(r+.44,y+.045,dz),.013,sides=8),"steel",turns)
    # Cuff and the first part of the blade.
    root=r+.40;rows=[(root,.055,.030),(root+.10,chord*.62,.030),(root+.28,chord,.026),(reach,chord,.022)]
    def blade(rows): return flip(wing([(x,y-drop,-w*.38,w,t) for x,w,t,drop in rows],points=7))
    add(blade([(*q,0.) for q in rows]),"blade",turns,sharp=70.)
    sag=lambda x:.045*((x-reach)/(full-reach))**2*full/4.5;far=[(x,chord,.022,sag(x)) for x in (reach,(reach+full)*.5,full*.94)]
    c.add(blade(far),"blade","blades",turns,favour=.45,sharp=70.);c.add(blade([(full*.94,chord,.022,sag(full*.94)),(full,chord*.80,.014,sag(full))]),"yellow","blades",turns,favour=.45,sharp=70.)
    add(rod((r*.95,y-.16,grip*.95),(r+.16,y-.01,grip*.95),.010,sides=7),"bright",turns)           # Pitch links.

def plate_(c,y,group="body",r=.17,mast=.050,top=.3):
    """The mast and the two plates that tilt the blades. They do not turn."""
    add=lambda o,s,**k:c.add(o,s,group,**k)
    add(rod((0,y-.25,0),(0,y+top,0),mast,sides=16),"bright");add(ease(turned([(-.02,r),(.02,r)],(0,y,0),(0,1,0),22),.004),"steel");add(ease(turned([(-.015,r*.82),(.02,r*.82),(.045,r*.5)],(0,y+.04,0),(0,1,0),22),.004),"black")
    for k in range(3): a=TAU*k/3+.5;add(rod((math.cos(a)*r*.85,y-.24,math.sin(a)*r*.85),(math.cos(a)*r*.85,y,math.sin(a)*r*.85),.014,sides=8),"bright")
    for k in range(4):
        a=TAU*k/4+.9;add(bent([(math.cos(a)*r*.7,y+.02,math.sin(a)*r*.7),(math.cos(a)*r*1.05,y+.09,math.sin(a)*r*1.05),(math.cos(a)*mast,y+.16,math.sin(a)*mast)],.011,6,.03),"steel")

def tail_head(c,blades,reach,full,group="tail",r=.055,start=0.,chord=.10,out=1.):
    """The hub of a tail rotor, turning about the x axis, with short blade roots."""
    add=lambda o,s,places=(None,),**k:c.add(o,s,group,places,favour=.7,**k);turns=ring(blades,start,"X")
    add(ease(turned([(-.10,r*.55),(-.03,r*.8),(-.02,r),(.03,r),(.05,r*.6)],(0,0,0),(out,0,0),16),.002),"steel")
    add(ease(box((0,r+.04,0),(.034,.12,.050)),.005),"black",turns);cut_=lambda rows:flip(sections([[(.002,h,-chord*.33*w),(.009,h,-chord*.10*w),(.001,h,chord*.65*w),(-.009,h,-chord*.10*w),(-.002,h,-chord*.33*w)] for h,w in rows]))
    add(cut_(((r+.06,.55),(r+.12,1.),(reach,1.))),"blade",turns,sharp=70.);c.add(cut_(((reach,1.),(full*.88,1.))),"blade","vanes",turns,favour=.5,sharp=70.);c.add(cut_(((full*.88,1.),(full,.9))),"red","vanes",turns,favour=.5,sharp=70.)

# ---- Small things outside ----

def lamp(c,p,kind,r=.022,group="body",way=(0,1,0),pair=False):
    (c.pair if pair else c.add)(turned([(-.010,r*1.25),(0,r*1.25),(.003,r*1.05)],p,way,12),"steel",group,favour=.5);(c.pair if pair else c.add)(turned([(.0,r),(r*.6,r*.86),(r*1.05,r*.5),(r*1.2,r*.08)],p,way,12),kind,group,favour=.6)
def whip(c,p,q,r=.008,group="body"): c.add(rod(p,q,r,r*.4,sides=6),"black",group,favour=.4);c.add(ease(rod(p,np.asarray(p)+(np.asarray(q)-np.asarray(p))*.06,r*2.2,sides=8),.002),"steel",group,favour=.4)
def blade_antenna(c,p,h=.16,chord=.12,lean=.05,group="body",down=False,pair=False):
    s=-1 if down else 1;o=sections([[(x*w,p[1]+s*y,p[2]+lean*t+z*k) for x,z in ((0,-.5*chord),(.006,-.2*chord),(0,.5*chord),(-.006,-.2*chord))] for y,w,k,t in ((0,1.5,1.,0),(h*.8,1,.72,.8),(h,.5,.5,1.))]);o.data.transform(Matrix.Translation((p[0],0,0)));(c.pair if pair else c.add)(flip(o),"black",group,favour=.6)
def pitot(c,p,long=.26,group="body",pair=False): (c.pair if pair else c.add)(bent([p,(p[0],p[1]-.05,p[2]-.02),(p[0],p[1]-.06,p[2]-long)],.009,7,.03),"steel",group,favour=.5)
def handle(c,p,q,out,r=.008,group="body",pair=True):
    p,q,o=(np.asarray(x,float) for x in (p,q,out));(c.pair if pair else c.add)(bent([p,p+o,q+o,q],r,6,.03),"steel",group,favour=.5)
def cutter(c,p,up=1,group="body"):
    """A hooked blade above or below the cockpit that parts wires."""
    x,y,z=p;c.add(sheet([(z-.10,y),(z+.16,y),(z+.06,y+up*.16),(z-.20,y+up*.34),(z-.24,y+up*.33),(z-.06,y+up*.14)],.016,"x",x,.004),"black",group,favour=.6)

def nacelle(c,rows,x,y,z=0.,lines=(),squat=3.,mouth=None,**more):
    """An engine cover on each side: a whole body, out from the middle."""
    s=body([[r[0]+z,r[1],r[2],r[3],(r[2]+r[3])*.5,squat,squat] for r in rows],"both",30,13);m=s.place=at((x,y,0));c.skin(s,places=[m,m@MIRROR,MIRROR@m,MIRROR@m@MIRROR],**more);c.ribs(s,[k+z for k in lines]);c.stringers(s,(0.,))
    return s
def intake(c,p,r,group="body",way=(0,0,-1),sides_=True,fan=True):
    """A dark round air intake with a bullet in the middle."""
    add=c.pair if sides_ else c.add
    add(ease(turned([(-.14,r*.98),(-.02,r*1.02),(.02,r*.99),(.03,r*.93),(.0,r*.86),(-.12,r*.80)],p,way,24),.002),"steel",group);add(turned([(-.10,r*.84),(-.095,r*.84)],p,way,20),"black",group,favour=.5)
    if fan: add(turned([(-.10,r*.42),(-.02,r*.38),(.04,r*.24),(.07,r*.05)],p,way,16),"steel",group,favour=.6)
def exhaust(c,p,q,r0,r1,group="body",flat=1.,sides_=True):
    """A burnt pipe from p to q with a dark throat."""
    add=c.pair if sides_ else c.add;p,q=np.asarray(p,float),np.asarray(q,float);d=(q-p)/np.linalg.norm(q-p);out=sweep([p,p*.5+q*.5,q],[(r0,r0*flat),((r0+r1)*.5,(r0+r1)*.5*flat),(r1,r1*flat)],18);cut(out,sweep([p+d*.10,q+d*.05],[(r0*.86,r0*.86*flat),(r1*.90,r1*.90*flat)],18));add(ease(out,.002),"burnt",group);add(sweep([p+d*.09,p+d*.11],[(r0*.9,r0*.9*flat)]*2,16),"black",group,favour=.4)
def pylon(c,x,y0,y1,z0,z1,w=.05,group="body",stuff="skin"): c.pair(ease(sheet([(z0,y0),(z0+.10,y1),(z1-.08,y1),(z1,y0)],w,"x",x),.008),stuff,group)
def beacon(c,p,group="body",r=.030): lamp(c,p,"lamp_red",r,group)
def wingtips(c,p,group="body",r=.022): x,y,z=p;lamp(c,(x,y,z),"lamp_green",r,group,(1,0,0));lamp(c,(-x,y,z),"lamp_red",r,group,(-1,0,0))
