# Writes a small binary glTF file: meshes, a tree of nodes and, for the arms, a skin.
import json,struct
import numpy as np

class Glb:
    def __init__(self):
        self.data=bytearray();self.views=[];self.reads=[];self.meshes=[];self.nodes=[];self.skins=[];self.roots=[]
    def read(self,array,kind,target=None,bounds=False):
        array=np.ascontiguousarray(array)
        while len(self.data)%4: self.data.append(0)
        view={"buffer":0,"byteOffset":len(self.data),"byteLength":array.nbytes}
        if target: view["target"]=target
        self.data+=array.tobytes()
        self.views.append(view)
        code={"float32":5126,"uint32":5125,"uint16":5123,"uint8":5121}[array.dtype.name]
        entry={"bufferView":len(self.views)-1,"componentType":code,"count":len(array),"type":kind}
        if bounds: entry["min"]=array.min(0).tolist();entry["max"]=array.max(0).tolist()
        self.reads.append(entry)
        return len(self.reads)-1
    def mesh(self,name,spots,normals,uvs,index,joints=None,weights=None,colors=None):
        f=np.float32
        parts={"POSITION":self.read(spots.astype(f),"VEC3",34962,True),"NORMAL":self.read(normals.astype(f),"VEC3",34962),"TEXCOORD_0":self.read(uvs.astype(f),"VEC2",34962)}
        if colors is not None:
            parts["COLOR_0"]=self.read((colors if colors.shape[1]==4 else np.concatenate([colors,np.ones((len(colors),1))],1)).astype(f),"VEC4",34962)
        if joints is not None:
            parts["JOINTS_0"]=self.read(joints.astype(np.uint8),"VEC4",34962)
            parts["WEIGHTS_0"]=self.read(weights.astype(f),"VEC4",34962)
        self.meshes.append({"name":name,"primitives":[{"attributes":parts,"indices":self.read(index.astype(np.uint32).reshape(-1),"SCALAR",34963)}]})
        return len(self.meshes)-1
    def node(self,name,parent=None,**more):
        self.nodes.append({"name":name,**more})
        me=len(self.nodes)-1
        if parent is None: self.roots.append(me)
        else: self.nodes[parent].setdefault("children",[]).append(me)
        return me
    def skin(self,name,joints,inverse):
        # glTF stores matrices by column.
        table=np.stack([m.T for m in inverse]).reshape(len(joints),16).astype(np.float32)
        self.skins.append({"name":name,"joints":joints,"inverseBindMatrices":self.read(table,"MAT4")})
        return len(self.skins)-1
    def save(self,path):
        while len(self.data)%4: self.data.append(0)
        top={"asset":{"version":"2.0","generator":"tools/gear"},"scene":0,"scenes":[{"nodes":self.roots}],"nodes":self.nodes,"meshes":self.meshes,"accessors":self.reads,"bufferViews":self.views,"buffers":[{"byteLength":len(self.data)}]}
        if self.skins: top["skins"]=self.skins
        text=json.dumps(top,separators=(",",":")).encode()
        text+=b" "*(-len(text)%4)
        with open(path,"wb") as f:
            f.write(struct.pack("<III",0x46546C67,2,12+8+len(text)+8+len(self.data)))
            f.write(struct.pack("<II",len(text),0x4E4F534A)+text)
            f.write(struct.pack("<II",len(self.data),0x004E4942)+bytes(self.data))

def weld(*columns):
    """Shared corners for a triangle soup. Returns the corner to keep for each new vertex, and the index."""
    table=np.concatenate([np.round(c.reshape(len(c),-1)*s).astype(np.int64) for c,s in zip(columns,(2e5,2e3,2e5))],1)
    _,first,index=np.unique(table,axis=0,return_index=True,return_inverse=True)
    return first,index.reshape(-1)
