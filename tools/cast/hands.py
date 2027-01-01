# Bends the fingers of a body before anything is put on it.
import numpy as np
from body import unit,FINGERS
from motion import about,part_turn,arc

# Bends of the three joints of each finger, and how far the thumb comes across.
SHAPES={
 "open":{"fingers":[(4,8,4)]*4,"thumb":(4,6,4),"close":.2},
 "loose":{"fingers":[(14,26,14),(18,32,18),(22,36,20),(26,38,20)],"thumb":(14,14,12),"close":.55},
 "grip":{"fingers":[(40,62,34),(48,68,38),(52,70,38),(54,70,36)],"thumb":(30,24,26),"close":.95},
 "trigger":{"fingers":[(20,44,22),(50,70,38),(54,72,38),(56,72,36)],"thumb":(30,24,26),"close":.95},
 "under":{"fingers":[(34,50,28),(38,54,30),(40,54,30),(42,54,28)],"thumb":(20,20,16),"close":.8},
 "fist":{"fingers":[(66,88,46),(70,90,48),(72,90,48),(74,90,46)],"thumb":(40,34,36),"close":1.},
}

def bend(body,side,shape):
    s=body.source;look=SHAPES[shape];k=1. if side=="_r" else -1.
    j=body.head;f=unit(j["middle_01"+side]-j["hand"+side]);across=j["pinky_01"+side]-j["index_01"+side];palm=unit(np.cross(f,across))*k
    T={}
    mid=unit(body.tail["middle_03"+side]-j["middle_01"+side])
    for n,name in enumerate(FINGERS):
        bones=[f"{name}_0{i}{side}" for i in (1,2,3)];R=np.eye(3);o=j[bones[0]].copy()
        way=unit(body.tail[bones[2]]-j[bones[0]])
        if name=="thumb":
            a,b,c=look["thumb"]
            # Across the palm first, then closing on the fingers.
            first=about(np.cross(way,unit(palm*.75+unit(across)*.65)),a);turns=[first]+[about(unit(np.cross(way,unit(palm*.35+unit(across)))),x) for x in (b,c)]
        else:
            flat=mid-palm*mid.dot(palm);own=way-palm*way.dot(palm);close=part_turn(arc(own,flat),look["close"])
            axis=unit(np.cross(close@way,palm));turns=[about(axis,look["fingers"][n-1][0])@close]+[about(unit(np.cross(way,palm)),x) for x in look["fingers"][n-1][1:]]
        for b,turn in zip(bones,turns):
            o=o if b==bones[0] else T[last][0]@j[b]+T[last][1]
            R=R@turn if b!=bones[0] else turn
            T[b]=(R,o-R@j[b]);last=b
    p=body.spots;out=p.copy();names=s.fine
    move=np.zeros_like(p)
    for b,(R,t) in T.items():
        w=s.weights[:,names.index(b)];i=w>0
        move[i]+=w[i,None]*(p[i]@R.T+t-p[i])
    body.spots=out+move
