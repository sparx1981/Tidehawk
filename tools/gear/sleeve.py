# Drops a loose tube of cloth over the pilot's arm and lets it settle into folds. Takes about four minutes.
#   python tools/gear/sleeve.py path/to/mpfb2/src/mpfb/data path/to/handcraft/library tools/gear/sleeve.npz
import os,sys
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
import bpy
import numpy as np
import body

data,motions,out=sys.argv[1:4]
a=body.arm(data,os.path.join(motions,"bindings.json"))
w=a['weights'].sum(1); P=a['spots']
bpy.ops.wm.read_factory_settings(use_empty=True)
sc=bpy.context.scene
fs=[f for f in a['faces'] if all(w[i]>.3 for i in f)]
m=bpy.data.meshes.new('arm'); m.from_pydata(P.tolist(),[],fs); arm=bpy.data.objects.new('arm',m); sc.collection.objects.link(arm)
# Centre line and radius of the arm.
path=[a['at']['upperarm'],a['at']['lowerarm'],a['at']['hand']]
L1=np.linalg.norm(path[1]-path[0]);L2=np.linalg.norm(path[2]-path[1]);T=L1+L2
def line(s):
    # Rounded at the elbow.
    def raw(s): return path[0]+(path[1]-path[0])*s/L1 if s<L1 else path[1]+(path[2]-path[1])*(s-L1)/L2
    return sum(raw(np.clip(s+d,-.02,T)) for d in np.linspace(-.03,.03,7))/7
used=sorted({i for f in fs for i in f}); Q=P[used]
S=np.linspace(.02,T-.03,60); C=np.array([line(s) for s in S])
near=np.argmin(((Q[:,None]-C[None])**2).sum(-1),1)
def span(s):
    c=line(s); t=body.unit(line(s+.01)-line(s-.01)); d=Q-c; h=d@t; near=(abs(h)<.012)&(np.linalg.norm(d,axis=1)<.085); d=d[near]-np.outer(h[near],t); return np.linalg.norm(d,axis=1).max()
ROWS,COLS=180,92
V=[]
ease=lambda k:.005+.013*np.sin(np.pi*np.clip(k,0,1))**.7
for r in range(ROWS):
    k=r/(ROWS-1); s=.03+k*(T-.055); c=line(s); t=body.unit(line(s+.01)-line(s-.01))
    y=body.unit(np.array([0,0,1.])-t*t[2]); z=np.cross(t,y)
    R=max(span(min(s,T-.035)),.028)+ease(k)
    for j in range(COLS):
        q=2*np.pi*j/COLS; V.append(c+R*(np.cos(q)*y+np.sin(q)*z))
F=[(r*COLS+j,r*COLS+(j+1)%COLS,(r+1)*COLS+(j+1)%COLS,(r+1)*COLS+j) for r in range(ROWS-1) for j in range(COLS)]
m=bpy.data.meshes.new('sleeve'); m.from_pydata([tuple(v) for v in V],[],F); cloth=bpy.data.objects.new('sleeve',m); sc.collection.objects.link(cloth)
g=cloth.vertex_groups.new(name='pin')
g.add([j for j in range(COLS*2)]+[(ROWS-1-r)*COLS+j for r in range(6) for j in range(COLS)],1.,'REPLACE')
arm.modifiers.new('hit','COLLISION'); arm.collision.thickness_outer=.0025; arm.collision.cloth_friction=12
mod=cloth.modifiers.new('cloth','CLOTH'); st=mod.settings
st.quality=8; st.mass=.18; st.tension_stiffness=18; st.compression_stiffness=18; st.shear_stiffness=6; st.bending_stiffness=1.2; st.air_damping=2
st.vertex_group_mass='pin'; st.shrink_min=-.10   # Longer than the arm, so that it bunches up.
mod.collision_settings.collision_quality=3; mod.collision_settings.distance_min=.002
mod.collision_settings.use_self_collision=True; mod.collision_settings.self_distance_min=.0016
sc.gravity=(1.5,0,-4.)
sc.frame_start=1; sc.frame_end=70; mod.point_cache.frame_end=70
for f in range(1,71):
    sc.frame_set(f)
dg=bpy.context.evaluated_depsgraph_get(); e=cloth.evaluated_get(dg).to_mesh()
R=np.array([v.co[:] for v in e.vertices]).reshape(ROWS,COLS,3); np.savez_compressed(out,cloth=R.astype(np.float32))
