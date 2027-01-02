# The helicopters, in the manner of real types but without anybody's marks. Sizes are about 0.75 of the real ones.
import math
import numpy as np
from parts import *
from kit import *
from shell import *

def floor(c,s,zs,y,thick=.03,inset=.035,stuff="inside"):
    """A floor that reaches the skin."""
    half=[(s.half(z,y,inset),z) for z in zs];c.add(sheet([(-x,z) for x,z in half]+half[::-1],thick,"y",y,.004),stuff,favour=.5)
def bulkhead(c,s,z,ys,thick=.025,inset=.035,stuff="inside"):
    """A wall across the body."""
    half=[(s.half(z,y,inset),y) for y in ys];c.add(sheet([(-x,y) for x,y in half]+half[::-1],thick,"z",z,.004),stuff,favour=.5)

ALL={}
def craft(make): ALL[make.__name__]=make;return make
VOID=9;GLASS=1

def little():
    """Small egg-shaped body with a T tail. Doors off; benches or guns on the sides."""
    c=Craft("little")
    s=body([[-1.74,.005,-.14,-.15,-.145],[-1.55,.300,.12,-.385,-.14],[-1.20,.475,.42,-.515,-.10],[-.77,.570,.67,-.595,-.05],[-.30,.605,.775,-.61,-.02],[.15,.605,.78,-.60,0.],[.60,.535,.72,-.49,.04],[1.0,.405,.585,-.27,.12],[1.35,.265,.45,-.01,.20],[1.70,.160,.385,.065,.225],[2.4,.122,.365,.118,.24],[3.95,.085,.345,.178,.262]],"nose",58,19,seams=(1.62,))
    door=side([(-1.10,-.30),(-.87,.38),(-.70,.56),(-.31,.61),(-.31,-.43),(-1.00,-.45)],.07);rear=side([(-.21,.60),(.28,.60),(.44,.42),(.40,-.18),(.20,-.42),(-.21,-.43)],.07)
    pane=both(side([(-1.95,-.13),(-1.30,-.13),(-.97,.46),(-.74,.66),(-.70,.95),(-1.95,.95)],.06),wide(.020));chin=both(side([(-1.95,-.44),(-1.24,-.42),(-1.30,-.19),(-1.95,-.19)],.05),wide(.028))
    s.carve(door,VOID).carve(rear,VOID).carve(pane,GLASS).carve(chin,GLASS)
    solid_=less(less(less(less(lambda p:p[...,0]*0-9.,door),rear),pane),chin);c.rim(s,pane).rim(s,chin).rim(s,door,.022,.012,.05).rim(s,rear,.022,.012,.05)
    c.ribs(s,(.72,1.10,1.62,2.35,3.05),only=solid_).stringers(s,(-.06,),only=both(solid_,after(.5))).stringers(s,(.22,),only=both(solid_,after(.5),ahead(1.62)))
    c.line(s,lambda p:p[...,0]-.30,(.014,),only=both(solid_,after(-.62),ahead(1.1)))
    c.hatch(s,side([(.62,.06),(.98,.06),(.98,-.20),(.66,-.28)],.03));c.hatch(s,side([(.78,.44),(1.04,.40),(1.04,.27),(.78,.27)],.03));c.hatch(s,both(side([(-.6,-.72),(-.2,-.72),(-.2,-.53),(-.6,-.53)],.02)))
    c.skin(s);c.window(s,[GLASS]);l=s.lip([0],.035,[VOID]);c.hold(l,"skin",places=(None,MIRROR),favour=.5);c.liner(s,both(along(-1.6,.62),over(-.52)))
    # Floor, the wall behind the crew, the wall behind the cabin and a low bench.
    floor(c,s,(-1.42,-1.2,-.75,-.3,.15,.5),-.475);bulkhead(c,s,.50,(-.46,-.2,.1,.35,.55,.67))
    c.add(ease(box((0,-.34,.28),(.92,.24,.36)),.02),"inside",favour=.5);c.add(ease(box((0,-.20,.26),(.88,.07,.34)),.025,2),"cloth",favour=.5);c.add(ease(box((0,.09,.45),(.88,.50,.06)),.022,2),"cloth",favour=.5)
    c.add(ease(box((0,-.02,-.17),(.07,1.02,.05)),.01),"inside",favour=.5)
    places=[at((x,-.46,-.37)) for x in (-.245,.245)];seat(c,places,armor=False);controls(c,places);c.facts["crew"]=[["pilot",[x,-.46,-.37],0] for x in (-.245,.245)]
    dash(c,-1.16,-.03,.20,.16,.30,((0.,.05),),(.17,.12),foot=-.46);console(c,(0,-.36,-.62),(.16,.20,.50))
    # Cowling over the gearbox with its air intake, and the mast.
    h=body([[-.52,.01,.72,.66,.69],[-.40,.10,.845,.62,.70],[-.10,.155,.945,.60,.72],[.35,.170,.935,.58,.72],[.85,.13,.80,.50,.66],[1.30,.02,.52,.42,.47]],"both",26,11);c.skin(h,favour=.9).ribs(h,(.05,.50),only=over(.62));c.hatch(h,side([(.12,.86),(.44,.85),(.44,.70),(.12,.70)],.03))
    c.add(ease(sweep([(0,.80,-.475),(0,.80,-.445)],[(.075,.040)]*2,16,power=3.),.006),"black");plate_(c,1.06,r=.11,mast=.034,top=.12);head(c,5,1.05,3.55,0.,r=.088,grip=.055,chord=.125,cap=True);c.facts.update(pivot={"rotor":(0,1.20,0),"blades":(0,1.20,0),"tail":(-.17,.30,3.98),"vanes":(-.17,.30,3.98)},discs=[[7.1,5,.036,1.05],[1.20,4,.14,.20]])
    c.facts.update(wear=.7,gun=[.80,-.43,-.86],pod=[1.14,-.48,-.70],nose=[0,.10,-1.80],mouth=[-1.62,-.30,1.05,.70],first="#2b2d26",second="#25271f",belly="#2b2d26",pattern=[0,.55,-9],tint=[.10,.14,.14,.14])
    # Tail: fin above and below, tailplane on top with end plates.
    c.add(fin([(-.34,3.96,.22,.012),(-.10,3.80,.34,.035),(.26,3.62,.46,.055),(.62,3.80,.38,.045),(1.02,4.0,.30,.035)],points=9),"skin",sharp=60.)
    for e in (1,): c.pair(wing([(0.,1.02,3.98,.32,.036),(.60,1.02,4.03,.27,.030)],points=8),"skin",sharp=60.);c.pair(fin([(.86,4.06,.20,.010),(1.02,4.0,.30,.018),(1.22,4.08,.18,.010)],x=.605,points=7),"skin",sharp=60.)
    c.add(ease(rod((-.02,.30,3.98),(-.15,.30,3.98),.040,sides=14),.004),"steel");tail_head(c,4,.20,.60,chord=.085,out=-1.);c.add(bent([(0,-.30,4.06),(0,-.42,4.16),(0,-.43,4.30)],.012,7),"steel")
    # Exhaust under the boom, lamps, aerials, steps.
    c.facts["soot"]=[((.02,.05,1.5),(0,.02,1),1.3,.13)];c.add(pipe([(1.14,.085),(1.52,.080),(1.56,.086)],.074,(0.,.005),20),"burnt");c.add(rod((0,.005,1.20),(0,.005,1.21),.078,sides=18),"black")
    lamp(c,(0,-.62,.20),"lamp_red",.03,way=(0,-1,0));lamp(c,(0,1.045,4.14),"lamp_red",.024);lamp(c,(.632,1.05,4.12),"lamp_green",.016,way=(1,0,0));lamp(c,(-.632,1.05,4.12),"lamp_red",.016,way=(-1,0,0));lamp(c,(.13,-.555,-.95),"lamp_white",.045,way=(0,-.7,-1))
    whip(c,(.08,.345,2.3),(.10,.80,2.62));blade_antenna(c,(0,-.60,.62),.13,.10,.04,down=True);blade_antenna(c,(0,.375,2.75),.12,.10,.05);pitot(c,(.16,-.42,-1.34));cutter(c,(0,.66,-.78))
    skids(c,.80,-1.02,-1.50,1.02,(-.58,.50),r=.030,top=-.575,rise=.18,inner=.20)
    for z in (-.58,.50): c.pair(ease(sweep([(.30,-.60,z),(.52,-.68,z),(.70,-.84,z)],[(.085,.030)]*3,10,up=(0,1,.0),power=2.4),.0),"skin",favour=.7)
    # First setup: guns and rocket pods on a beam through the cabin.
    beam=lambda g:c.add(ease(sweep([(-1.18,-.335,-.02),(1.18,-.335,-.02)],.034,14),.002),"steel",g);beam("arms")
    minigun(c,sides(at((.80,-.43,-.22))),"arms",.62);rocket_pod(c,sides(at((1.14,-.48,-.04))),.118,1.18,7,"arms")
    c.pair(ease(box((.80,-.37,-.10),(.07,.09,.26)),.01),"steel","arms");c.pair(ease(box((1.14,-.345,-.02),(.05,.06,.34)),.008),"steel","arms")
    c.pair(ease(box((.44,-.30,.22),(.26,.26,.40)),.014),"olive","arms",favour=.6);c.pair(sweep([(.50,-.18,.10),(.62,-.20,.02),(.74,-.30,-.06),(.80,-.36,-.10)],[(.018,.038)]*4,6,up=(0,0,1),power=6.),"brass","arms",favour=.6)
    # Second setup: benches where four soldiers sit.
    c.pair(ease(sheet([(.66,-.74),(.94,-.74),(.94,.80),(.66,.80)],.045,"y",-.435,.008),.0),"inside","bench")
    for z in (-.62,.03,.68): c.pair(ease(sweep([(.50,-.49,z),(.92,-.475,z)],.016,8),.0),"steel","bench");c.pair(rod((.58,-.62,z),(.88,-.47,z),.012,sides=7),"steel","bench")
    for z in (-.60,-.10,.10,.66): c.pair(ease(box((.80,-.409,z),(.20,.004,.035)),.0),"strap","bench",favour=.5)
    c.pair(ease(sweep([(1.02,-.80,-.74),(1.02,-.80,.80)],.017,9),.0),"steel","bench")
    for z in (-.60,.68): c.pair(bent([(.84,-.47,z),(.92,-.72,z),(1.02,-.80,z)],.013,7,.06),"steel","bench")
    c.facts["riders"]=[["soldier",[x*.79,-.815,z],x*-90] for x in (-1,1) for z in (-.34,.32)]
    # A light gun under the nose goes with them.
    c.add(ease(box((0,-.645,-.40),(.085,.10,.46)),.010),"black","bench");c.add(ease(pipe([(-1.38,.015),(-.62,.015)],.008,(0,-.645),12),.001),"barrel","bench");c.add(ease(pipe([(-1.30,.024),(-.95,.024)],.016,(0,-.645),12),.002),"steel","bench")
    for z in (-.54,-.28): c.add(ease(box((0,-.585,z),(.05,.05,.05)),.0),"steel","bench")
    c.facts["light"]=[0,-.645,-1.40]
    return c
craft(little)

def glazing(c,s,panes,voids=(),frames=.028):
    """Cuts windows and openings, and gives the field of what is left."""
    left=lambda p:p[...,0]*0-9.
    for f in voids: s.carve(f,VOID);left=less(left,f)
    for f in panes: s.carve(f,GLASS);left=less(left,f);c.rim(s,f,frames)
    return left

def scout():
    """A light two-seater with a ball of cameras over the rotor, one rocket pod and one gun on each side."""
    c=Craft("scout")
    s=body([[-2.42,.005,-.17,-.18,-.175],[-2.28,.21,-.02,-.345,-.18],[-2.0,.37,.12,-.455,-.17,2.2,2.3],[-1.62,.495,.335,-.535,-.12,2.3,2.5],[-1.15,.575,.63,-.585,-.06,2.5,2.7],[-.75,.605,.725,-.605,-.03,2.6,2.8],[0.,.615,.745,-.605,0.,2.6,2.8],[.60,.585,.725,-.575,.02,2.5,2.7],[1.1,.485,.665,-.445,.08,2.4,2.5],[1.6,.335,.585,-.205,.20,2.2,2.3],[2.1,.210,.535,.045,.29],[2.6,.158,.505,.150,.33],[4.95,.080,.455,.285,.37]],"nose",64,19,seams=(1.85,))
    shield=both(side([(-2.4,.075),(-1.64,.075),(-1.14,.60),(-.90,.70),(-.90,1.0),(-2.4,1.0)],.05),wide(.022));chin=both(side([(-2.17,-.335),(-1.72,-.44),(-1.66,-.19),(-2.10,-.13)],.04),wide(.10))
    door=side([(-1.40,-.49),(-1.42,-.02),(-1.00,.55),(-.84,.64),(-.40,.64),(-.40,-.49)],.05);w1=side([(-1.31,.055),(-.96,.50),(-.84,.545),(-.47,.545),(-.47,.055)],.045)
    back=side([(-.32,-.49),(-.32,.64),(.30,.64),(.55,.40),(.58,-.18),(.42,-.49)],.05);w2=side([(-.25,.055),(-.25,.58),(.25,.58),(.45,.37),(.47,.055)],.045);sky=both(above([(-.78,.10),(-.36,.10),(-.36,.33),(-.78,.33)],.05),over(.5))
    left=glazing(c,s,(shield,chin,w1,w2,sky))
    c.line(s,door,only=left).line(s,door,(0.,),.016,0.,.055,only=left).line(s,back,only=left).line(s,back,(0.,),.016,0.,.055,only=left)
    c.ribs(s,(.80,1.25,1.85,2.6,3.4,4.2),only=left).stringers(s,(-.02,),only=both(left,after(.62))).stringers(s,(.22,),only=both(left,after(.62),ahead(1.85)))
    c.hatch(s,side([(.70,.02),(1.08,.02),(1.04,-.26),(.72,-.36)],.03)).hatch(s,side([(.86,.46),(1.18,.44),(1.18,.24),(.86,.24)],.03)).hatch(s,side([(-2.0,-.02),(-1.72,-.02),(-1.72,-.17),(-1.96,-.17)],.03))
    c.skin(s);c.window(s,[GLASS]);c.liner(s,both(along(-2.1,.66),over(-.55)))
    floor(c,s,(-1.95,-1.7,-1.3,-.8,0.,.62),-.50);bulkhead(c,s,.64,(-.49,-.3,0.,.3,.55,.69));places=[at((x,-.50,-.52)) for x in (-.27,.27)];seat(c,places);controls(c,places)
    dash(c,-1.52,.02,.36,.22,.30,((-.19,.045),(.19,.045)),(.16,.13),foot=-.50);console(c,(0,-.30,-.72),(.15,.36,.62))
    c.add(ease(box((0,-.20,.44),(1.0,.55,.30)),.03),"inside",favour=.4);c.add(ease(box((0,.22,.50),(.70,.28,.18)),.02),"black",favour=.4)
    # Engine housing, intake, exhaust that points up.
    h=body([[-.68,.01,.72,.64,.68],[-.50,.215,.875,.60,.72,2.6,3],[-.12,.305,1.005,.60,.75,2.8,3],[.40,.335,1.045,.58,.77,2.8,3],[1.0,.305,.985,.52,.72,2.8,3],[1.65,.20,.80,.44,.62],[2.15,.03,.55,.47,.51]],"both",34,13);grille=side([(.05,.93),(.42,.93),(.42,.74),(.05,.74)],.03);h.carve(grille,VOID);c.skin(h);c.liner(h,both(along(-.45,1.1),over(.62)),.02,favour=.2);c.hold(h.lip([0],.03,[VOID]),"skin",places=(None,MIRROR),favour=.5)
    c.pair(ease(box((.20,.83,.23),(.12,.24,.42)),.004),"black",favour=.4)
    for k in range(5): c.pair(ease(box((.318-.004*k,.765+.036*k,.235),(.050,.008,.36),(0,0,-.5)),.0),"steel",favour=.5)
    c.ribs(h,(-.30,.56,1.15),only=grown(lambda p:-grille(p),0.));c.hatch(h,side([(.64,.90),(1.06,.88),(1.06,.66),(.64,.66)],.03));exhaust(c,(0,.90,1.02),(0,1.17,1.42),.135,.150,sides_=False);c.facts["soot"]=[((0.,1.0,1.5),(0,-.20,1),1.9,.17)]
    # Mast, hub, the ball of cameras above it.
    hub_y=1.40;plate_(c,hub_y-.16,r=.13,mast=.042,top=.14);head(c,4,1.25,4.30,0.,r=.115,grip=.066,chord=.150,start=.4,cap=False);c.add(rod((0,hub_y,0),(0,hub_y+.30,0),.045,sides=14),"steel");c.add(ease(turned([(0,.055),(.02,.10),(.10,.10),(.12,.07)],(0,hub_y+.21,0),(0,1,0),18),.004),"black");eye(c,(0,hub_y+.49,0),.205,stuff="olive")
    # Tail: fin, tailplane, guard.
    c.add(fin([(-.36,5.28,.20,.014),(-.05,5.02,.36,.040),(.37,4.66,.60,.060),(.80,4.92,.46,.048),(1.28,5.22,.34,.030)],points=9),"skin",sharp=60.);c.pair(wing([(.05,.40,3.62,.42,.045),(.98,.40,3.70,.34,.034)],points=8),"skin",sharp=60.);c.pair(ease(box((.985,.40,3.87),(.018,.10,.40)),.006),"skin")
    c.add(ease(rod((-.03,.40,4.98),(-.17,.40,4.98),.050,sides=14),.004),"steel");tail_head(c,2,.24,.66,chord=.105,out=-1.,r=.06);c.add(bent([(0,-.30,5.36),(0,-.46,5.44),(0,-.48,5.62)],.013,7),"steel");c.add(ease(sweep([(0,.475,2.5),(0,.478,4.7)],[(.035,.030)]*2,10),.0),"skin",favour=.6)
    # Legs, pylons, a pod and a heavy machine gun on each side.
    skids(c,.84,-1.07,-1.72,1.18,(-.78,.66),r=.034,top=-.575,rise=.20,inner=.24)
    c.pair(ease(sweep([(.46,-.34,.02),(.80,-.20,.02),(1.02,-.20,.02)],[(.10,.030)]*3,10,up=(0,1,0),power=2.6),.0),"skin",favour=.8);pylon(c,.96,-.20,-.33,-.26,.30)
    rocket_pod(c,sides(at((1.06,-.47,-.02))),.128,1.22,7);add=lambda o,k,**m:c.pair(o,k,**m)
    add(ease(box((.79,-.36,.06),(.085,.11,.52)),.010),"black");add(ease(pipe([(-.98,.016),(-.20,.016)],.009,(.79,-.36),12),.001),"barrel");add(ease(pipe([(-.92,.026),(-.52,.026)],.017,(.79,-.36),12),.002),"steel");add(ease(box((.79,-.26,.10),(.045,.10,.16)),.006),"steel");add(ease(sweep([(.75,-.33,.10),(.66,-.28,.14),(.58,-.24,.16)],[(.016,.036)]*3,6,up=(0,0,1),power=6.),.0),"brass",favour=.6)
    lamp(c,(0,-.61,.30),"lamp_red",.030,way=(0,-1,0));beacon(c,(0,1.30,5.40),r=.024);wingtips(c,(1.0,.40,3.72));lamp(c,(0,-.50,-1.92),"lamp_white",.050,way=(0,-.75,-1))
    whip(c,(.10,.50,2.9),(.13,1.02,3.2));blade_antenna(c,(0,-.58,.55),.14,.12,.05,down=True);blade_antenna(c,(.0,.50,3.15),.13,.12,.05);pitot(c,(.17,-.37,-2.06));cutter(c,(0,.69,-.92));cutter(c,(0,-.50,-1.66),-1)
    for z in (-.62,.14): handle(c,(.617,-.05,z),(.612,-.05,z+.09),(.018,0,0))
    c.facts.update(crew=[["pilot",[x,-.50,-.52],0] for x in (-.27,.27)],pivot={"rotor":(0,hub_y,0),"blades":(0,hub_y,0),"tail":(-.19,.40,4.98),"vanes":(-.19,.40,4.98)},discs=[[8.6,4,.040,1.25],[1.32,2,.19,.24]],gun=[.79,-.36,-1.0],pod=[1.06,-.47,-.72],nose=[0,.10,-2.48],mouth=[-2.28,-.27,1.30,.80],first="#4a5138",second="#3a4130",belly="#454b39",pattern=[0.,.55,-9],tint=[.10,.15,.14,.14],long=7.)
    return c
craft(scout)

def heavy():
    """Two in a row behind flat panes, missiles and rockets on short wings, a radar dome on the mast."""
    c=Craft("heavy")
    ring_=lambda top,sill,w,low,bw,mid=None:[[0,top],[sill,top],[w,top-.12 if mid is None else mid],[w,low+.22],[bw,low],[0,low]]
    rows=[[-3.62,ring_(-.16,.10,.15,-.52,.08,-.22)],[-3.10,ring_(.0,.245,.30,-.72,.16,-.10)],[-2.55,ring_(.05,.36,.42,-.82,.24,-.06)],[-1.98,ring_(.10,.445,.49,-.86,.28,-.02)],[-1.32,ring_(.20,.475,.52,-.87,.30,.06)],[-.66,ring_(.30,.49,.54,-.87,.30,.14)]]
    s=facets(rows);tub=both(above([(-3.03,-.2),(-3.03,.205),(-2.55,.325),(-1.98,.41),(-1.32,.44),(-.72,.455),(-.72,-.2)],0.),over(-.05));s.carve(tub,VOID);left=less(lambda p:p[...,0]*0-9.,tub)
    c.creases(s,only=left).ribs(s,(-2.8,-1.72),only=left).hatch(s,side([(-2.45,-.12),(-1.95,-.10),(-1.95,-.38),(-2.45,-.40)],.02)).skin(s);c.liner(s,both(along(-3.3,-.6),over(-.80)),.03)
    # The rest of the body: deck, belly, tail.
    low=facets([[-.66,ring_(.80,.25,.54,-.87,.30,.42)],[.10,ring_(.92,.28,.55,-.86,.30,.46)],[1.0,ring_(.88,.28,.54,-.80,.28,.44)],[1.75,ring_(.72,.24,.47,-.62,.24,.40)],[2.5,ring_(.60,.18,.36,-.32,.18,.34)],[3.4,ring_(.54,.13,.26,-.06,.12,.34)],[5.72,ring_(.52,.08,.165,.18,.08,.38)],[6.2,ring_(.50,.05,.11,.24,.05,.38)]])
    c.creases(low).ribs(low,(-.28,.55,1.35,2.5,3.4,4.3,5.2)).stringers(low,(.10,)).hatch(low,side([(.62,.02),(1.22,.02),(1.22,-.42),(.62,-.46)],.03)).hatch(low,side([(-.20,.02),(.42,.02),(.42,-.50),(-.20,-.50)],.03)).hatch(low,side([(1.50,.20),(1.95,.20),(1.95,-.10),(1.50,-.16)],.03)).skin(low)
    wall=[[0,.80],[.25,.80],[.54,.42],[.54,-.65],[.30,-.87],[0,-.87]];c.add(sheet([(-x,y) for x,y in wall]+[(x,y) for x,y in wall[::-1]],.06,"z",-.665,.002),"inside",favour=.5)
    # Flat panes: gunner in front, pilot behind and above.
    F=lambda x,y,z:(x,y,z);a0,a1,b1=F(.205,-.01,-3.06),F(.185,.50,-2.68),F(.205,.60,-1.98);b2,b3=F(.215,.89,-1.62),F(.235,.93,-.68);s0,s1,s2=F(.436,.075,-1.98),F(.468,.172,-1.32),F(.481,.272,-.68)
    m=lambda p:(-p[0],p[1],p[2]);c.panes([[a0,m(a0),m(a1),a1],[a1,m(a1),m(b1),b1],[b1,m(b1),m(b2),b2]],.030,pair=False);c.panes([[b2,m(b2),m(b3),b3]],.05,pair=False)
    c.panes([([a0,a1,b1,s0],.032),([s0,b1,b2,s1],.030),([s1,b2,b3,s2],.032)])
    for z,y in ((-1.98,.10),(-2.72,.03)): pass
    c.add(ease(box((0,.18,-1.86),(.80,.50,.05),(-.15,0,0)),.012),"inside",favour=.5);places=[at((0,-.68,-2.16)),at((0,-.34,-.98))];seat(c,places);controls(c,places);c.add(ease(box((0,-.70,-2.35),(.62,.03,1.30)),.006),"inside",favour=.4);c.add(ease(box((0,-.36,-1.20),(.80,.03,1.15)),.006),"inside",favour=.4)
    dash(c,-2.93,.03-.12,.17,.14,.26,((0,.03),),(.20,.14),foot=-.66);dash(c,-1.78,.34,.24,.16,.28,((-.115,.03),(.115,.03)),(.14,.14),foot=-.1)
    # Cheeks full of electronics.
    cheek=facets([[-3.02,[[.27,-.16],[.30,-.18],[.33,-.26],[.33,-.48],[.28,-.58],[.22,-.60]]],[-2.62,[[.36,-.10],[.56,-.13],[.66,-.24],[.66,-.54],[.54,-.70],[.26,-.74]]],[-.55,[[.46,-.10],[.66,-.13],[.77,-.24],[.77,-.56],[.64,-.72],[.30,-.78]]],[.42,[[.50,-.12],[.60,-.14],[.66,-.24],[.66,-.54],[.56,-.70],[.34,-.78]]],[.86,[[.50,-.16],[.53,-.18],[.56,-.26],[.56,-.48],[.52,-.58],[.40,-.66]]]])
    c.creases(cheek).ribs(cheek,(-2.1,-1.55,-1.0,-.1)).skin(cheek);c.hatch(cheek,side([(-2.02,-.27),(-1.63,-.27),(-1.63,-.52),(-2.02,-.52)],.02))
    # Engines hang high on the sides; their exhausts are boxed in.
    n=nacelle(c,[[-.62,.155,.185,-.165],[-.46,.245,.27,-.25],[-.05,.285,.315,-.29],[.65,.29,.32,-.29],[1.25,.255,.28,-.25],[1.62,.18,.20,-.17]],.83,.52,0.,(-.22,.30,.85));c.hatch(n,side([(-.10,.2),(.24,.2),(.24,-.14),(-.10,-.14)],.03));intake(c,(.83,.53,-.60),.150)
    for k in (0,1,2): exhaust(c,(.86,.50+.13*(k-1),1.44),(.98,.52+.145*(k-1),2.02),.105,.098,flat=.55)
    c.pair(ease(sections([[(x,y,z) for x,y in ((.72+o,.28-h),(.99+o,.28-h),(1.02+o,.76+h),(.72+o,.76+h))] for z,o,h in ((1.34,0.,0.),(1.90,.08,.02))]),.02,2),"skin",favour=.8);c.facts["soot"]=[((.95,.52,1.95),(-.20,-.02,1),2.3,.26)]
    c.pair(ease(box((.56,.50,.35),(.20,.34,1.1)),.03),"skin",favour=.7)
    top=body([[-1.0+.3,.01,.84,.80,.82],[-.50,.17,1.02,.80,.88,3,3],[0.,.25,1.12,.80,.92,3,3],[.9,.24,1.08,.78,.90,3,3],[1.9,.16,.86,.62,.72,3,3],[2.7,.02,.60,.54,.57]],"both",26,11);c.ribs(top,(-.25,.45,1.1,1.6)).skin(top,favour=.9);
    for k in range(6): c.pair(ease(box((.150,1.10-.012*abs(k-2),.38+k*.085),(.13,.02,.045),(0,0,-.16)),.002),"black",favour=.5)
    # Short wings.
    c.pair(wing([(.50,-.06,-.42,1.02,.115),(1.90,-.14,-.26,.80,.080)],points=9),"skin",sharp=60.);c.pair(ease(sheet([(-.34,-.20),(.60,-.20),(.66,-.08),(.5,-.06),(-.20,-.06)],.05,"x",1.915),.014),"skin")
    pylon(c,1.06,-.13,-.34,-.18,.42);pylon(c,1.58,-.15,-.32,-.18,.42);rocket_pod(c,sides(at((1.58,-.52,.06))),.198,1.32,19)
    c.pair(ease(box((1.06,-.46,.10),(.06,.26,.90)),.008),"steel");c.pair(ease(box((1.06,-.47,.10),(.20,.04,.80)),.006),"steel")
    missile(c,[g@at((1.06+x,y,.04)) for g in (np.eye(4),MIRROR) for x in (-.115,.115) for y in (-.365,-.585)],.066,1.12)
    # Nose: cameras in two drums, a third on top, and the chain gun.
    c.add(ease(sections([[(x,y,z) for x,y in ((-w,-.50),(w,-.50),(w*1.1,-.30),(w*.8,-.14),(-w*.8,-.14),(-w*1.1,-.30))] for z,w in ((-3.72,.10),(-3.50,.17),(-3.30,.20))]),.012),"skin")
    c.add(ease(rod((-.245,-.40,-3.74),(.245,-.40,-3.74),.150,sides=26),.010),"black");c.pair(ease(rod((.20,-.40,-3.74),(.262,-.40,-3.74),.118,sides=20),.006),"steel")
    for x,w,h in ((-.120,.17,.17),(.110,.15,.14)): c.add(ease(box((x,-.395,-3.885),(w+.022,h+.022,.03)),.005),"steel");c.add(box((x,-.395,-3.9025),(w,h,.004)),"lens")
    c.add(ease(rod((0,-.19,-3.68),(0,-.10,-3.68),.085,.080,sides=20),.006),"steel");c.add(ease(rod((0,-.10,-3.68),(0,.02,-3.68),.088,sides=20),.010),"black");c.add(box((0,-.045,-3.765),(.085,.060,.02)),"lens")
    cannon(c,(0,-1.02,-2.20),1.15,r=.030)
    # Radar dome, rotor.
    hub_y=1.50;plate_(c,hub_y-.20,r=.17,mast=.060,top=.18);head(c,4,1.45,4.9,0.,r=.15,grip=.085,chord=.19,start=.3,cap=False);c.add(rod((0,hub_y,0),(0,hub_y+.30,0),.060,sides=14),"steel");c.add(ease(turned([(0,.10),(.02,.30),(.07,.405),(.16,.43),(.24,.40),(.30,.28),(.325,.06)],(0,hub_y+.27,0),(0,1,0),34),.006),"olive",sharp=60.)
    # Fin, tail rotor on the left, moving tailplane, wheels.
    c.add(fin([(.16,6.10,.34,.05),(.46,5.66,.86,.10),(1.0,5.88,.72,.085),(1.95,6.30,.50,.050)],points=10),"skin",sharp=60.);c.add(ease(box((0,1.98,6.52),(.07,.05,.46)),.02),"accent" if 0 else "skin");c.pair(wing([(.04,.26,6.22,.56,.055),(1.20,.26,6.28,.48,.040)],points=8),"skin",sharp=60.)
    c.add(ease(rod((-.02,1.42,6.30),(-.20,1.42,6.30),.075,sides=16),.006),"steel");tail_head(c,4,.30,.98,chord=.13,out=-1.,r=.075,start=.0)
    wheel(c,sides(at((.86,-1.30,-.92))),.245,.17);c.pair(bent([(.48,-.72,-1.55),(.70,-.98,-1.30),(.74,-1.26,-.95),(.84,-1.30,-.92)],[.060,.055,.050,.045][0],10,.08),"steel");c.pair(rod((.50,-.52,-.92),(.72,-1.16,-1.02),.030,sides=10),"bright");c.pair(rod((.50,-.52,-.92),(.60,-.82,-.97),.044,sides=10),"steel")
    wheel(c,[at((0,-.46,6.02))],.16,.10);c.add(bent([(0,.20,5.62),(0,-.20,5.80),(.075,-.36,5.94),(.075,-.46,6.02)],.032,8,.06),"steel");c.add(rod((.085,-.46,6.02),(-.06,-.46,6.02),.022,sides=8),"steel")
    beacon(c,(0,2.02,6.50),r=.026);wingtips(c,(1.95,-.12,-.16));lamp(c,(0,-.86,-1.55),"lamp_white",.055,way=(0,-.8,-1));whip(c,(.05,.54,3.4),(.07,1.05,3.75));blade_antenna(c,(0,-.70,1.55),.15,.13,.05,down=True);blade_antenna(c,(0,.54,4.2),.14,.12,.05);pitot(c,(.60,.0,-.35),pair=True);cutter(c,(0,.90,-1.05))
    for x in (.50,): handle(c,(.545,.02,-2.2+.6),(.545,.02,-1.5+.6),(.03,0,0),.010)
    for z in (-1.72,-1.20): c.pair(ease(box((.60,-.86,z),(.16,.02,.10)),.004),"steel",favour=.4)
    c.facts.update(crew=[["pilot",[0,-.68,-2.16],0],["pilot",[0,-.34,-.98],0]],pivot={"rotor":(0,hub_y,0),"blades":(0,hub_y,0),"tail":(-.24,1.42,6.30),"vanes":(-.24,1.42,6.30)},discs=[[9.8,4,.042,1.45],[1.96,4,.14,.30]],gun=[0,-1.02,-3.40],pod=[1.58,-.52,-.72],nose=[0,.05,-3.98],mouth=[-3.05,-.46,1.5,.85],first="#454a38",second="#383d2f",belly="#40443a",pattern=[0.,.5,-9],tint=[.07,.11,.10,.28],long=10.,mid=(0,.2,1.4))
    return c
craft(heavy)

def stealth():
    """Flat facets that send radar away, weapons behind doors and a fan inside the tail."""
    c=Craft("stealth")
    R=lambda top,wt,w,mid,bw,low:[[0,top],[wt,top],[w,mid],[bw,low],[0,low]]
    front=[[-3.22,R(-.205,.03,.055,-.245,.03,-.285)],[-2.78,R(-.015,.17,.36,-.20,.17,-.50)],[-2.05,R(.125,.335,.575,-.155,.30,-.635)],[-1.35,R(.255,.395,.70,-.115,.38,-.69)],[-.62,R(.40,.43,.765,-.08,.40,-.70)]]
    s=facets(front);tub=both(above([(-2.66,-.2),(-2.66,.165),(-2.05,.295),(-1.35,.355),(-.70,.39),(-.70,-.2)],0.),over(-.08));s.carve(tub,VOID);left=less(lambda p:p[...,0]*0-9.,tub)
    c.creases(s,only=left).ribs(s,(-2.45,-1.70,-1.0),only=left).hatch(s,side([(-1.62,-.20),(-1.10,-.18),(-1.10,-.46),(-1.56,-.46)],.0)).skin(s);c.liner(s,both(along(-2.9,-.6),over(-.62)),.03)
    back=facets([[-.62,R(.83,.27,.765,-.08,.40,-.70)],[.30,R(.935,.30,.79,-.05,.42,-.69)],[1.20,R(.90,.27,.74,.0,.38,-.58)],[2.10,R(.78,.20,.565,.10,.28,-.36)],[3.10,R(.70,.135,.385,.22,.18,-.11)],[4.30,R(.66,.10,.27,.33,.12,.07)],[4.72,R(.65,.09,.215,.36,.10,.10)],[4.98,R(.64,.05,.10,.37,.05,.14)]])
    bay=both(side([(-.50,-.11),(.92,-.075),(.92,-.50),(-.50,-.56)],.0),wide(.3));back.carve(bay,VOID);rest=less(lambda p:p[...,0]*0-9.,bay);vent=side([(1.75,.335),(4.25,.455),(4.25,.505),(1.75,.415)],.0);back.carve(vent,VOID);rest=less(rest,vent)
    c.creases(back,only=rest).ribs(back,(-.60+.02,1.2,2.1,3.1,4.0),only=rest).line(back,bay,only=rest,level=.012).hatch(back,side([(1.35,.02),(1.85,.06),(1.80,-.26),(1.35,-.34)],.0)).hatch(back,side([(.1,.62),(.72,.62),(.72,.28),(.1,.28)],.0)).skin(back);c.hold(back.lip([0],.05,[VOID]),"inside",places=(None,MIRROR),favour=.5);c.liner(back,along(1.6,4.5),.06,"burnt",favour=.3)
    c.pair(ease(box((.44,-.32,.21),(.03,.50,1.46)),.004),"inside",favour=.5);c.pair(ease(box((.56,-.09,.21),(.34,.03,1.46)),.004),"inside",favour=.4);c.pair(ease(box((.52,-.55,.21),(.22,.03,1.46)),.004),"inside",favour=.4)
    for z in (-.52,.94): c.pair(ease(box((.58,-.32,z),(.30,.48,.03)),.004),"inside",favour=.4)
    # Doors: the same skin, swinging on its upper edge, with two missiles inside each.
    hinge=(.775,-.095,.21);d=back.piece([VOID]);w=(d["v"][d["t"]].mean(1)@[0,1,0])<.1;d["t"]=d["t"][w];d=compact(d);c.hold(dict(d,v=d["v"]-hinge),"skin",places=(None,MIRROR),to=["door_r","door_l"],kind="");inner=dict(d,v=d["v"]-hinge-d["n"]*.025,n=-d["n"],t=d["t"][:,::-1]);c.hold(inner,"inside",places=(None,MIRROR),to=["door_r","door_l"],favour=.5)
    for k,(x,y) in enumerate(((-.19,-.13),(-.30,-.32))):
        m=at((x,y,0));missile(c,[m,MIRROR@m],.058,1.05)
        for p in c.parts[-5:]: p["to"]=["door_r" if np.linalg.det(q[:3,:3])>0 else "door_l" for q in p["places"]]
    # Tandem canopy of flat panes.
    F=lambda x,y,z:(x,y,z);m=lambda p:(-p[0],p[1],p[2]);a0,a1,b1=F(.15,.04,-2.72),F(.16,.52,-2.14),F(.175,.655,-1.60);b2,b3=F(.185,.875,-1.16),F(.235,.92,-.60);s0,s1,s2=F(.352,.140,-1.84),F(.402,.262,-1.18),F(.437,.385,-.60)
    c.panes([[a0,m(a0),m(a1),a1],[a1,m(a1),m(b1),b1],[b1,m(b1),m(b2),b2],[b2,m(b2),m(b3),b3]],.026,pair=False);c.panes([[a0,a1,b1,s0],[s0,b1,b2,s1],[s1,b2,b3,s2]],.026)
    places=[at((0,-.53,-1.86)),at((0,-.27,-.84))];seat(c,places);controls(c,places);c.add(ease(box((0,-.55,-2.05),(.50,.03,1.20)),.006),"inside",favour=.4);c.add(ease(box((0,-.29,-1.02),(.66,.03,.95)),.006),"inside",favour=.4);c.add(ease(box((0,.24,-1.50),(.66,.40,.04),(-.15,0,0)),.012),"inside",favour=.4)
    c.add(sheet([(-.44,-.30),(.44,-.30),(.43,.40),(.24,.86),(-.24,.86),(-.43,.40)],.03,"z",-.605,.002),"inside",favour=.5);c.pair(sheet([(.20,.82),(.42,.38),(.755,-.09),(.60,.28),(.27,.825)],.02,"z",-.612,.0),"skin");c.add(ease(box((0,.44,3.0),(.05,.20,2.7)),.0),"burnt",favour=.3)
    dash(c,-2.60,-.02,.14,.12,.24,((0,.02),),(.18,.13),foot=-.50);dash(c,-1.62,.36,.20,.14,.26,((-.10,.02),(.10,.02)),(.13,.13),foot=-.05)
    # Shoulders: buried intakes in front, a deck that hides the engines.
    deck=facets([[-.60,[[0,.87],[.20,.87],[.47,.66],[.60,.40],[.60,.30]]],[.0,[[0,1.06],[.24,1.06],[.58,.80],[.70,.44],[.68,.26]]],[.95,[[0,1.05],[.24,1.05],[.58,.78],[.70,.42],[.68,.24]]],[1.95,[[0,.90],[.17,.90],[.40,.68],[.52,.38],[.50,.26]]],[3.0,[[0,.74],[.11,.74],[.22,.60],[.30,.42],[.28,.34]]]])
    mouth=both(front_z(-.60,.30),lambda p:np.abs(p[...,0]-(.43+(.72-p[...,1])*.45))-.115,lambda p:np.abs(p[...,1]-.63)-.155);deck.carve(mouth,VOID,.03);free=less(lambda p:p[...,0]*0-9.,mouth);c.creases(deck,only=free).ribs(deck,(.35,1.3,2.2),only=free).hatch(deck,above([(.50,.34),(1.05,.34),(1.05,.52),(.50,.52)],.0)).skin(deck);c.hold(deck.lip([0],.12,[VOID]),"black",places=(None,MIRROR),favour=.5);c.pair(ease(box((.38,.58,.02),(.30,.44,.10),(0,-.2,0)),.01),"black",favour=.4)
    # Fan in the tail with its ring, guide vanes, fin and tailplane.
    fy,fz=.66,5.36;ro,ri=.80,.565;half=[[ -.150,ri],[-.165,ri+.03],[-.120,ro-.05],[-.06,ro],[.06,ro],[.120,ro-.05],[.165,ri+.03],[.150,ri]]
    def hoop(profile,sides=40): return flip(sections([[(x,fy+math.sin(t)*r,fz+math.cos(t)*r) for x,r in profile] for t in np.linspace(0,TAU,sides+1)[:-1]]+[[(x,fy+math.sin(0)*r,fz+math.cos(0)*r) for x,r in profile]],False))
    c.add(hoop(half),"skin",sharp=50.);c.add(hoop([[.150,ri],[.05,ri-.012],[-.05,ri-.012],[-.150,ri]]),"black",favour=.5,sharp=50.)
    for k in range(7): t=TAU*k/7+.2;c.add(ease(box((.075,fy+math.sin(t)*ri*.60,fz+math.cos(t)*ri*.60),(.10,.022,ri*.95),(-t,0,0)),.004),"steel",favour=.5)
    c.add(ease(turned([(-.10,.06),(-.06,.125),(.06,.135),(.13,.10),(.16,.03)],(0,fy,fz),(1,0,0),20),.004),"steel");blades_=ring(8,0,"X")
    o=sections([[(-.004-h*.05,h,-.065),(.012,h,0.),(.004+h*.05,h,.065),(-.008,h,0.)] for h in (.10,.34,ri-.03)]);c.add(flip(o),"blade","tail",blades_,sharp=60.);c.add(ease(turned([(-.07,.07),(-.03,.12),(.03,.12),(.05,.07)],(0,0,0),(1,0,0),18),.003),"black","tail")
    c.add(fin([(fy+.58,fz-.18,.80,.15),(1.55,fz+.10,.66,.10),(2.02,fz+.34,.50,.07)],points=8),"skin",sharp=60.);c.pair(wing([(0.,2.03,fz+.36,.56,.060),(1.12,1.99,fz+.58,.34,.030)],points=8),"skin",sharp=60.);c.pair(ease(box((1.12,1.94,fz+.74),(.020,.12,.30)),.006),"skin")
    c.add(ease(sweep([(0,-.14,fz-.15),(0,-.22,fz+.2),(0,-.20,fz+.5)],[(.03,.03)]*3,10),.0),"skin")
    # Rotor under a smooth cover.
    hub_y=1.36;h=body([[-.48,.01,1.06,.98,1.02],[-.28,.20,1.16,.94,1.0],[.0,.25,1.20,.92,1.0],[.5,.20,1.13,.92,1.0],[.95,.02,1.04,.97,1.0]],"both",18,9);c.skin(h,favour=.8);plate_(c,hub_y-.12,r=.12,mast=.06,top=.10);head(c,5,1.35,4.45,0.,r=.16,grip=.085,chord=.17,tone="black");c.add(ease(turned([(-.02,.30),(.05,.29),(.11,.20),(.14,.05)],(0,.05,0),(0,1,0),24),.004),"black","rotor",sharp=60.)
    # Twin gun in the chin, cameras in the nose.
    c.add(ease(sections([[(w*x,-.60+y*d,z) for x,y in ((1,1),(1.,.2),(.5,-1),(-.5,-1),(-1.,.2),(-1,1))] for z,w,d in ((-2.46,.07,.06),(-2.15,.15,.14),(-1.80,.15,.14),(-1.5,.08,.06))]),.008),"skin")
    for x in (-.035,.035): c.add(ease(pipe([(-3.05,.017),(-2.2,.017)],.009,(x,-.665),12),.001),"barrel")
    for z in (-2.98,-2.62): c.add(ease(box((0,-.665,z),(.13,.06,.03)),.006),"steel")
    c.add(ease(sections([[(x,y,z) for x,y in ((-w,-.44),(w,-.44),(w*.7,-.20),(-w*.7,-.20))] for z,w in ((-3.18,.10),(-2.9,.16))]),.008),"black");c.add(box((0,-.325,-3.187),(.115,.10,.012)),"lens")
    # Wheels fold away in flight.
    wheel(c,sides(at((.66,-1.10,.62))),.19,.12,"legs");c.pair(bent([(.40,-.55,.30),(.52,-.90,.46),(.58,-1.08,.60)],.042,8,.08),"steel","legs");c.pair(rod((.44,-.55,.66),(.54,-.90,.50),.024,sides=8),"bright","legs");wheel(c,[at((0,-.76,4.40))],.13,.09,"legs");c.add(bent([(0,.06,4.22),(0,-.5,4.32),(.06,-.64,4.38),(.06,-.76,4.40)],.026,8,.05),"steel","legs")
    beacon(c,(0,2.07,fz+.60),r=.022);wingtips(c,(1.135,1.99,fz+.66),r=.016);lamp(c,(.0,-.60,-2.52),"lamp_white",.035,way=(0,-.5,-1));lamp(c,(0,-.70,.9),"lamp_red",.022,way=(0,-1,0))
    c.facts.update(crew=[["pilot",[0,-.53,-1.86],0],["pilot",[0,-.27,-.84],0]],pivot={"rotor":(0,hub_y,0),"blades":(0,hub_y,0),"tail":(-.02,fy,fz),"door_r":hinge,"door_l":(-hinge[0],hinge[1],hinge[2])},discs=[[8.9,5,.040,1.35],[1.10,8,.16,.5]],gun=[0,-.665,-3.1],pod=[1.15,-.28,-.5],nose=[0,-.10,-3.3],mouth=[-2.86,-.27,1.45,.72],first="#2c3034",second="#25292c",belly="#2c3034",pattern=[0.,.5,-9],tint=[.06,.09,.11,.32],wear=.22,long=8.8,mid=(0,.2,1.1),finish=5)
    return c
def front_z(z,reach): return lambda p:p[...,2]-(z+reach)
craft(stealth)

def transport():
    """A long cabin with open doors, a gunner at each window behind the cockpit and seats for three."""
    c=Craft("transport")
    s=body([[-3.58,.005,-.33,-.34,-.335],[-3.44,.30,-.13,-.52,-.32],[-3.08,.56,.07,-.66,-.28,2.3,2.8],[-2.90,.655,.19,-.70,-.26,2.4,3.0],[-2.66,.745,.415,-.735,-.24,2.7,3.2],[-2.40,.825,.61,-.765,-.20,3.0,3.6],[-2.12,.88,.725,-.78,-.14,3.2,3.9],[-1.80,.915,.785,-.785,-.10,3.5,4.2],[-1.4,.925,.805,-.785,-.08,3.6,4.4],[1.35,.925,.805,-.785,-.08,3.6,4.4],[1.9,.845,.80,-.70,-.02,3.2,3.6],[2.6,.625,.78,-.46,.12,2.8,3.0],[3.3,.405,.745,-.16,.26,2.5,2.6],[4.2,.285,.70,.10,.38,2.4,2.4],[6.0,.18,.64,.30,.46],[6.35,.15,.62,.33,.47]],"nose",56,18,seams=(-.99,1.42,3.3))
    post=lambda p:np.abs(p[...,0]-.255)-.024;shield=less(both(side([(-3.3,.13),(-2.60,.13),(-2.27,.60),(-2.10,.70),(-2.10,1.0),(-3.3,1.0)],.04)),post);chin=both(side([(-3.28,-.50),(-2.80,-.60),(-2.78,-.34),(-3.22,-.22)],.05),wide(.19))
    door=side([(-2.56,-.66),(-2.56,.06),(-2.20,.63),(-2.06,.69),(-1.74,.69),(-1.74,-.66)],.05);w1=side([(-2.47,.06),(-2.15,.565),(-2.03,.605),(-1.82,.61),(-1.82,.06)],.045);gunner=side([(-1.62,-.02),(-1.62,.60),(-1.06,.60),(-1.06,-.02)],.06);gate=side([(-.90,-.68),(-.90,.63),(.98,.63),(.98,-.68)],.06)
    left=glazing(c,s,(shield,chin,w1),(gunner,gate));c.rim(s,gate,.022,.012,.05).rim(s,gunner,.022,.012,.05)
    c.line(s,door,only=left).line(s,door,(0.,),.016,0.,.06,only=left).ribs(s,(1.42,2.1,2.75,3.3,4.2,5.1,6.0),only=left).ribs(s,(-1.69,-.99),only=left).stringers(s,(-.05,),only=both(left,after(1.05))).stringers(s,(.36,),only=both(left,after(1.05)))
    c.hatch(s,side([(1.55,-.10),(2.0,-.08),(2.0,-.42),(1.55,-.46)],.03)).hatch(s,side([(-3.22,-.02),(-2.86,.0),(-2.84,-.20),(-3.14,-.20)],.02)).hatch(s,side([(3.5,.54),(3.95,.54),(3.95,.32),(3.5,.32)],.03)).hatch(s,side([(2.25,.52),(2.65,.52),(2.65,.20),(2.25,.20)],.03))
    c.skin(s);c.window(s,[GLASS]);c.hold(s.lip([0],.040,[VOID]),"skin",places=(None,MIRROR),favour=.5);c.liner(s,both(along(-3.2,1.36),over(-.74)),.035)
    floor(c,s,(-3.1,-2.75,-2.3,-1.85,-1.4,0.,1.34),-.70);bulkhead(c,s,1.36,(-.70,-.5,0.,.4,.65,.74))
    for x in (-.45,0.,.45): c.add(ease(box((x,-.682,.0),(.03,.012,2.5)),.002),"bright",favour=.3)
    # The sliding door stands open behind its frame.
    d=s.piece([VOID]);k=(d["v"][d["t"]].mean(1)@[0,0,1])>-.98;d["t"]=d["t"][k];d=compact(d);panel=thin(d,.3);slide=np.array([.075,0,1.92]);panel["v"]=panel["v"]+slide;c.hold(panel,"skin",places=(None,MIRROR));c.hold(dict(panel,v=panel["v"]-panel["n"]*.035,n=-panel["n"],t=panel["t"][:,::-1]),"inside",places=(None,MIRROR),favour=.4)
    for z in (1.50,2.42): c.pair(ease(sections([[(x,.26+y,z+e) for y,e in smith.pill((.235,.27),sides=20,power=5.)] for x in (.996,1.012)]),.003),"frame");c.pair(sections([[(x,.26+y,z+e) for y,e in smith.pill((.205,.24),sides=20,power=5.)] for x in (1.010,1.016)]),"lens")
    c.pair(ease(box((.965,.70,1.00),(.030,.035,3.7)),.006),"steel",favour=.5);handle(c,(1.01,-.10,1.12),(1.01,.06,1.12),(.03,0,0),.010)
    # Cockpit.
    places=[at((x,-.68,-1.98)) for x in (-.40,.40)];seat(c,places);controls(c,places);dash(c,-2.98,-.14,.52,.24,.30,((-.33,.03),(-.12,.03),(.12,.03),(.33,.03)),(.15,.14),foot=-.70);console(c,(0,-.50,-2.40),(.20,.36,.95))
    # Cabin: three seats along the back wall, tool box, straps.
    c.add(ease(box((0,-.265,.96),(1.56,.05,.40)),.018),"cloth",favour=.6)
    for x in (-.55,0.,.55):
        c.add(ease(box((x,.08,1.22),(.44,.60,.035),(.06,0,0)),.012),"cloth",favour=.6);c.add(ease(box((x,.08,1.195),(.05,.60,.008),(.06,0,0)),.001),"strap",favour=.5)
    for x in (-.80,-.28,.28,.80): c.add(rod((x,-.69,.80),(x,-.28,.80),.014,sides=7),"steel",favour=.4);c.add(rod((x,-.24,1.16),(x,.74,1.22),.012,sides=7),"steel",favour=.4)
    jug(c,(-.68,-.69,1.16),.05,.28)
    # Engines on the roof with the gearbox between them.
    top=body([[-1.72,.01,.80,.72,.76],[-1.45,.24,.96,.70,.80,3,3],[-.9,.36,1.13,.70,.86,3.4,3],[-.2,.40,1.25,.70,.90,3.4,3],[.7,.38,1.22,.70,.90,3.4,3],[1.6,.28,1.05,.66,.82,3,3],[2.5,.14,.85,.60,.72],[3.1,.02,.72,.64,.68]],"both",34,13);c.ribs(top,(-1.1,-.35,.45,1.3,2.0)).hatch(top,side([(-.22,1.14),(.34,1.14),(.34,.90),(-.22,.90)],.03)).skin(top,favour=.9)
    n=nacelle(c,[[-.86,.155,.165,-.165],[-.70,.245,.25,-.25],[-.25,.275,.29,-.29],[.55,.275,.29,-.28],[1.15,.235,.25,-.23],[1.45,.19,.20,-.18]],.60,1.00,0.,(-.40,.15,.75));c.hatch(n,side([(-.28,.17),(.06,.17),(.06,-.14),(-.28,-.14)],.03));intake(c,(.60,1.0,-.84),.150)
    c.pair(ease(sections([[(x,y,z) for x,y in ((.44+o,.82),(.80+o,.80),(.84+o,1.18),(.48+o,1.20))] for z,o in ((1.20,0.),(1.95,.07))]),.03,2),"skin",favour=.8);exhaust(c,(.70,1.0,1.80),(.80,1.0,2.10),.145,.150,flat=1.05);c.facts["soot"]=[((.78,1.0,2.0),(-.10,-.07,1),2.0,.24)]
    hub_y=1.64;plate_(c,hub_y-.20,r=.17,mast=.060,top=.16);head(c,4,1.55,5.6,0.,r=.16,grip=.09,chord=.20,start=.35)
    # Tail: swept fin, the wide moving tailplane, the rotor high on the right side.
    c.add(fin([(.36,5.72,.86,.12),(.66,5.96,.96,.13),(1.25,6.36,.74,.10),(1.92,6.84,.52,.07)],points=10),"skin",sharp=60.);c.pair(wing([(.06,.60,6.44,.74,.070),(1.55,.60,6.56,.50,.045)],points=8),"skin",sharp=60.)
    tilt=at((.25,1.74,6.98),(0,0,.33));c.add(ease(rod((.02,1.70,6.98),(.22,1.735,6.98),.085,sides=16),.006),"steel");tail_head(c,4,.34,1.15,chord=.15,out=1.,r=.085)
    wheel(c,sides(at((1.06,-1.20,-1.62))),.235,.15);c.pair(bent([(.80,-.62,-1.05),(.92,-.96,-1.34),(.96,-1.18,-1.60)],.050,10,.08),"steel");c.pair(rod((.88,-.30,-1.66),(.97,-1.10,-1.62),.032,sides=10),"bright");c.pair(rod((.88,-.30,-1.66),(.925,-.70,-1.64),.048,sides=10),"steel")
    wheel(c,[at((0,-.62,4.72))],.165,.11);c.add(bent([(0,.14,4.30),(0,-.25,4.52),(.085,-.46,4.66),(.085,-.62,4.72)],.036,8,.06),"steel");c.add(rod((.10,-.62,4.72),(-.07,-.62,4.72),.022,sides=8),"steel")
    # Wings from the roof with a pod each.
    c.pair(ease(wing([(.84,.78,.98,.46,.10),(2.02,.44,1.02,.42,.08)],points=8),.0),"skin",sharp=60.);c.pair(rod((1.50,.56,1.24),(.90,1.04,1.24),.022,sides=8),"steel");pylon(c,1.80,.46,.27,1.00,1.44);rocket_pod(c,sides(at((1.80,.06,1.20))),.172,1.30,7)
    # Nose gun, camera ball, winch, lamps.
    minigun(c,[at((0,-.94,-2.86))],"body",.62,False);c.add(ease(box((0,-.83,-2.78),(.16,.14,.30)),.012),"black");eye(c,(0,-.55,-3.50),.155);c.add(ease(rod((0,-.55,-3.36),(0,-.50,-3.10),.10,sides=14),.004),"black")
    c.add(bent([(.70,.86,-.66),(.98,.98,-.66),(1.20,.96,-.66)],.040,8,.08),"steel");c.add(ease(turned([(0,.06),(.16,.06),(.18,.04)],(1.20,.78,-.66),(0,1,0),14),.004),"black");c.add(rod((1.20,.62,-.66),(1.20,.80,-.66),.008,sides=6),"bright");c.add(ease(rod((1.20,.60,-.66),(1.20,.645,-.66),.020,sides=8),.002),"red")
    beacon(c,(0,1.95,7.10),r=.028);wingtips(c,(1.56,.60,6.72));lamp(c,(0,-.79,.60),"lamp_red",.030,way=(0,-1,0));lamp(c,(.28,-.68,-3.02),"lamp_white",.060,way=(0,-.8,-1));whip(c,(.06,.72,4.0),(.08,1.3,4.35));blade_antenna(c,(0,-.79,1.0),.16,.15,.05,down=True);blade_antenna(c,(0,.70,4.8),.15,.14,.05);pitot(c,(.52,.50,-2.50),.24,pair=True) if 0 else None;cutter(c,(0,.80,-1.92));cutter(c,(0,-.68,-2.66),-1)
    # The gun of each window, on its own post: 'mount' turns, 'mg' tips.
    minigun(c,[np.eye(4)],"mg",.78,False);c.add(ease(box((.15,-.05,.06),(.14,.20,.22)),.012),"olive","mg");c.add(ease(sweep([(.15,.05,.06),(.11,.11,.06),(.06,.04,.08)],[(.016,.040)]*3,6,up=(0,0,1),power=6.),.0),"brass","mg")
    for x in (-.10,.10): c.add(ease(bent([(x*.6,.0,.20),(x,.02,.27),(x,.05,.33)],.014,8,.03),.0),"black","mg")
    c.add(ease(rod((0,-.34,-.02),(0,-.06,-.02),.032,.026,sides=12),.003),"steel","mount");c.add(ease(box((0,-.05,-.02),(.11,.09,.08)),.010),"steel","mount")
    c.facts.update(crew=[["pilot",[x,-.68,-1.98],0] for x in (-.40,.40)],mates=[[[-.80,.20,-1.34],-1],[[.80,.20,-1.34],1]],riders=[["stray",[x,-.655,.90],0] for x in (-.55,.55,0.)],pivot={"rotor":(0,hub_y,0),"blades":(0,hub_y,0),"tail":(.25,1.74,6.98),"vanes":(.25,1.74,6.98)},discs=[[11.2,4,.042,1.55],[2.3,4,.14,.34]],gun=[0,-.94,-3.5],pod=[1.80,.06,.50],nose=[0,.05,-3.66],mouth=[-3.32,-.42,1.45,.95],first="#42473a",second="#363b2f",belly="#3e4337",pattern=[0.,.5,-9],tint=[.09,.14,.13,.17],long=11.,mid=(0,.2,1.6),dummies=[["mate_kneel.obj",[-.52,-.69,-1.34],90],["mate_kneel.obj",[.52,-.69,-1.34],-90],["stray_bench.obj",[0,-.655,.90],0]])
    return c
craft(transport)

def ring_fan(c,y,z,ro,ri,half,vanes=5,blades_=8):
    """A tail fan in its ring."""
    out=[[-half*.92,ri],[-half,ri+.025],[-half*.75,ro-.04],[-half*.35,ro],[half*.35,ro],[half*.75,ro-.04],[half,ri+.025],[half*.92,ri]];hoop=lambda q,n=32:flip(sections([[(x,y+math.sin(t)*r,z+math.cos(t)*r) for x,r in q] for t in np.linspace(0,TAU,n+1)],False))
    c.add(hoop(out),"skin",sharp=50.);c.add(hoop([[half*.92,ri],[half*.3,ri-.008],[-half*.3,ri-.008],[-half*.92,ri]]),"black",favour=.5,sharp=50.)
    for k in range(vanes): t=TAU*k/vanes+.3;c.add(ease(box((half*.45,y+math.sin(t)*ri*.55,z+math.cos(t)*ri*.55),(half*.6,.016,ri)),.0),"steel",favour=.5) if 0 else c.add(ease(rod((half*.45,y,z),(half*.45,y+math.sin(t)*ri,z+math.cos(t)*ri),.016,sides=6),.0),"steel",favour=.5)
    c.add(ease(turned([(-half*.6,ri*.1),(-half*.4,ri*.22),(half*.6,ri*.24),(half,ri*.08)],(0,y,z),(1,0,0),16),.002),"steel");o=sections([[(-.003-h*.04,h,-ri*.11),(.008,h,0.),(.003+h*.04,h,ri*.11),(-.005,h,0.)] for h in (ri*.2,ri*.95)]);c.add(flip(o),"blade","tail",ring(blades_,0,"X"),sharp=60.);c.add(ease(turned([(-half*.4,ri*.12),(-half*.1,ri*.22),(half*.2,ri*.2)],(0,0,0),(1,0,0),14),.002),"black","tail")

def wasp():
    """The enemy's scout: a glass nose, a fan in the tail and a pod on each side."""
    c=Craft("wasp")
    s=body([[-1.88,.005,-.13,-.14,-.135],[-1.70,.285,.12,-.36,-.13],[-1.34,.455,.42,-.50,-.09],[-.86,.555,.68,-.575,-.04],[-.35,.590,.755,-.595,0.],[.15,.580,.735,-.575,.02],[.60,.485,.61,-.445,.08],[1.0,.335,.49,-.225,.16],[1.45,.215,.43,.0,.22],[2.0,.158,.405,.10,.25],[3.75,.095,.375,.18,.275]],"nose",46,17,seams=(1.5,))
    shield=both(side([(-2.2,-.11),(-1.36,-.11),(-1.03,.42),(-.86,.58),(-.60,.62),(-.60,1.0),(-2.2,1.0)],.05),wide(.022));chin=both(side([(-2.2,-.42),(-1.42,-.43),(-1.44,-.17),(-2.2,-.17)],.04),wide(.03));w1=side([(-1.25,-.11),(-.97,.345),(-.82,.49),(-.30,.53),(-.30,-.11)],.06);w2=side([(-.17,-.03),(-.17,.53),(.20,.51),(.37,.30),(.39,-.03)],.06);band=along(2.55,2.86)
    left=glazing(c,s,(shield,chin,w1,w2));s.carve(band,3,only=(0,));d1=side([(-1.36,-.46),(-1.34,-.10),(-1.00,.46),(-.80,.63),(-.23,.65),(-.23,-.46)],.05)
    c.line(s,d1,only=left).line(s,d1,(0.,),.015,0.,.055,only=left).ribs(s,(.50,1.0,1.5,2.2,3.1),only=left).stringers(s,(.20,),only=both(left,after(.55))).hatch(s,side([(.56,-.02),(.88,-.02),(.86,-.24),(.58,-.32)],.03))
    c.skin(s);c.skin(s,"accent",(3,));c.window(s,[GLASS]);c.liner(s,both(along(-1.7,.5),over(-.53)))
    floor(c,s,(-1.5,-1.3,-.86,-.35,.15,.45),-.46);bulkhead(c,s,.46,(-.45,-.25,0.,.3,.5,.62));places=[at((x,-.46,-.40)) for x in (-.245,.245)];seat(c,places,armor=False);controls(c,places);dash(c,-1.22,-.05,.30,.16,.26,((-.13,.03),(.13,.03)),(.15,.12),foot=-.46);c.add(ease(box((0,-.12,.30),(.90,.50,.24)),.03),"inside",favour=.4)
    h=body([[-.50,.01,.74,.68,.71],[-.34,.15,.86,.64,.72],[.05,.20,.95,.62,.74],[.55,.19,.90,.56,.70],[1.05,.13,.70,.44,.56],[1.45,.02,.47,.40,.44]],"both",24,11);c.ribs(h,(-.15,.35)).skin(h,favour=.9);c.add(ease(turned([(0,.13),(.10,.155),(.75,.15),(.85,.11)],(0,.93,.22),(0,-.10,1),18),.006),"steel");exhaust(c,(0,.86,.98),(0,.94,1.42),.11,.125,sides_=False);c.facts["soot"]=[((0.,.8,1.4),(0,-.18,1),1.3,.14)];intake(c,(0,.955,.20),.125,way=(0,.1,-1),sides_=False)
    hub_y=1.26;plate_(c,hub_y-.14,r=.10,mast=.036,top=.12);head(c,3,1.0,3.3,0.,r=.095,grip=.058,chord=.13,start=.5)
    ring_fan(c,.42,4.08,.44,.31,.115);c.add(fin([(.78,3.92,.60,.10),(1.20,4.12,.44,.06),(1.46,4.26,.32,.04)],points=8),"accent",sharp=60.);c.pair(wing([(.04,.30,3.10,.34,.035),(.66,.30,3.14,.30,.028)],points=7),"skin",sharp=60.);c.pair(fin([(.10,3.24,.22,.010),(.30,3.14,.30,.020),(.52,3.24,.20,.010)],x=.665,points=6),"accent",sharp=60.)
    skids(c,.78,-1.00,-1.50,.98,(-.62,.52),r=.030,top=-.565,rise=.18,inner=.20)
    c.pair(ease(sweep([(.40,-.38,.0),(.96,-.34,.0)],[(.075,.024)]*2,10,up=(0,1,0),power=2.6),.0),"steel");rocket_pod(c,sides(at((.98,-.47,-.04))),.118,.98,7);c.pair(ease(box((.72,-.46,.02),(.085,.11,.50)),.010),"black");c.pair(ease(pipe([(-.95,.015),(-.20,.015)],.008,(.72,-.46),12),.001),"barrel");c.pair(ease(pipe([(-.90,.024),(-.52,.024)],.016,(.72,-.46),12),.002),"steel")
    eye(c,(0,.80,-.66),.115);beacon(c,(0,1.48,4.44),r=.022);lamp(c,(0,-.60,.1),"lamp_red",.028,way=(0,-1,0));lamp(c,(0,-.53,-1.25),"lamp_white",.040,way=(0,-.7,-1));wingtips(c,(.68,.30,3.20),r=.015);whip(c,(.05,.41,1.9),(.07,.86,2.15))
    c.facts.update(crew=[["pilot",[x,-.46,-.40],0] for x in (-.245,.245)],pivot={"rotor":(0,hub_y,0),"blades":(0,hub_y,0),"tail":(0,.42,4.08)},discs=[[6.6,3,.042,1.0],[.60,8,.16,.28]],gun=[.72,-.46,-1.0],pod=[.98,-.47,-.6],nose=[0,.1,-1.95],first="#4d4835",second="#2f3026",belly="#55554a",pattern=[.42,.62,-.42],tint=[.11,.13,.12,.18],long=5.6,mid=(0,.1,1.),size=1024)
    return c
craft(wasp)

def hind():
    """The enemy's gunship: two glass bubbles one above the other, drooping wings full of rockets."""
    c=Craft("hind")
    s=body([[-3.32,.005,-.43,-.44,-.435],[-3.18,.215,-.22,-.64,-.42],[-2.85,.345,-.05,-.76,-.40,2.3,2.8],[-2.3,.42,.05,-.82,-.34,2.6,3.0],[-1.7,.49,.17,-.86,-.28,2.8,3.2],[-1.1,.575,.34,-.88,-.20,3,3.4],[-.55,.655,.61,-.89,-.12,3.2,3.6],[-.1,.69,.72,-.89,-.10,3.2,3.6],[.9,.69,.74,-.87,-.08,3.2,3.6],[1.5,.61,.72,-.71,.0,3,3.2],[2.2,.41,.66,-.37,.16,2.6,2.6],[3.0,.26,.60,-.07,.28],[4.9,.145,.56,.22,.39],[5.25,.10,.54,.28,.41]],"nose",56,19,seams=(-.60,1.6,3.5))
    tubs=either(both(above([(-2.86,-.2),(-2.86,.20),(-2.45,.27),(-1.86,.27),(-1.86,-.2)],.0),over(-.12)),both(above([(-1.74,-.2),(-1.74,.26),(-1.1,.31),(-.56,.31),(-.56,-.2)],.0),over(.02)));cabin=[side([(z-.15,-.02),(z-.15,.30),(z+.15,.30),(z+.15,-.02)],.06) for z in (-.28,.14,.56,.98)];band=along(3.55,3.95)
    s.carve(tubs,VOID);left=less(lambda p:p[...,0]*0-9.,tubs)
    for w in cabin: s.carve(w,2);left=less(left,w);c.rim(s,w,.020,.010,.05)
    s.carve(band,3);gate=side([(-.62,-.80),(-.62,.52),(-.48,.52),(-.48,-.80)],.02)
    c.ribs(s,(-2.45,-1.75,-.55,1.25,2.2,3.0,4.5),only=left).stringers(s,(-.28,.40),only=both(left,after(-.5))).hatch(s,side([(1.4,.30),(1.85,.30),(1.85,.02),(1.4,-.04)],.03)).hatch(s,side([(-2.35,-.20),(-1.9,-.18),(-1.9,-.50),(-2.35,-.52)],.03)).hatch(s,side([(-1.62,-.06),(-1.18,.02),(-1.18,-.62),(-1.62,-.62)],.03))
    c.skin(s);c.skin(s,"lens",(2,));c.skin(s,"accent",(3,));c.hold(s.lip([0],.04,[VOID]),"inside",places=(None,MIRROR),favour=.4);c.liner(s,both(along(-3.0,-.55),over(-.72)),.03)
    # Two bubbles of glass with frames.
    for rows,ribs,sill in (([[-3.02,.01,-.02,-.10,-.05],[-2.90,.17,.19,-.16,-.03],[-2.62,.285,.44,-.22,.0],[-2.25,.325,.535,-.22,.03],[-1.98,.30,.50,-.20,.05],[-1.74,.12,.33,-.05,.10]],(-2.66,-2.02),.04),([[-2.00,.01,.30,.20,.25],[-1.86,.17,.55,.08,.22],[-1.58,.30,.80,.0,.24],[-1.15,.355,.92,.0,.28],[-.78,.34,.90,.10,.34],[-.42,.16,.78,.40,.55]],(-1.60,-.84),.30)):
        b=body([r+[2.2,2.2] for r in rows],"both",22,13);g=both(over(sill),lambda p:.020-np.abs(p[...,0]))
        for z in ribs: g=less(g,lambda p,z=z:np.abs(p[...,2]-z)-.022)
        g=both(g,after(rows[0][0]+.045),ahead(rows[-1][0]-.10));b.carve(g,GLASS);c.skin(b,"skin",(0,),favour=.9);c.window(b,[GLASS])
    places=[at((0,-.62,-2.16)),at((0,-.25,-1.02))];seat(c,places);controls(c,places);c.add(ease(box((0,-.64,-2.40),(.56,.03,1.2)),.0),"inside",favour=.4);c.add(ease(box((0,-.27,-1.25),(.64,.03,1.1)),.0),"inside",favour=.4);dash(c,-2.86,-.08,.15,.12,.24,((0,.02),),(.16,.12),foot=-.62);dash(c,-1.76,.34,.20,.14,.26,((-.10,.02),(.10,.02)),(.13,.12),foot=-.1)
    # Engines side by side on the roof, with round dust filters in front.
    top=body([[-.95,.01,.72,.64,.68],[-.70,.20,.92,.62,.76,3,3],[-.1,.30,1.16,.60,.82,3,3],[.8,.30,1.18,.60,.82,3,3],[1.7,.22,.98,.56,.76,3,3],[2.6,.10,.72,.52,.62],[3.0,.02,.62,.54,.58]],"both",28,11);c.ribs(top,(.25,1.0,1.7)).skin(top,favour=.9)
    n=nacelle(c,[[-1.22,.15,.16,-.16],[-1.08,.205,.215,-.215],[-.5,.225,.235,-.235],[.45,.225,.235,-.235],[.95,.19,.20,-.20],[1.18,.06,.08,-.08]],.33,.94,0.,(-.75,-.15,.45));c.hatch(n,side([(-.62,.15),(-.30,.15),(-.30,-.12),(-.62,-.12)],.03));c.pair(ease(turned([(-.14,.02),(-.12,.08),(-.07,.135),(0,.160),(.07,.150),(.14,.10)],(.33,.94,-1.30),(0,0,1),20),.0),"steel");c.pair(sheet([(.33+.207*np.sign(x)*abs(x)**.667,.94+.217*np.sign(y)*abs(y)**.667) for x,y in ((np.cos(a),np.sin(a)) for a in np.linspace(0,2*np.pi,24,endpoint=False))],.02,"z",-1.08,0.),"black",favour=.4);exhaust(c,(.44,.96,.80),(.86,.98,.92),.125,.135);c.facts["soot"]=[((.72,.90,.95),(-.1,-.05,1),2.0,.24)]
    hub_y=1.56;plate_(c,hub_y-.18,r=.15,mast=.055,top=.15);head(c,5,1.35,4.15,0.,r=.15,grip=.082,chord=.18)
    # Drooping wings, pods and missiles.
    c.pair(wing([(.58,.16,.02,.92,.12),(1.86,-.36,.22,.62,.08)],points=9),"skin",sharp=60.);c.pair(ease(sheet([(.20,-.78),(.84,-.78),(.90,-.30),(.18,-.30)],.035,"x",1.86),.010),"skin")
    for x,y in ((1.04,-.06),(1.46,-.23)): pylon(c,x,y,y-.17,.14,.66)
    rocket_pod(c,sides(at((1.04,-.44,.34)))+sides(at((1.46,-.61,.36))),.185,1.20,7);missile(c,sides(at((1.93,-.44,.30)))+sides(at((1.93,-.68,.30))),.052,1.15)
    # Chin gun, sensor, wheels, tail.
    minigun(c,[at((0,-.98,-2.72))],"body",.66,False);c.add(ease(turned([(0,.17),(.05,.19),(.12,.17)],(0,-.80,-2.62),(0,-1,0),20),.006),"steel");c.pair(ease(sweep([(.18,-.70,-2.95),(.18,-.74,-2.55),(.18,-.72,-2.2)],[.06,.085,.05],12),.0),"black",favour=.7);c.pair(box((.18,-.702,-2.965),(.07,.07,.012)),"lens")
    wheel(c,sides(at((.86,-1.24,.70))),.235,.16);c.pair(bent([(.56,-.66,.40),(.74,-1.0,.56),(.78,-1.22,.69)],.050,9,.08),"steel");c.pair(rod((.58,-.55,.86),(.78,-1.14,.72),.030,sides=8),"bright");wheel(c,sides(at((.10,-1.30,-1.72))),.165,.09);c.add(rod((0,-.80,-1.62),(0,-1.28,-1.72),.040,sides=10),"steel");c.add(rod((-.10,-1.30,-1.72),(.10,-1.30,-1.72),.022,sides=8),"steel")
    c.add(fin([(.36,4.66,.86,.10),(.75,4.94,.80,.09),(1.80,5.42,.46,.05)],points=9),"skin",sharp=60.);c.add(fin([(1.80,5.42,.46,.052),(1.98,5.50,.38,.036)],points=9),"accent",sharp=60.);c.pair(wing([(.08,.42,4.28,.50,.045),(1.0,.42,4.36,.38,.032)],points=8),"skin",sharp=60.);c.add(ease(rod((-.02,1.42,5.52),(-.16,1.42,5.52),.070,sides=14),.005),"steel");tail_head(c,3,.28,.86,chord=.13,out=-1.,r=.07);c.add(bent([(0,.26,5.0),(0,.02,5.20),(0,.0,5.42)],.018,8),"steel")
    beacon(c,(0,2.0,5.66),r=.026);wingtips(c,(1.96,-.33,.45));lamp(c,(0,-.89,.2),"lamp_red",.030,way=(0,-1,0));lamp(c,(.14,-.80,-2.1),"lamp_white",.050,way=(0,-.8,-1));whip(c,(.05,.62,3.2),(.07,1.15,3.5));blade_antenna(c,(0,.60,3.9),.14,.13,.05);pitot(c,(.40,.02,-2.35),.5)
    # What only the boss carries.
    c.pair(ease(sheet([(-1.66,.06),(-.72,.28),(-.72,.66),(-1.02,.66),(-1.50,.40)],.03,"x",.585),.006),"accent","elite");c.pair(ease(sheet([(-2.70,-.62),(-1.95,-.62),(-1.95,-.02),(-2.70,-.08)],.03,"x",.455),.006),"accent","elite");rocket_pod(c,sides(at((.66,-1.02,-.30))),.165,1.10,7,"elite");pylon(c,.66,-.74,-.86,-.50,.0,.05,"elite");c.add(ease(turned([(0,.07),(.02,.17),(.10,.24),(.16,.20),(.20,.04)],(0,1.16,1.10),(0,1,0),22),.004),"accent","elite")
    c.facts.update(crew=[["pilot",[0,-.62,-2.16],0],["pilot",[0,-.25,-1.02],0]],pivot={"rotor":(0,hub_y,0),"blades":(0,hub_y,0),"tail":(-.19,1.42,5.52),"vanes":(-.19,1.42,5.52)},discs=[[8.3,5,.042,1.35],[1.72,3,.15,.28]],gun=[0,-.98,-3.4],pod=[1.25,-.52,-.3],nose=[0,-.1,-3.4],first="#6a5d40",second="#45432e",belly="#6c7a80",pattern=[.46,.52,-.52],tint=[.10,.13,.12,.24],long=8.6,mid=(0,.1,1.1))
    return c
craft(hind)
