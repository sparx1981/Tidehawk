# What the hands hold, and every pose and step that goes with it.
import numpy as np
from body import unit
from motion import rx,ry,rz,Pose,stand,gait,fall,smooth,WALK,RUN,FALL,part_turn
from clay import SLOTS,bone,tone

WOOD="7d4f2c";BLACK="27282a";STEEL="34363a"
def turn(pitch=0.,yaw=0.,roll=0.): return ry(yaw)@rx(pitch)@rz(roll)

# ---- Shapes. The right palm is at the origin, the muzzle points along negative Z. ----

def kalash(m):
    m.box((0,.055,-.060),(.034,.062,.235),BLACK,"metal",bevel=.005);m.box((0,.092,-.060),(.028,.018,.20),STEEL,"metal",bevel=.006)
    m.box((0,-.030,.012),(.027,.092,.040),WOOD,"wood",turn=rx(-16),bevel=.010);m.tube([(0,-.004,-.018),(0,-.014,-.040),(0,-.002,-.066)],.0032,BLACK,"metal",6)
    m.box((0,.040,.155),(.030,.062,.20),WOOD,"wood",turn=rx(5),bevel=.010,taper=(.9,1.));m.box((0,.030,.258),(.032,.110,.022),WOOD,"wood",turn=rx(4),bevel=.008)
    for k in range(4): m.box((0,.004-.040*k,-.108-.004*k*k),(.024,.050,.054),"3b2f28","metal",turn=rx(-5-9*k),bevel=.005)
    m.box((0,.055,-.255),(.042,.046,.155),WOOD,"wood",bevel=.012);m.box((0,.093,-.250),(.034,.024,.135),WOOD,"wood",bevel=.010)
    m.tube([(0,.062,-.32),(0,.062,-.58)],.0088,STEEL,"metal",10);m.tube([(0,.092,-.32),(0,.092,-.42)],.0085,STEEL,"metal",8);m.tube([(0,.062,-.58),(0,.062,-.615)],[.013,.013],BLACK,"metal",10)
    m.box((0,.096,-.545),(.010,.052,.014),BLACK,"metal",bevel=.002);m.box((0,.108,-.170),(.018,.014,.040),BLACK,"metal",bevel=.003);m.tube([(.010,.090,-.02),(.046,.090,-.02)],.006,STEEL,"metal",6)
    return (0,.062,-.63),(0,.036,.268)
def carbine(m,can=True):
    m.box((0,.060,-.055),(.032,.056,.20),BLACK,"metal",bevel=.006);m.box((0,.022,-.085),(.028,.040,.070),BLACK,"metal",bevel=.006)
    m.box((0,-.032,.014),(.027,.090,.038),"1d1e1f","cordura",turn=rx(-18),bevel=.011);m.tube([(0,.004,-.020),(0,-.010,-.045),(0,.004,-.070)],.003,BLACK,"metal",6)
    m.tube([(0,.062,.045),(0,.062,.17)],.0135,BLACK,"metal",10);m.box((0,.046,.185),(.030,.090,.120),"1f2021","cordura",turn=rx(3),bevel=.012,taper=(.9,1.1))
    for k in range(3): m.box((0,-.022-.044*k,-.094-.006*k*k),(.022,.052,.056),"202122","paint",turn=rx(-4-8*k),bevel=.005)
    m.box((0,.062,-.255),(.044,.050,.20),"222426","paint",bevel=.014)
    for k in range(5): m.box((0,.090,-.185-.034*k),(.022,.008,.014),BLACK,"metal",bevel=.002)
    m.tube([(0,.062,-.35),(0,.062,-.46)],.0085,STEEL,"metal",8)
    if can: m.tube([(0,.062,-.42),(0,.062,-.425),(0,.062,-.575),(0,.062,-.58)],[.014,.0185,.0185,.014],"1b1c1d","paint",12)
    m.box((0,.096,-.065),(.030,.022,.070),BLACK,"metal",bevel=.004);m.tube([(0,.122,-.030),(0,.122,-.098)],[.019,.019],"1b1c1d","paint",12);m.ball((0,.122,-.100),(.015,.015,.003),"7a2a1a","glass",rings=3,sides=10);m.box((0,.016,-.285),(.024,.062,.026),"1d1e1f","cordura",bevel=.009)
    return (0,.062,-.60 if can else -.48),(0,.046,.245)
def smg(m):
    m.box((0,.050,-.050),(.034,.062,.24),BLACK,"metal",bevel=.008);m.box((0,-.030,.006),(.028,.086,.040),"2a2622","cordura",turn=rx(-10),bevel=.010);m.box((0,-.060,-.090),(.024,.150,.034),"232426","metal",turn=rx(-6),bevel=.005)
    m.box((0,.050,-.205),(.040,.050,.090),"2a2622","cordura",bevel=.012);m.tube([(0,.055,-.24),(0,.055,-.33)],.010,STEEL,"metal",8)
    m.tube([(-.014,.055,.06),(-.014,.050,.24),(-.014,-.010,.25)],.005,STEEL,"metal",6);m.tube([(.014,.055,.06),(.014,.050,.24),(.014,-.010,.25)],.005,STEEL,"metal",6);m.box((0,.020,.250),(.036,.080,.012),BLACK,"metal",bevel=.004)
    return (0,.055,-.34),(0,.030,.255)
def launcher(m):
    # It lies on the shoulder: the tube is above and behind the grip.
    y=.088
    m.tube([(0,y,.52),(0,y,.40),(0,y,.36),(0,y,-.46),(0,y,-.47)],[.066,.047,.041,.041,.047],"4b5036","paint",14);m.tube([(0,y,.18),(0,y,.17),(0,y,-.02),(0,y,-.03)],[.045,.055,.055,.045],WOOD,"wood",12)
    m.box((0,.026,-.020),(.030,.060,.090),BLACK,"metal",bevel=.006);m.box((0,-.030,.012),(.027,.090,.040),"3a2c20","wood",turn=rx(-14),bevel=.010);m.box((0,-.008,-.235),(.027,.100,.036),"3a2c20","wood",turn=rx(8),bevel=.010)
    m.box((-.052,y+.035,-.10),(.030,.048,.105),BLACK,"paint",bevel=.007);m.tube([(-.052,y+.040,-.04),(-.052,y+.040,-.17)],[.016,.019],BLACK,"paint",10)
    m.tube([(0,y,-.47),(0,y,-.54),(0,y,-.62),(0,y,-.74),(0,y,-.83),(0,y,-.85)],[.020,.030,.046,.044,.016,.004],"5b6138","paint",14);m.tube([(0,y,-.555),(0,y,-.575)],.0475,"b98a2f","paint",14)
    return (0,y,-.86),(0,y-.045,.05)
def machinegun(m):
    m.box((0,.070,-.10),(.056,.090,.34),BLACK,"metal",bevel=.010);m.box((0,.122,-.08),(.048,.026,.22),STEEL,"metal",bevel=.008);m.box((0,-.028,.016),(.029,.092,.042),"2d241c","wood",turn=rx(-16),bevel=.011)
    m.tube([(0,.075,-.27),(0,.075,-.80)],[.0125,.0105],STEEL,"metal",10);m.tube([(0,.040,-.27),(0,.040,-.58)],.009,STEEL,"metal",8);m.tube([(0,.075,-.80),(0,.075,-.805),(0,.075,-.87),(0,.075,-.88)],[.014,.020,.024,.020],BLACK,"metal",12)
    for k in range(7): m.tube([(0,.075,-.30-.036*k),(0,.075,-.312-.036*k)],.0205,BLACK,"metal",10)
    m.box((0,.060,.17),(.036,.088,.20),"2d241c","wood",turn=rx(5),bevel=.014,taper=(.9,1.));m.box((-.018,-.045,-.11),(.120,.130,.150),"5d6238","paint",bevel=.014);m.box((-.018,.016,-.11),(.100,.014,.13),"4a4e2e","paint")
    for k in range(7): a=.35+k*.30;m.tube([(-.036-.040*np.sin(a*.9),.085-.018*k,-.135),(-.036-.040*np.sin(a*.9),.085-.018*k,-.075)],[.0045,.0072],"c69a3d","metal",6)
    m.tube([(0,.150,-.12),(0,.170,-.16),(0,.170,-.23),(0,.140,-.27)],.007,BLACK,"metal",6);m.box((0,.108,-.735),(.008,.046,.012),BLACK,"metal",bevel=.002)
    for s in (-1,1): m.tube([(s*.016,.052,-.70),(s*.026,.046,-.44)],.006,STEEL,"metal",6)
    return (0,.075,-.89),(0,.045,.27)
def flamer(m):
    m.tube([(0,.060,.14),(0,.060,-.34)],.019,BLACK,"metal",12);m.tube([(0,.060,-.34),(0,.060,-.36),(0,.060,-.47),(0,.060,-.48)],[.024,.036,.042,.034],"56534c","metal",14);m.box((0,-.030,.010),(.028,.090,.040),"26241f","cordura",turn=rx(-14),bevel=.010)
    m.tube([(0,.008,-.10),(0,.008,-.115),(0,.008,-.255),(0,.008,-.27)],[.020,.032,.032,.020],"c8762c","paint",12);m.tube([(0,-.034,-.215),(0,-.098,-.222)],[.015,.016],"26241f","cordura",10);m.tube([(0,.095,-.33),(0,.100,-.44),(0,.090,-.485)],.005,STEEL,"metal",6);m.ball((0,.088,-.495),(.010,.013,.012),"ffb042","plain",rings=4,sides=6,a=0.)
    m.box((0,.060,.10),(.046,.056,.07),STEEL,"metal",bevel=.010);m.tube([(0,.050,.13),(.02,.0,.20),(.05,-.08,.26),(.08,-.10,.34)],.013,"1f1e1c","cordura",8)
    return (0,.060,-.50),(0,.060,.14)
def shotgun(m):
    m.box((0,.050,-.055),(.036,.060,.20),STEEL,"metal",bevel=.008);m.box((0,.0,.055),(.030,.060,.13),WOOD,"wood",turn=rx(-30),bevel=.014);m.box((0,.010,.170),(.034,.092,.17),WOOD,"wood",turn=rx(-6),bevel=.014)
    m.tube([(-.011,.062,-.15),(-.011,.062,-.56)],.0115,STEEL,"metal",10);m.tube([(.011,.062,-.15),(.011,.062,-.56)],.0115,STEEL,"metal",10);m.box((0,.034,-.255),(.044,.040,.19),WOOD,"wood",bevel=.014);m.tube([(0,.012,-.010),(0,-.008,-.036),(0,.012,-.062)],.003,STEEL,"metal",6);m.ball((0,.078,-.555),.004,"d8b45a","metal",rings=3,sides=6)
    return (0,.062,-.57),(0,.010,.26)
def handset(m): m.box((0,.01,0),(.050,.145,.034),"2f3229","paint",bevel=.010);m.tube([(.014,.08,0),(.014,.21,0)],[.006,.004],"1b1b1a","plain",6);m.box((0,.045,-.018),(.034,.030,.004),"15171a","glass");m.ball((-.014,.090,0),.005,"ff5a2a","plain",a=0.,rings=3,sides=6);return None,None
def case(m):
    m.box((0,-.140,0),(.120,.220,.340),"d9d7ca","cordura",bevel=.028)
    for s in (-1,1): m.box((s*.061,-.140,0),(.006,.034,.110),"2f9d84","plain");m.box((s*.061,-.140,0),(.006,.110,.034),"2f9d84","plain")
    m.tube([(0,-.030,-.060),(0,.0,-.045),(0,.0,.045),(0,-.030,.060)],.011,"2a2824","cordura",8);return None,None
def binoculars(m):
    for s in (-1,1): m.tube([(s*.033,0,.045),(s*.033,0,.0),(s*.036,0,-.055),(s*.037,0,-.095)],[.017,.020,.026,.029],"262722","cordura",12);m.ball((s*.037,0,-.094),(.025,.025,.006),"3a5a78","glass",rings=3,sides=12)
    m.box((0,.006,-.020),(.050,.024,.050),"262722","cordura",bevel=.008);return None,None
def hoe(m): m.tube([(0,.48,0),(0,-.95,0)],[.0135,.0155],"8a6238","wood",8);m.box((0,-.955,-.075),(.150,.012,.17),"5b5e5f","metal",turn=rx(-22),bevel=.004);m.tube([(0,-.90,0),(0,-.97,0)],.021,"3b3c3c","metal",8);return None,None
def rod(m):
    m.tube([(0,-.0,.24),(0,.0,.05),(0,.01,-.12)],[.017,.015,.013],"3a2c20","cordura",8);m.tube([(0,.01,-.12),(0,.06,-.70),(0,.18,-1.40),(0,.33,-1.95)],[.0085,.0065,.0045,.0025],"4a3226","paint",6);m.tube([(-.022,-.045,-.07),(.022,-.045,-.07)],.030,BLACK,"metal",12);m.tube([(0,0,-.07),(0,-.03,-.07)],.006,BLACK,"metal",6)
    m.tube([(0,.33,-1.95),(0,-.55,-2.15),(0,-1.30,-2.22)],.0014,"e8e6df","plain",3);m.ball((0,-1.31,-2.22),.020,"d8402a","plain",rings=4,sides=8);return None,None
def basket(m):
    ang=np.linspace(0,2*np.pi,21);rows=[(.130,.105,-.10),(.165,.130,-.08),(.195,.150,0.),(.200,.155,.045),(.188,.144,.047),(.180,.138,.0),(.150,.118,-.07)];P=np.array([[(a*np.cos(t),y,b*np.sin(t)) for t in ang] for a,b,y in rows]);m.grid(P,"a98146","wicker",flip=np.cross(P[1,1]-P[1,0],P[2,0]-P[1,0]).dot(P[1,0])<0,wrap=True)
    m.ball((0,-.095,0),(.13,.008,.105),"8a6838","wicker",rings=3,sides=12);r=np.random.default_rng(4)
    for k in range(13): t=k*2.4;q=.118*np.sqrt((k+.5)/13);m.ball((q*np.cos(t)*1.1,.012+.020*(k%3),q*np.sin(t)*.85),.034+.008*r.random(),("d8612c","c9b23a","7fa03c","c8402c")[k%4],"plain",rings=5,sides=8)
    return None,None

# hand: palm place, fingers, index finger's side, thickness of what it holds, elbow
UNDER=dict(f=(.72,.22,-.62),i=(-.30,.05,-.95),r=.021,e=(-.35,-1.,.10));PISTOL=dict(f=(-.10,-.05,-1.),i=(0.,1.,-.18),r=.016,e=(.75,-1.,.35))
TOOLS={
 "rifle":dict(make=kalash,left=dict(UNDER,at=(0,.046,-.245)),right=dict(PISTOL,at=(0,-.030,.012)),aim="shoulder"),
 "carbine":dict(make=carbine,left=dict(UNDER,at=(0,.058,-.225)),right=dict(PISTOL,at=(0,-.032,.014)),aim="shoulder"),
 "short":dict(make=smg,left=dict(UNDER,at=(0,.042,-.185)),right=dict(PISTOL,at=(0,-.030,.006)),aim="shoulder",low=((.15,1.16,-.26),(-30,28,0))),
 "launcher":dict(make=launcher,left=dict(f=(.25,.10,-1.),i=(0.,1.,0.),r=.016,e=(-.5,-1.,.1),at=(0,-.010,-.235)),right=dict(PISTOL,at=(0,-.030,.012)),aim="top",low=((.17,1.34,-.20),(14,6,0)),run=((.17,1.34,-.20),(24,8,0))),
 "mg":dict(make=machinegun,left=dict(f=(.9,-.1,-.3),i=(-.2,.2,-.9),r=.012,e=(-.6,-1.,.1),at=(0,.166,-.20)),right=dict(PISTOL,at=(0,-.028,.016),e=(.7,-.6,.8)),aim=((.20,1.06,-.16),(0,0,0)),low=((.19,1.02,-.17),(-16,20,0)),run=((.18,1.05,-.19),(10,34,0))),
 "flamer":dict(make=flamer,left=dict(f=(.45,.1,-.9),i=(0.,1.,0.),r=.016,e=(-.5,-1.,.1),at=(0,-.066,-.218)),right=dict(PISTOL,at=(0,-.030,.010),e=(.7,-.7,.6)),aim=((.17,1.16,-.20),(0,2,0)),low=((.17,1.08,-.20),(-24,22,0)),run=((.17,1.10,-.22),(12,34,0))),
 "shotgun":dict(make=shotgun,left=dict(UNDER,at=(0,.030,-.235)),right=dict(f=(-.15,-.45,-1.),i=(0.,.9,-.5),r=.016,e=(.8,-.9,.4),at=(0,.004,.040)),aim=((.15,1.20,-.22),(0,3,0)),low=((.16,1.08,-.22),(-28,30,0))),
 "radio":dict(make=handset,right=dict(f=(-.2,.45,-1.),i=(0.,1.,.3),r=.020,e=(.9,-1.,-.2),at=(0,-.01,0)),left=None,aim=((.128,1.625,-.035),(0,-62,8)),low=((.27,.90,-.06),(-20,0,0)),run=((.24,1.16,-.26),(40,0,0)),stand="easy"),
 "kit":dict(make=case,right=dict(f=(0.,-1.,-.12),i=(0.,0.,-1.),r=.012,e=(.3,-.3,1.),at=(0,0,0)),left=None,aim=((.315,.815,-.03),(0,0,0)),low=((.315,.815,-.03),(0,0,0)),run=((.33,.86,-.06),(0,4,0)),stand="easy"),
 "glasses":dict(make=binoculars,left=dict(f=(.35,.55,-.75),i=(.5,.6,.5),r=.026,e=(-.9,-1.,-.3),at=(-.036,0,-.02)),right=dict(f=(-.35,.55,-.75),i=(-.5,.6,.5),r=.026,e=(.9,-1.,-.3),at=(.036,0,-.02)),aim=((0.,1.668,-.215),(0,0,0)),low=((0.,1.25,-.27),(-20,0,0)),run=((0.,1.22,-.28),(-20,0,0)),stand="easy"),
 "basket":dict(make=basket,left=dict(f=(.45,-.35,-.9),i=(.1,1.,-.2),r=.010,e=(-1.,-.4,.5),at=(-.188,-.02,0.)),right=dict(f=(-.45,-.35,-.9),i=(-.1,1.,-.2),r=.010,e=(1.,-.4,.5),at=(.188,-.02,0.)),aim=((0.,1.06,-.33),(0,0,0)),low=((0.,1.05,-.33),(0,0,0)),run=((0.,1.10,-.33),(0,0,0)),stand="easy"),
 "rod":dict(make=rod,left=dict(f=(.75,.25,-.6),i=(-.3,.1,-.9),r=.013,e=(-.6,-1.,.1),at=(0,.005,-.11)),right=dict(f=(-.85,-.15,-.5),i=(.1,.1,-1.),r=.014,e=(.9,-.8,.5),at=(0,-.0,.06)),aim=((.13,1.02,-.25),(6,10,0)),low=((.13,.98,-.25),(-2,10,0)),stand="easy"),
 "hoe":dict(make=hoe,left=dict(f=(.9,0.,-.35),i=(0.,1.,0.),r=.013,e=(-.9,-.7,.3),at=(0,-.10,0)),right=dict(f=(-.9,0.,-.35),i=(0.,1.,0.),r=.013,e=(.9,-.7,.3),at=(0,.28,0)),aim=((.04,1.02,-.34),(-26,0,-8)),low=((.04,1.00,-.33),(-18,0,-8)),run=((.10,1.05,-.30),(-60,30,-20)),stand="easy"),
}
LOW=((.145,1.16,-.235),(-34,40,0));RUNNING=((.145,1.14,-.225),(28,56,0))

class Holder:
    """Poses one person with what they hold."""
    def __init__(self,rig,kind,tall,tip=None,butt=None):
        self.rig=rig;self.kind=kind;self.k=tall/1.78;self.tool=TOOLS.get(kind);self.tip=tip;self.butt=butt
    def scaled(self,at): return np.asarray(at,float)*self.k
    def frame(self,p,spec,free=1.):
        """A place given for somebody who stands straight, carried along by the chest."""
        at,(pitch,yaw,roll)=spec;j=self.rig.j;C=p.R["chest"];R=turn(pitch,yaw,roll);o=self.scaled(at)-j["chest"];D=part_turn(C,free);return p.p["chest"]+D@o,D@R
    def aim(self,p):
        """At the shoulder, along negative Z whatever the chest does."""
        kind=self.tool["aim"]
        if kind in ("shoulder","top"):
            j=self.rig.j;C=p.R["chest"];pocket=j["upperarm_r"]*[.66,1,1]+np.array([0.,.030,-.100] if kind=="shoulder" else [.018,.105,-.02])*self.k
            q=p.p["chest"]+C@(pocket-j["chest"]);R=np.eye(3);return q-R@np.asarray(self.butt),R
        return self.frame(p,kind,.35)
    def hands(self,p,T,only=None):
        o,R=T;p.p["tool"]=o;p.R["tool"]=R
        for s,name in (("_r","right"),("_l","left")):
            g=self.tool[name]
            if g is None or (only and name!=only): continue
            f=R@unit(g["f"]);i=R@unit(g["i"]);k=1. if s=="_r" else -1.;i=unit(i-f*i.dot(f));palm=-k*np.cross(f,i)
            at=o+R@np.asarray(g["at"],float)-palm*(g["r"]+.010);p.grip(s,at,f,i,np.array(g["e"],float),.4)
    def rest(self,p):
        if "tool" not in p.R: p.p["tool"]=np.array([0.,.9*self.k,0.]);p.R["tool"]=np.eye(3)
    def loose(self,p,t,amount=1.,run=False,sides=("_l","_r")):
        for s in sides:
            k=-1. if s=="_l" else 1.;c=np.cos(2*np.pi*t)
            if run: p.swing(s,-2+38*k*c,86+10*k*c,12,inward=22)
            else: p.swing(s,4+20*k*c*amount,(16+10*k*c)*amount+8,8)
    # ---- The set that everybody has ----
    def easy(self,sway=0.,hip=False):
        p=stand(self.rig,lean=1.5,blade=3*sway,sink=1.,tilt=2*sway,wide=3.2,stagger=3*sway)
        for s in ("_l","_r"): p.swing(s,4+(2*sway if s=="_l" else -2*sway),17,9)
        return p
    def idle(self,ready):
        if not self.tool: p=self.easy(1. if ready else -1.)
        else:
            calm=self.tool.get("stand")=="easy";aimed=ready and self.tool["aim"] in ("shoulder","top")
            if calm: p=stand(self.rig,lean=3,sink=2,head=2 if self.kind!="hoe" else 16)
            elif aimed: p=stand(self.rig,lean=5,blade=-34,sink=10,head=8 if self.kind!="launcher" else 2,tilt=-9 if self.kind!="launcher" else 0,stagger=12,wide=5)
            elif ready: p=stand(self.rig,lean=7,blade=-16,sink=13,head=-2,stagger=13,wide=6)
            else: p=stand(self.rig,lean=3,blade=-8,sink=3,head=3,stagger=4,wide=4)
            if self.tool["left"] is None: p.swing("_l",5,18,9)
            T=self.aim(p) if ready else self.frame(p,self.tool.get("low",LOW));self.hands(p,T)
        self.rest(p);return p
    def walk(self,ready):
        def arms(p,t):
            if not self.tool: self.loose(p,t);self.rest(p);return
            if self.tool["left"] is None: self.loose(p,t,.8,sides=("_l",))
            T=self.aim(p) if ready else self.frame(p,self.tool.get("low",LOW),.9);o,R=T;self.hands(p,(o+np.array([0,.006*np.sin(4*np.pi*t),0]),R))
        aimed=ready and self.tool and self.tool["aim"] in ("shoulder","top")
        return gait(self.rig,"walk",WALK,arms,blade=-30 if aimed else 0.,head=8 if aimed else 2,tilt=-8 if aimed and self.kind!="launcher" else 0.,lean=6 if aimed else None,calm=.4 if aimed else 1.)
    def run(self):
        def arms(p,t):
            if not self.tool: self.loose(p,t,1.,True);self.rest(p);return
            if self.tool["left"] is None: self.loose(p,t,1.,True,("_l",))
            o,R=self.frame(p,self.tool.get("run",RUNNING),1.);b=np.sin(4*np.pi*t);s=np.sin(2*np.pi*t);self.hands(p,(o+np.array([.012*s,.014*b,0]),ry(5*s)@R))
        return gait(self.rig,"run",RUN,arms,calm=.7 if self.tool and self.tool["left"] else 1.)
    def fall(self,kind,sample):
        """Goes down and lets go of everything."""
        first=self.idle(False);armed=self.tool is not None and self.kind not in ("kit","basket","hoe","rod");o0,R0=first.p["tool"],first.R["tool"]
        L=(38,70,14) if armed else (6,18,9);rest=({"_l":(-7,10,66),"_r":(-5,42,34)},{"_l":(6,14,122),"_r":(2,10,38)})[kind]
        def limp(p,k,t,start):
            g=smooth(.05,.62,t)
            for s in ("_l","_r"): a=np.array(L)*(1-g)+np.array(rest[s])*g;fling=np.sin(np.pi*np.clip(t*1.5,0,1))*16;p.swing(s,a[0]+fling,a[1],a[2],inward=10*(1-g))
            q=smooth(.05,.70,t);end=np.array([.52,.035,-.30 if kind==0 else -.95])*[1,1,1];o=o0*(1-q)+end*q;o[1]=max(.035,o0[1]*(1-q**1.6));p.p["tool"]=o-np.array([0,0,0]);p.R["tool"]=R0 if q<.02 else part_turn(ry(50)@rz(88)@R0.T,q)@R0
        out=fall(self.rig,kind,sample,limp,first)
        for i,p in enumerate(out):              # Its height does not depend on how the body lies.
            q=smooth(.05,.70,i/(FALL-1.));p.p["tool"][1]=max(.035,o0[1]*(1-q**1.6))
        return out
    # ---- Special acts: lists of poses, and whether they go round ----
    def wave(self):
        out=[]
        for i in range(24):
            t=i/24.;p=self.easy(np.sin(2*np.pi*t)*.6);a=np.sin(4*np.pi*t);c=p.p["chest"];k=self.k
            if self.tool: self.hands(p,self.frame(p,self.tool.get("low",LOW)),"left")      # The other hand keeps what they carry.
            p.reach("_r",c+np.array([.36+.10*a,.62,-.10])*k,np.array([1.,-.35,.1]),None,1.)
            from motion import frame as F
            p.R["hand_r"]=F([.12*a+.05,1.,-.10],[-1.,0.,.1])@self.rig.hand["_r"].T;self.rest(p);out.append(p)
        return out,True
    def dig(self):
        """Lifts the hoe, strikes, and draws it back."""
        out=[]
        for i in range(36):
            t=i/36.;up=smooth(0,.38,t)*(1-smooth(.44,.58,t));pull=smooth(.60,.78,t)*(1-smooth(.86,1.,t));down=smooth(.44,.58,t)*(1-smooth(.80,1.,t))
            p=stand(self.rig,lean=9+16*down-4*up,sink=6+7*down,head=18-10*up,stagger=12,wide=6,blade=-10)
            o=np.array([.05,1.00+.34*up-.06*down,-.36-.06*down+.10*pull]);R=turn(-22+74*up-8*down+8*pull,0,-10);k=self.k;self.hands(p,(o*k,R));out.append(p)
        return out,True
    def steer(self):
        """Stands at the wheel of a boat."""
        p=stand(self.rig,lean=4,sink=5,wide=6,stagger=3);k=self.k
        for s,x in (("_l",-1.),("_r",1.)): p.grip(s,np.array([x*.155,1.10,-.345])*k,np.array([-x*.25,.25,-1.]),np.array([-x*.55,1.,.2]),np.array([x*.8,-1.,.1]))
        self.rest(p);return [p],False
    def seated(self,hip,knee,foot,lean=0.,apart=.10,head=0.,turned=(0,0),pelvis=0.):
        """hip: height of the seat. Returns a pose with the soles on the floor at y 0 under the knees."""
        p=Pose(self.rig);p.root=np.array([0,hip+.085*self.k,0.]);p.trunk(rx(-lean*.5+pelvis),rx(-lean),rx(-lean*1.1),rx(-lean*.6-head*.5),rx(-head));return p
    def sit_legs(self,p,feet,out=(8,8)):
        """Puts both soles at these places, knees up and forward."""
        j=self.rig.j
        for n,s in enumerate(("_l","_r")):
            hip=p.p["thigh"+s];ankle=np.asarray(feet[n],float)+[0,j["foot"+s][1],0];a=np.linalg.norm(j["calf"+s]-j["thigh"+s]);b=np.linalg.norm(j["foot"+s]-j["calf"+s]);d=ankle-hip;n_=np.linalg.norm(d)
            if n_>(a+b)*.998: d*=(a+b)*.998/n_;n_=(a+b)*.998
            x=unit(d);k=-1. if s=="_l" else 1.;h=np.array([k*.12,.55,-1.]);h=unit(h-x*x.dot(h));t=(a*a-b*b+n_*n_)/(2*n_);knee=hip+x*t+h*np.sqrt(max(0,a*a-t*t))
            from motion import arc
            p.R["thigh"+s]=arc(j["calf"+s]-j["thigh"+s],knee-hip);p.R["calf"+s]=arc(j["foot"+s]-j["calf"+s],hip+d-knee);rest=j["ball"+s]-j["foot"+s];straight=ry(np.degrees(np.arctan2(rest[0],-rest[2])));p.R["foot"+s]=p.R["ball"+s]=ry(-k*out[n])@straight;p.place("calf"+s,"foot"+s,"ball"+s)
    def bench(self,ready):
        """On a seat .46 high, feet on the floor, the weapon across the lap or at the shoulder."""
        k=self.k;p=Pose(self.rig);p.root=np.array([0,.46*k+.10*k,0.]);lean=10 if ready else 4;b=-20 if ready else 0
        p.trunk(rx(-3),ry(b*.5)@rx(-lean*.6),ry(b)@rx(-lean),ry(b*.4)@rx(-lean-3),rz(-8 if ready else 0)@rx(-8 if ready else 2));self.sit_legs(p,[np.array([-.13,0,-.47])*k,np.array([.14,0,-.45])*k])
        if self.tool: self.hands(p,self.aim(p) if ready else self.frame(p,((.10,1.10,-.25),(38,58,0))))
        else:
            for s,x in (("_l",-1.),("_r",1.)): q=p.p["calf"+s]+np.array([-x*.01,.075,.06])*k;p.grip(s,q,np.array([-x*.15,-.25,-1.]),np.array([-x*1.,.1,0.]),np.array([x*1.,-.3,.5]))
        self.rest(p);return [p],False
    def kneel(self):
        """Behind a mounted gun: hands on its grips at 1.0 up and .42 ahead."""
        k=self.k;p=Pose(self.rig);p.root=np.array([0,.56*k,.05*k]);p.trunk(rx(-6),rx(-10),rx(-13),rx(-8),rx(-4));j=self.rig.j;p.leg("_l",82,92,0,0,out=6,wide=4,foot=0);p.leg("_r",8,98,-50,45,out=4,wide=5)
        self.grips(p);self.rest(p);return [p],False
    def surrender(self):
        """On both knees with the hands behind the head, the weapon on the ground."""
        out=[]
        for i in range(12):
            a=2*np.pi*i/12;k=self.k;p=Pose(self.rig);p.root=np.array([0,.56*k,.02*k]);p.trunk(rx(2),rx(-3+.8*np.sin(a)),rx(-5+1.4*np.sin(a)),rx(-9),ry(5*np.sin(a))@rx(-17))
            for s,x in (("_l",-1.),("_r",1.)): p.leg(s,7,98,-50,45,out=5,wide=5);p.grip(s,p.p["head"]+p.R["head"]@(np.array([x*.045,.075,.118])*k),np.array([-x,.10,.02]),np.array([0.,-1.,-.1]),np.array([x*1.,.15,-.25]),1.)
            p.p["tool"]=np.array([.46,.035,-.42])*k;p.R["tool"]=ry(35)@rz(88);out.append(p)
        return out,True
    def grips(self,p,at=(.105,1.03,-.44)):
        for s,x in (("_l",-1.),("_r",1.)): p.grip(s,np.array(at)*[x,1,1]*self.k,np.array([-x*.10,-.05,-1.]),np.array([-x*.12,1.,-.1]),np.array([x*.9,-.8,.3]))
    def gunner(self):
        """Stands at a mounted gun with the same reach."""
        p=stand(self.rig,lean=7,sink=8,wide=6,stagger=8);self.grips(p,(.105,1.20,-.40));self.rest(p);return [p],False
    def pilot(self):
        """In a seat .30 high: the right hand on the stick, the left on the lever, feet on the pedals."""
        out=[]
        for i in range(12):
            a=2*np.pi*i/12;k=self.k;p=Pose(self.rig);p.root=np.array([0,.40*k,0.]);p.trunk(rx(14),rx(7),rx(2)@rz(.6*np.sin(a)),ry(5*np.sin(a))@rx(-2),ry(14*np.sin(a))@rx(-5+3*np.cos(a)))
            self.sit_legs(p,[np.array([-.13,.10,-.72])*k,np.array([.13,.10,-.72])*k],(4,4))
            p.grip("_r",np.array([.02+.012*np.sin(a),.58,-.34+.010*np.cos(a)])*k,np.array([-.55,-.15,-1.]),np.array([-.1,1.,-.2]),np.array([.8,-.8,.5]));p.grip("_l",np.array([-.27,.47+.008*np.cos(a),-.22])*k,np.array([.15,-.25,-1.]),np.array([.5,.8,.1]),np.array([-.7,-.6,.9]));self.rest(p);out.append(p)
        return out,True
    def drive(self):
        """In the seat of a car, both hands on the wheel."""
        k=self.k;p=Pose(self.rig);p.root=np.array([0,.34*k,0.]);p.trunk(rx(12),rx(6),rx(1),rx(-2),rx(-4));self.sit_legs(p,[np.array([-.12,.06,-.66])*k,np.array([.12,.06,-.68])*k],(6,6))
        for s,x in (("_l",-1.),("_r",1.)): p.grip(s,np.array([x*.155,.72,-.40])*k,np.array([-x*.25,.35,-1.]),np.array([-x*.5,1.,.3]),np.array([x*.8,-.8,.2]))
        self.rest(p);return [p],False
    def ride(self,seat,grips,pegs,lean):
        """Astride a bike. All places are measured from the seat, in the size of the game."""
        from figures import SIZE
        k=self.k;p=Pose(self.rig);p.root=np.array([0,.10*k,0.]);p.trunk(rx(-lean*35),rx(-lean*52),rx(-lean*60),rx(-lean*30),rx(6))
        seat=np.asarray(seat,float);q=[(np.asarray(pegs)*[x,1,1]-seat)/SIZE for x in (-1,1)];self.sit_legs(p,q,(4,4))
        for s,x in (("_l",-1.),("_r",1.)): p.grip(s,(np.asarray(grips)*[x,1,1]-seat)/SIZE,np.array([-x*.15,-.10,-1.]),np.array([-x*1.,.10,0.]),np.array([x*1.,-.5,.3]))
        self.rest(p);return [p],False
