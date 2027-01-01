# Every hold in the game: which hand, where it goes, and what the fingers close on.
import math,os,sys
import numpy as np
import hold
from hold import *

WEB=(.072,.036,.012,1.);PALM=(.078,-.004,.0235,1.);HEEL=(.070,-.034,.0235,.5)

def flat(hand): return {b:hand.bind[b] for b in hand.order[1:]}

def handgrip(hand,thing,only,spot,x,y,trigger,anchor=(.078,-.004,.046),opposed="Handle_l",lay=0.,pads=(WEB,PALM,HEEL),loose=(.034,.006,.030)):
    """A right hand on a grip, worked out as a left hand in the mirror, one finger on the trigger."""
    trigger=np.array(trigger)
    root=seat(hand,frame(x,y,spot,anchor),flat(hand),thing,pads,trigger,loose)
    pose=close(hand,root,near(thing,*only),["middle","ring","pinky"],flat(hand),(.2,.2,.1))
    pose=point(hand,root,thing,pose,trigger)
    return root,thumb(hand,root,thing,pose,hand.motions.at(opposed,.5),lay)

def wrap(hand,thing,spot,x,y,anchor=(.080,-.004,.046),opposed="Rail_l",start=(.1,.2,.1),spread=.25,fingers=FINGERS,give=.0012,lay=0.,pads=(PALM,(.095,.012,.022,.6),HEEL),loose=(.022,.010,.022),turn=.22):
    """A left hand closed around something."""
    root=seat(hand,frame(x,y,spot,anchor),flat(hand),thing,pads,loose=loose,turn=turn)
    pose=close(hand,root,thing,fingers,flat(hand),start,spread,give)
    return root,thumb(hand,root,thing,pose,hand.motions.at(opposed,.5),lay)

def pinch(hand,thing,spot,x,y,name="Pinch_l"):
    """Fingertips and thumb closed on something small."""
    goal=hand.motions.at(name,.5)
    pose={b:body.matrix(unit(goal[b])) for b in hand.order[1:]}
    f=hand.place(np.eye(4),pose)
    tip=lambda n,z:(f[n]@np.array([hand.long[n]*.6,0,z,1.]))[:3]
    middle=(tip("thumb_03",.008)+(tip("index_03",.008)+tip("middle_03",.008))*.5)*.5
    return frame(x,y,spot,middle),pose

def rifle(hand,parts):
    all_=solid(parts,["body","trigger"],True)
    yield "grip","r",*handgrip(hand,all_,((-1,-.2,.0525),(1,-.050,.125)),(0.,-.089,.079),(-.26,.06,-.96),(0.,.97,-.22),(.001,-.0530,.0165))
    yield "fore","l",*wrap(hand,solid(parts,["body"]),(0.,-.001,-.232),(.74,.10,-.66),(-.66,0.,-.74))
    yield "mag","l",*wrap(hand,solid(parts,["mag","body"]),(0.,-.130,-.070),(-.12,.05,-.99),(0.,.96,.05))

def pistol(hand,parts):
    all_=solid(parts,["body","trigger","mag","slide"],True)
    root,pose=handgrip(hand,all_,((-1,-.2,.0190),(1,-.032,.10)),(0.,-.066,.048),(-.22,.04,-.97),(0.,.98,-.18),(.001,-.0375,-.0092),loose=(.014,.004,.014))
    yield "grip","r",root,pose
    # The left hand closes over the fingers of the right.
    r,p=mirrored(root,pose)
    other=hand.skin(hand.place(root,pose))@ACROSS
    tris=[t for f in hand.faces for t in ((f[0],f[1],f[2]),)+(((f[0],f[2],f[3]),) if len(f)>3 else ())]
    both=solid(parts,["body","trigger","mag"]).join(other,np.array(tris)[:,::-1])
    yield "fore","l",*wrap(hand,both,(-.004,-.072,.024),(.34,-.30,-.89),(.10,.95,-.28),anchor=(.082,.004,.050),opposed="Rest_l",start=(.3,.4,.2))
    yield "mag","l",*wrap(hand,solid(parts,["mag"]),(0.,-.116,.062),(.30,.10,-.95),(0.,.96,.10),opposed="Handle_l")

def shotgun(hand,parts):
    all_=solid(parts,["body","trigger"],True)
    yield "grip","r",*handgrip(hand,all_,((-1,-.2,.0640),(1,.03,.190)),(0.,-.053,.138),(-.22,-.16,-.96),(0.,.97,-.20),(.001,-.0560,.0160))
    yield "fore","l",*wrap(hand,solid(parts,["pump","body"]),(0.,-.024,-.325),(.76,.10,-.64),(-.64,0.,-.76))
    yield "shell","l",*pinch(hand,None,(0.,0.,.004),(.55,.45,-.70),(-.75,.55,-.2))

def longshot(hand,parts):
    all_=solid(parts,["body","trigger"],True)
    yield "grip","r",*handgrip(hand,all_,((-1,-.2,.0625),(1,-.050,.130)),(0.,-.091,.089),(-.26,.06,-.96),(0.,.97,-.20),(.001,-.0550,.0245))
    yield "fore","l",*wrap(hand,solid(parts,["body"]),(0.,-.016,-.235),(.76,.10,-.64),(-.64,0.,-.76))
    yield "mag","l",*wrap(hand,solid(parts,["mag","body"]),(0.,-.098,-.058),(-.12,.05,-.99),(0.,.96,.05),opposed="Handle_l")
    # Bolt: the knob lies in the curled fingers of the right hand, palm inwards.
    knob=solid(parts,["bolt"],True)
    yield "bolt","r",*pinch(hand,None,(-.0520,-.0200,.1160),(.30,.25,-.92),(.35,.88,.32),"Dial_l")

ALL={"rifle":rifle,"pistol":pistol,"shotgun":shotgun,"longshot":longshot}

def solve(data,library,guns_folder,names=None):
    hand=Hand(data,library);out={}
    for name in names or ALL:
        parts=gun(os.path.join(guns_folder,name+".glb"),("glass",))
        out[name]={}
        for what,side,root,pose in ALL[name](hand,parts):
            out[name][what]=(side,root,pose)
            print(name,what,getattr(hand,"angles",{}),"thumb",getattr(hand,"thumb_way",None),"seat",getattr(hand,"seat",None),flush=True)
            hand.angles={}
    return hand,out

def write(path,hand,found):
    """The holds as a script the game can load."""
    bones=hand.order[1:]
    def row(numbers): return ",".join(("%.4f"%n).rstrip("0").rstrip(".") if abs(n)>.00005 else "0" for n in numbers)
    def line(side,root,pose):
        if side=="r": root,pose=mirrored(root,pose)
        return "["+row([*root[:3,3],*body.quaternion(root[:3,:3])])+",\n  "+row(x for b in bones for x in body.quaternion(pose.get(b,hand.bind[b] if side=="l" else MIRROR@hand.bind[b]@MIRROR)))+"]"
    rest=hand.motions.at("Rest_l",0.);rest={b:body.matrix(unit(rest[b])) for b in bones}
    with open(path,"w") as f:
        f.write("# Made by tools/gear/make.py. Where each hand goes on each gun: place, turn, then the turn of every finger joint.\n")
        f.write("const FINGERS="+str(bones).replace("'",'"')+"\n")
        f.write("const ALL={\n")
        for name,holds in found.items():
            f.write(f' "{name}":{{\n')
            for what,(side,root,pose) in holds.items(): f.write(f'  "{what}":{line(side,root,pose)},\n')
            f.write(" },\n")
        f.write("}\n")
        for side in "lr": f.write(f"const REST_{side.upper()}={line(side,np.eye(4),rest)}\n")
