# The pilot's left arm, cut out of the MakeHuman base body (CC0, makehumancommunity/mpfb2).
# The hand lies at the origin: X runs to the fingertips, Y to the thumb, Z to the palm.
# The right arm is the same arm with Z turned around.
import gzip,json,os
import numpy as np

FINGERS=["index","middle","ring","pinky","thumb"]
BONES=["upperarm","lowerarm","hand"]+[f"{f}_0{i}" for f in FINGERS for i in (1,2,3)]
PARENT={"upperarm":None,"lowerarm":"upperarm","hand":"lowerarm"}
for f in FINGERS: PARENT.update({f+"_01":"hand",f+"_02":f+"_01",f+"_03":f+"_02"})
# A grown man of average build, with slightly larger hands and stronger forearms.
SHAPE={"macrodetails/universal-male-young-averagemuscle-averageweight":1.,"macrodetails/caucasian-male-young":.34,"macrodetails/african-male-young":.33,
 "macrodetails/asian-male-young":.33,"hands/l-hand-scale-incr":.25,"hands/l-hand-fingers-diameter-incr":.25,"arms/l-lowerarm-muscle-incr":.35}

# The base body has thin wrists. How much wider (Y) and deeper (Z) they get, at points along the arm.
WRIST=[(-.27,1.,1.),(-.15,1.07,1.05),(-.06,1.17,1.08),(-.012,1.21,1.15),(.014,1.12,1.10),(.050,1.,1.)]

def thicken(spots,mid=(0.,0.)):
    """The same change for skin, glove and sleeve, so that they stay around each other."""
    x=spots[...,0]
    at=np.array([w[0] for w in WRIST])
    i=np.clip(np.searchsorted(at,x)-1,0,len(at)-2)
    t=np.clip((x-at[i])/(at[i+1]-at[i]),0.,1.);t=t*t*(3-2*t)
    out=spots.copy()
    for k in (1,2):
        v=np.array([w[k] for w in WRIST])
        out[...,k]=mid[k-1]+(spots[...,k]-mid[k-1])*(v[i]*(1-t)+v[i+1]*t)
    return out

def unit(v): return v/np.linalg.norm(v,axis=-1,keepdims=True)

def read(data):
    spots=[];faces=[];uvs=[];corners=[];group="";cubes={}
    for line in open(os.path.join(data,"3dobjs/base.obj")):
        p=line.split()
        if not p: continue
        if p[0]=="v": spots.append([float(x) for x in p[1:4]])
        elif p[0]=="vt": uvs.append([float(x) for x in p[1:3]])
        elif p[0]=="g": group=p[1]
        elif p[0]=="f":
            ring=[int(x.split("/")[0])-1 for x in p[1:]]
            if group=="body":
                faces.append(ring)
                corners.append([int(x.split("/")[1])-1 for x in p[1:]])
            elif group.startswith("joint-"): cubes.setdefault(group,set()).update(ring)
    spots=np.array(spots)
    for name,share in SHAPE.items():
        with gzip.open(os.path.join(data,"targets",name+".target.gz"),"rt") as f:
            for line in f:
                p=line.split()
                if len(p)==4 and p[0][0]!="#": spots[int(p[0])]+=share*np.array([float(x) for x in p[1:]])
    return spots*.1,faces,np.array(uvs),corners,cubes        # Decimetres to metres.

def arm(data,bindings):
    spots,faces,uvs,corners,cubes=read(data)
    rig=json.load(open(os.path.join(data,"rigs/standard/rig.game_engine.json")))
    weights=json.load(open(os.path.join(data,"rigs/standard/weights.game_engine.json")))["weights"]
    def joint(end): return spots[sorted(cubes[end["cube_name"]])].mean(0)
    head={b:joint(rig[b+"_l"]["head"]) for b in BONES}
    tail={b:joint(rig[b+"_l"]["tail"]) for b in BONES}
    # The frame of the hand: along the middle finger's knuckle, across the knuckles.
    x=unit(head["middle_01"]-head["hand"])
    across=head["index_01"]-head["pinky_01"]
    y=unit(across-x*across.dot(x))
    frame=np.stack([x,y,np.cross(x,y)],1)
    turn=lambda p:(p-head["hand"])@frame
    spots=turn(spots)
    bind={b["joint"][:-2]:b for b in json.load(open(bindings))["bones"]["l"]}
    basis={}
    at={b:turn(head[b]) for b in BONES}
    end={b:turn(tail[b]) for b in BONES}
    for b in BONES:
        if b=="hand": basis[b]=np.eye(3); continue
        along=unit(end[b]-at[b])
        side=np.array([0.,1.,0.])
        if b.startswith("thumb"):
            # Turn the thumb the way the motion library does.
            m=np.eye(3)
            chain=[b]
            while PARENT[chain[-1]]!="hand": chain.append(PARENT[chain[-1]])
            for c in reversed(chain): m=m@matrix(bind[c]["bindRotation"])
            side=m[:,1]
        side=unit(side-along*side.dot(along))
        basis[b]=np.stack([along,side,np.cross(along,side)],1)
    count=len(spots)
    table=np.zeros((count,len(BONES)))
    for i,b in enumerate(BONES):
        for v,w in weights[b+"_l"]: table[v,i]=w
    ring=(table.sum(1)>.5)&(abs(spots[:,0]+.012)<.012)
    mid=spots[ring].mean(0)[1:]
    mine=table.sum(1)>.5
    spots[mine]=thicken(spots[mine],mid)
    return {"mid":mid,"spots":spots,"faces":faces,"uvs":uvs,"corners":corners,"weights":table,"at":at,"end":end,"basis":basis,"total":total(weights,count)}

def total(weights,count):
    sums=np.zeros(count)
    for rows in weights.values():
        for v,w in rows: sums[v]+=w
    return sums

def matrix(q):
    x,y,z,w=q
    return np.array([[1-2*(y*y+z*z),2*(x*y-z*w),2*(x*z+y*w)],[2*(x*y+z*w),1-2*(x*x+z*z),2*(y*z-x*w)],[2*(x*z-y*w),2*(y*z+x*w),1-2*(x*x+y*y)]])

def quaternion(m):
    w=np.sqrt(max(0.,1+m[0,0]+m[1,1]+m[2,2]))/2
    if w>1e-4: return np.array([(m[2,1]-m[1,2])/(4*w),(m[0,2]-m[2,0])/(4*w),(m[1,0]-m[0,1])/(4*w),w])
    i=int(np.argmax(np.diag(m)));j,k=(i+1)%3,(i+2)%3
    s=2*np.sqrt(max(1e-12,1+m[i,i]-m[j,j]-m[k,k]))
    q=np.zeros(4);q[i]=s/4;q[j]=(m[j,i]+m[i,j])/s;q[k]=(m[k,i]+m[i,k])/s;q[3]=(m[k,j]-m[j,k])/s
    return q
