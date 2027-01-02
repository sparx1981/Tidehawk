# One finished person: the mesh, what they hold, and a table with every moment of every movement.
import numpy as np
import motion,holds
from clay import SLOTS,bone
from motion import Rig,WALK,RUN,FALL
from holds import Holder
from figures import SIZE
import wardrobe

TOOL=SLOTS.index("tool")
# Rows of the table that everybody has. A loop repeats its first row at the end.
ROWS={"low":0,"ready":1,"walk":2,"walk_ready":2+WALK+1,"run":2+2*(WALK+1)};ROWS["back"]=ROWS["run"]+RUN+1;ROWS["front"]=ROWS["back"]+FALL;SPECIAL=ROWS["front"]+FALL
# Nobody lies on their back with a full pack.
SADDLES={}                              # Set from the game's own numbers: seat, grips, pegs, lean.

class Figure:
    def __init__(self,closet,spec):
        self.spec=spec;p=self.person=wardrobe.Person(closet,spec);self.rig=Rig(p.body);kind=spec.get("hold");tip=butt=None
        if kind: m=p.maker.frame().on(bone("tool"));tip,butt=holds.TOOLS[kind]["make"](m)
        self.holder=Holder(self.rig,kind,p.body.tall,tip,butt)
        s=closet.s;use=sorted({i for f,g in zip(s.faces,s.groups) if g=="body" for i in f})[::7];self.sample=(p.body.spots[use],p.coarse[use][:,:21]);self.tip=tip
    def matrices(self,pose):
        M=np.zeros((len(SLOTS),3,4));M[:TOOL]=pose.matrices(SIZE);M[TOOL,:,:3]=pose.R["tool"];M[TOOL,:,3]=pose.p["tool"]*SIZE;return M
    def moves(self):
        """Every pose in the order of ROWS, then this person's own acts as name: (row, frames, goes round)."""
        h=self.holder;out=[h.idle(False),h.idle(True)];a,self.stride=h.walk(False);b,_=h.walk(True);c,self.leap=h.run();out+=a+a[:1]+b+b[:1]+c+c[:1]+h.fall(1 if any(x[0]=='pack' and x[1]!='light' for x in self.spec.get('gear',())) else 0,self.sample)+h.fall(1,self.sample);self.acts={};self.holds={}         # Between the two palms.
        for name in self.spec.get("acts",()):
            kind,_,which=name.partition(":")
            if kind=="bench_ready": poses,loop=h.bench(True)
            elif kind=="bench": poses,loop=h.bench(False)
            elif kind=="ride": poses,loop=h.ride(**SADDLES[which])
            else: poses,loop={"wave":h.wave,"dig":h.dig,"steer":h.steer,"kneel":h.kneel,"gunner":h.gunner,"pilot":h.pilot,"drive":h.drive,"surrender":h.surrender}[kind]()
            p=poses[0];self.holds[name]=np.mean([p.p["hand"+s]+p.R["hand"+s]@self.rig.hand[s]@self.rig.hand["palm"+s] for s in ("_l","_r")],0)*SIZE
            self.acts[name]=(len(out),len(poses),loop);out+=poses+(poses[:1] if loop else [])
        self.poses=out;return np.stack([self.matrices(p) for p in out])
