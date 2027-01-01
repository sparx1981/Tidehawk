# The materials of the guns, layered in SubCraft: a base for each material, bare metal where edges rub,
# dust in the corners, scratches, and stamped markings.
import os
import numpy as np
from PIL import Image
from subcraft import SubCraft,noise,sieve

def solid(value): return {"value":value}
def grain(kind,scale,low,high,seed=1,**more): return {"procedural":dict(kind=kind,scale=scale,seed=seed,**more),"low":low,"high":high}
ROUND={"mode":"triplanar","scale":[1,1],"triplanar_sharpness":8}
def around(n): return {"mode":"triplanar","scale":[n,n],"triplanar_sharpness":8}
def pattern(kind,scale,seed,repeat,balance=.5,contrast=0.): return {"type":"fill","value":1.,"procedural":noise(kind,scale,seed,balance,contrast),"projection":around(repeat)}

def shape(kind,level,softness,invert=False,breakup=.12):
    """Where the baked map says so: curvature above the level, or shade below it when inverted."""
    return {"type":"generator","kind":{"mesh_map":kind},"level":level,"softness":softness,"invert":invert,"noise_amount":breakup}

# colour, metal, roughness from..to, bumps [kind, scale, low, high, repeats], where it is worn [colour, metal, roughness],
# and how sharp an edge must be before it wears (.5 is flat)
STUFF={
 "black":("#232527",.60,(.40,.54),("clouds",40,-.006,.006,5),("#808385",1.,.36),.86),
 "steel":("#2b2e31",.92,(.34,.50),("clouds",40,-.005,.005,5),("#9b9c9c",1.,.28),.87),
 "barrel":("#232629",.94,(.30,.42),("brushed",40,-.004,.004,4),None,None),
 "bright":("#aaaaa5",1.,(.20,.36),("brushed",40,-.010,.010,3),("#c9c8c3",1.,.16),.84),
 "poly":("#1d1e1f",0.,(.50,.68),("pores",46,-.016,.010,8),("#36383a",0.,.42),.74),
 "tan":("#8a7450",0.,(.52,.70),("speckles",60,-.003,.003,8),("#55544f",.7,.40),.80),
 "rubber":("#161616",0.,(.72,.90),("speckles",46,-.014,.014,8),("#2a2928",0.,.80),.66),
 "brass":("#b88d3e",1.,(.22,.40),("clouds",30,-.004,.004,4),("#e0bd70",1.,.18),.64),
 "copper":("#a9623d",1.,(.24,.42),("clouds",30,-.004,.004,4),("#d08a60",1.,.2),.64),
 "red":("#8d1b14",0.,(.34,.50),("clouds",30,-.004,.004,4),("#b04a3c",0.,.36),.68),
 "white":("#dedbcf",0.,(.40,.55),("clouds",30,-.002,.002,4),("#efece2",0.,.4),.70),
}

class Painter:
    def __init__(self,program,scratch,model,size,high=None,ao=.03):
        self.craft=SubCraft(program,scratch)
        self.craft("project_new",model_path=model,resolution=size,split="single",template="pbr_metal_rough",normal_format="opengl",channels=["base_color","roughness","metallic","normal","height","ambient_occlusion"])
        more={"high_poly":high,"match_by_name":True} if high else {}
        self.craft("bake_mesh_maps",maps=["ambient_occlusion","curvature","position","world_space_normal"]+(["normal"] if high else []),ao_samples=96,ao_distance=ao,curvature_radius=.006,size=min(size,2048),**more)
        import json
        text=self.craft("parts_list",kind="object")
        self.parts={}
        found=json.loads(text)
        for p in (found["parts"] if isinstance(found,dict) else found): self.parts.setdefault(p["name"].removesuffix("_low"),[]).append(p["id"])
    def layer(self,name,channels,only=None,projection=None,mask=()):
        self.craft("layer_add",type="fill",name=name)
        self.craft("fill_set",layer=name,channels=channels,exclusive=True,**({"projection":projection} if projection else {}))
        for blend,opacity,effect in mask: self.craft("mask_add_effect",layer=name,effect=effect,blend=blend,opacity=opacity)
        if only:
            ids=[i for k in only for i in self.parts.get(k,[])]
            self.craft("layer_set_parts",layer=name,kind="object",parts=ids)
        return name
    def finish(self,folder):
        self.craft("export_textures",dir=folder,format="png8",height_to_normal=.02,normal_format="opengl")
    def close(self):
        self.craft.run.stdin.close();self.craft.run.wait(20)

def gun(p,seed=1):
    have=[k for k in STUFF if k in p.parts]
    for k in have:
        tone,metal,(r0,r1),(kind,scale,low,high,repeat),worn,edge=STUFF[k]
        p.layer(k,{"base_color":solid(tone),"metallic":solid(metal),"roughness":grain("grunge",5,r0,r1,seed),"height":solid(0.)},[k],around(2))
        p.layer(k+" grain",{"height":grain(kind,scale,low,high,seed+3)},[k],around(repeat))
        if not worn: continue          # Thin round tubes: all of it would count as an edge.
        bare,bare_metal,bare_rough=worn
        # Edges rubbed bare, broken up so that no edge wears evenly.
        p.layer(k+" wear",{"base_color":solid(bare),"metallic":solid(bare_metal),"roughness":solid(bare_rough)},[k],None,
          [("normal",.9,shape("curvature",edge,.09)),("multiply",.9,pattern("grunge",8,seed+5,3,.50,.40))])
    if "wood" in p.parts: wood(p,seed)
    metals=[k for k in ("black","steel","barrel","bright") if k in p.parts]
    # Faint handling marks, in a few places only.
    p.layer("scratches",{"base_color":solid("#7c7e80"),"metallic":solid(1.),"roughness":solid(.32)},metals,None,
      [("normal",.40,pattern("scratch",12,seed+7,4,.46,.55)),("multiply",1.,pattern("clouds",4,seed+9,2,.40,.70))])
    p.layer("rubbed",{"roughness":solid(.30)},None,None,[("normal",.45,pattern("clouds",5,seed+11,2,.44,.55)),("multiply",.7,pattern("grunge",9,seed+12,3,.5,.4))])
    # Dust settles where nothing rubs it off.
    p.layer("dust",{"base_color":solid("#5d5140"),"metallic":solid(0.),"roughness":solid(.90)},None,None,
      [("normal",.50,shape("ambient_occlusion",.42,.34,True,.3)),("multiply",.75,pattern("dirt",8,seed+15,3,.55,.3))])

def wood(p,seed):
    """Walnut with the grain along the gun, oiled, paler where hands have worn it."""
    def along(a,b): return {"mode":"planar","planar_axis":0,"scale":[a,b]}
    p.layer("wood",{"base_color":grain("clouds",5,"#3b1f0f","#6e4020",seed),"metallic":solid(0.),"roughness":grain("grunge",5,.30,.46,seed),"height":solid(0.)},["wood"],along(1.,7.))
    p.layer("wood figure",{"base_color":solid("#221006")},["wood"],None,
      [("normal",.85,{"type":"fill","value":1.,"procedural":noise("clouds",6,seed+2,.50,.75),"projection":along(.55,13.)})])
    p.layer("wood pores",{"base_color":solid("#170a04"),"roughness":solid(.62)},["wood"],None,
      [("normal",.55,{"type":"fill","value":1.,"procedural":noise("speckles",30,seed+3,.44,.6),"projection":along(1.5,22.)})])
    p.layer("wood wear",{"base_color":solid("#8c5c34"),"roughness":solid(.60)},["wood"],None,
      [("normal",.55,shape("curvature",.62,.16)),("multiply",1.,pattern("grunge",6,seed+4,2,.50,.5))])

def picture(path,**more): return dict({"type":"image","image":path},**more)

def arm(p,height,thread,crease,palm,seed=3):
    """Leather gloves, a sage green flight suit, webbing and a steel watch. The pictures hold seams, stitches, creases and palms."""
    p.layer("shape",{"height":{"image":height,"strength":1.}})
    # Leather
    p.layer("glove",{"base_color":grain("clouds",6,"#3d2414","#5a361d",seed),"metallic":solid(0.),"roughness":grain("grunge",6,.46,.66,seed)},["glove"],around(3))
    p.layer("glove hide",{"height":grain("cells",46,-.010,.010,seed+1)},["glove"],around(7))
    p.layer("glove palm",{"base_color":solid("#2a180c"),"roughness":solid(.40)},["glove"],None,[("normal",.60,picture(palm)),("multiply",.85,pattern("grunge",6,seed+2,3,.56,.35))])
    p.layer("glove wear",{"base_color":solid("#8d6238"),"roughness":solid(.56)},["glove"],None,[("normal",.60,shape("curvature",.60,.20)),("multiply",.90,pattern("grunge",8,seed+3,3,.54,.42))])
    p.layer("glove crease",{"base_color":solid("#1c0f07"),"roughness":solid(.72)},["glove"],None,[("normal",.75,picture(crease))])
    # Cloth
    weave=["sleeve","band","tab"]
    p.layer("cloth",{"base_color":grain("clouds",5,"#4c553d","#5a634a",seed+4),"metallic":solid(0.),"roughness":grain("clouds",5,.80,.92,seed+5)},weave,around(3))
    p.layer("webbing",{"base_color":grain("clouds",5,"#3c4431","#474f3a",seed+4),"height":grain("weave",40,-.03,.03,seed+5)},["band","tab"],around(7))
    p.layer("cloth faded",{"base_color":solid("#7a8165")},weave,None,[("normal",.55,shape("curvature",.56,.24)),("multiply",.85,pattern("grunge",7,seed+6,3,.56,.35))])
    p.layer("cloth folds",{"base_color":solid("#333a29")},weave,None,[("normal",.55,shape("curvature",.45,.24,True))])
    p.layer("cloth stains",{"base_color":solid("#2e2f22"),"roughness":solid(.70)},weave,None,[("normal",.42,pattern("grunge",4,seed+7,2,.34,.60)),("multiply",1.,pattern("dirt",9,seed+8,2,.55,.3))])
    # Watch
    p.layer("case",{"base_color":solid("#3b3d3f"),"metallic":solid(1.),"roughness":grain("grunge",6,.26,.42,seed)},["case"],around(3))
    p.layer("case wear",{"base_color":solid("#a9aaab"),"metallic":solid(1.),"roughness":solid(.22)},["case"],None,[("normal",.8,shape("curvature",.72,.10))])
    p.layer("dial",{"base_color":solid("#08090a"),"metallic":solid(0.),"roughness":solid(.16)},["dial"])
    p.layer("glow",{"base_color":solid("#cfe3b4"),"metallic":solid(0.),"roughness":solid(.5)},["glow"])
    p.layer("strap",{"base_color":solid("#1b1c1b"),"metallic":solid(0.),"roughness":solid(.78),"height":grain("weave",44,-.03,.03,seed+5)},["strap"],around(7))
    # Thread over everything, dust in the corners.
    p.layer("thread glove",{"base_color":solid("#a98a58"),"roughness":solid(.80)},["glove"],None,[("normal",.95,picture(thread))])
    p.layer("thread cloth",{"base_color":solid("#39402d"),"roughness":solid(.85)},weave,None,[("normal",.95,picture(thread))])
    p.layer("dust",{"base_color":solid("#74664c"),"metallic":solid(0.),"roughness":solid(.92)},["glove","sleeve","band","tab","case"],None,
      [("normal",.30,shape("ambient_occlusion",.46,.34,True,.3)),("multiply",.75,pattern("dirt",8,seed+15,3,.5,.35))])
