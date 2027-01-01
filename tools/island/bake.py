"""Offline terrain and road planning. All coordinates below are fictional Godot metres."""
import json
from pathlib import Path
import numpy as np
from scipy.ndimage import gaussian_filter as blur, map_coordinates, binary_fill_holes, distance_transform_edt
from scipy.spatial import cKDTree
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import dijkstra

cell=19.95
old=np.fromfile('/tmp/reference.f32','<f4').reshape(404,557)
rows,cols=np.indices(old.shape)
x,z=cols*cell-5566.05,rows*cell-7016.7
grid=np.stack((x,z),axis=-1)
def ease(v):
    t=np.clip(v,0,1)
    return t*t*(3-2*t)
def mix(a,b,t):
    return a+(b-a)*t
def at(a,points):
    px,pz=np.asarray(points).T
    return map_coordinates(a,[(pz+7016.7)/cell,(px+5566.05)/cell],order=1)
def dist(p):
    return np.hypot(x-p[0],z-p[1])
def cut(dem,u,v,angle,scale,px,pz):
    c,s=np.cos(angle),np.sin(angle)
    return map_coordinates(dem,[v+scale*(px*s+pz*c),u+scale*(px*c-pz*s)],mode='reflect',order=1)

m,t,h=[np.load('/tmp/'+key+'.npy') for key in 'mth']
# Stitch independently oriented ridges across a warped watershed divide.
warp=cut(m,248,167,1.2,.085,x,z).clip(0)/12
west=cut(m,252,134,.54,.092,x+2830,z+3280+warp)
east=cut(h,340,245,-.73,.096,x-2820+warp,z+3370)
north=cut(t,350,290,1.82,.119,x+280,z+4880)
basalt=cut(t,320,320,-.82,.24,x-2130,z+4270)
def ridges(a):
    return (a-blur(a,6)).clip(-500,500)
rock=mix(west.clip(0)*.103+ridges(west)*.113,east.clip(0)*.045+ridges(east)*.087,ease((x+850+warp*4)/1950))
rock=mix(rock,north.clip(0)*.043+ridges(north)*.11,ease((-z-3650+warp*3)/1250))
rock+=.155*np.maximum(0,basalt-1750)*(1-ease((dist((2130,-4270))-220)/820))
# Keep the outer silhouette and carve irregular coves and shallow shelves.
mask=binary_fill_holes(old>0)
shore=(distance_transform_edt(mask)-distance_transform_edt(~mask))*cell
shore+=np.clip(ridges(west)*.15+ridges(east)*.11,-85,85)
land=13+rock.clip(0)+.21*old.clip(0)
terrain=mix(np.clip(shore*.15,-34,12),land,ease((shore-25)/410))
terrain=mix(terrain,old,.69*(1-ease(dist((-1440,-1600))/600)))
terrain=blur(terrain,.68)
# Preserve the fjord, shipping lane, mission stations and the GLB boundary.
keep=np.maximum.reduce([1-ease((dist((4320,-3070))-150)/210),
    1-ease((np.hypot((x-4080)/695,(z+2310)/320)-1)/.52),
    1-ease((np.maximum(abs(x-1216.95),abs(z+3425.7))-401)/185),
    ease((z+690)/390)])
terrain=mix(terrain,old,keep)

# Reuse measured OSM lot sizes and street spans, with fictional hubs and links.
sizes,span=json.loads(Path('/tmp/guides.json').read_text())
towns=[(-2850,-3500),(-3400,-2300),(-4090,-2900),(-2110,-4400),(-1100,-5300),
       (550,-5500),(2180,-5080),(3290,-4190),(4100,-3550),(3060,-1690),
       (1880,-1060),(120,-830),(-1450,-1020),(-2180,-1720),(-260,-4000),(3240,-2970)]
anchors=towns+[(-1830,-1710),(-1450,-2510),(460,-2830),(3400,-2440),(-426,-720),(1680,-2250),(2150,-4010)]
links=[(16,13),(13,1),(1,2),(2,0),(0,3),(3,4),(4,5),(5,6),(6,7),(7,8),(8,15),
       (15,19),(19,9),(9,10),(10,11),(11,20),(20,12),(12,16),(0,17),(0,14),
       (14,5),(14,18),(10,21),(7,22),(1,17)]
# Least-cost paths penalize uphill traverses, cliffs, open water and the existing pass.
ids=np.arange(x.size).reshape(x.shape)
src,dst,cost=[],[],[]
for dr,dc in [(0,1),(1,0),(1,1),(1,-1),(2,1),(2,-1),(1,2),(1,-2)]:
    a=ids[:len(ids)-dr,max(0,-dc):ids.shape[1]-max(0,dc)].ravel()
    b=a+dr*x.shape[1]+dc
    length=cell*np.hypot(dr,dc)
    top=terrain.ravel()
    weight=1+55*((top[a]-top[b])/length)**2+30*(np.minimum(top[a],top[b])<2)
    weight+=100*((np.abs(x.ravel()[a]-1217)<440)&(np.abs(z.ravel()[a]+3426)<440))
    src.append(a); dst.append(b); cost.append(length*weight)
graph=coo_matrix((np.concatenate(cost),(np.concatenate(src),np.concatenate(dst))),shape=(x.size,x.size)).tocsr()
nodes=cKDTree(grid.reshape(-1,2)).query(anchors)[1]
routes=[]
for start,end in links:
    _,prev=dijkstra(graph,directed=False,indices=nodes[start],return_predecessors=True)
    path=[nodes[end]]
    while path[-1]!=nodes[start]:
        path.append(prev[path[-1]])
    line=grid.reshape(-1,2)[path[::-1]].copy()
    line[0],line[-1]=anchors[start],anchors[end]
    for _ in range(4):
        line[1:-1]=(line[:-2]+2*line[1:-1]+line[2:])/4
    routes.append(line)
for i,(cx,cz) in enumerate(towns):
    w=span*(2+i%2)
    # Local cross streets meet the approach at the centre of each platform.
    routes.extend([np.array([[cx-w,cz],[cx+w,cz]]),np.array([[cx,cz-w],[cx,cz+w]])])
    if i%3==0:
        routes.append(np.array([[cx-w,cz],[cx-w,cz-w],[cx,cz-w]]))
def samples(route):
    lengths=np.r_[0,np.cumsum(np.linalg.norm(np.diff(route,axis=0),axis=1))]
    return np.stack([np.interp(np.arange(0,lengths[-1],3),lengths,q) for q in route.T],axis=1)
road_points=np.vstack([json.loads(Path('/tmp/roads.json').read_text())]+[samples(r) for r in routes])
road_tree=cKDTree(road_points)
road_distance=road_tree.query(grid)[0]
# Remove sharp rises on the roadbed, with soft cuts and embankments at each side.
grade=blur(terrain,5).clip(3)
terrain=mix(terrain,grade,1-ease((road_distance-24)/95))
for p in towns:
    level=at(grade,[p])[0]
    terrain=mix(terrain,level,1-ease((dist(p)-90)/125))
for p in [(-1580,-1450),(-1508,-1476),(460,-2830),(2150,-4010)]:
    terrain=mix(terrain,at(grade,[p])[0],1-ease((dist(p)-27)/65))
terrain=mix(terrain,old,keep)
# The wetland approach has to stay dry up to the fine grid.
terrain=mix(terrain,np.maximum(terrain,3.),(1-ease((road_distance-15)/30))*ease((z+650)/220)*(1-ease((z+218)/25)))
# Constrain both uphill and downhill grades across shared junctions, then
# feather the new bed into the uncut hillside. Keep the harbor water open.
from scipy.ndimage import minimum_filter, maximum_filter
corridor=(road_distance<49)&(z<-260)
pass_mask=(abs(x-1216.95)<425)&(abs(z+3425.7)<425)
target=terrain.copy()
target[pass_mask]=(35+.048*(x-1133))[pass_mask]
target=np.maximum(target,3.)
low=np.where(corridor,target,1e5)
high=np.where(corridor,target,-1e5)
cross=np.array([[0,1,0],[1,1,1],[0,1,0]])
for _ in range(64):
    low=np.minimum(low,minimum_filter(low,footprint=cross)+cell*.087)
    high=np.maximum(high,maximum_filter(high,footprint=cross)-cell*.087)
# Favor cuts over tall embankments. Constrain the rise away from port.
bed=low*.83+high*.17
bed=np.minimum(bed,4+dist((3700,-2420))*.085)
bed=np.minimum(bed,15+dist((4224,-3000))*.085)
bed=np.minimum(bed,3+dist((-185,-214))*.085)
bed=np.minimum(bed,35+.048*(x-1133)+np.maximum(abs(x-1217)-410,0)*.066+np.maximum(abs(z+3426)-410,0)*.075)
bed=np.maximum(bed,35+.048*(x-1133)-np.maximum(abs(x-1217)-410,0)*.14-np.maximum(abs(z+3426)-410,0)*.11)
bed=np.maximum(bed,3.)
for p in towns:
    limit=np.maximum(0,dist(p)-82)*.106
    value=at(bed,[p])[0]
    bed=np.clip(bed,value-limit,value+limit)
terrain=mix(terrain,bed,(1-ease((road_distance-30)/119))*ease((-z-219)/62))
for p in towns:
    terrain=mix(terrain,at(bed,[p])[0],1-ease((dist(p)-80)/118))
# Canopy density is baked once, then streamed with the matching terrain tile.
slope=np.hypot(*np.gradient(terrain))/cell
cover=ease((terrain-3)/15)*ease((205-terrain)/97)*ease((.55-slope)/.3)
cover*=ease((road_distance-18)/27)*ease((ridges(west)+ridges(east)+35)/128)
cover*=ease((-z-460)/100)
for p in anchors+[(4320,-3070),(3700,-2420),(-1580,-1450),(-1508,-1476)]:
    cover*=ease((dist(p)-(178 if p[0] in (3700,4320) else 86))/43)
np.round(cover*255).astype('u1').tofile('forest.u8')
# Limit local cross slopes near the new routes. Triangle normals can have
# steeper diagonals than the gradient of the smoothed road centreline.
new_distance=cKDTree(np.vstack([samples(r) for r in routes])).query(grid)[0]
change=(1-ease((new_distance-31)/38))*ease((dist((2150,-4010))-90)/60)
active=new_distance<35
floor_field=np.where(active,terrain,np.inf)
ceiling=np.where(active,terrain,-np.inf)
for _ in range(14):
    floor_field=np.minimum(floor_field,minimum_filter(floor_field,footprint=cross)+cell*.084)
    ceiling=np.maximum(ceiling,maximum_filter(ceiling,footprint=cross)-cell*.084)
inside=change>0
terrain[inside]=mix(terrain[inside],(floor_field[inside]+ceiling[inside])*.5,change[inside])
# The Ironclad sling mission starts on a quarry floor below the road.
floor=at(terrain,[(460,-2830)])[0]-17
terrain=mix(terrain,floor,1-ease((dist((574,-2806))-24)/50))
# Export the coarse apron for rebuilding the inset GLB with matching edges.
Path('/tmp/base.json').write_text(json.dumps(terrain[160:201,320:361].ravel().tolist()))
terrain.astype('<f4').tofile('island.f32')
# Erosion residual for the small-scale playable starter islands and marsh.
local=cut(m,246,186,-.94,.46,cols,rows)
np.clip((local-blur(local,9))/190,-1,1).astype('<f4').tofile('erosion.f32')
lots=[]
for i,(cx,cz) in enumerate(towns):
    for ox in (-2,-1,1,2):
        for oz in (-2,-1,1,2):
            point=[cx+ox*span,cz+oz*span]
            variant=(i+ox+3*oz)%3
            w,d=sizes[variant]
            if road_tree.query(point)[0]<np.hypot(w,d)*.5+4: continue
            lots.append([i,*point,w,d,5+(i+3*ox+oz)%8])
Path('tools/roads/source.json').write_text(json.dumps(dict(towns=towns,lots=lots,roads=[r.round(2).tolist() for r in routes]),separators=(',',':'))+'\n')
print('Height range',terrain.min(),terrain.max(),'summit',at(terrain,[(2130,-4270)]))
print('Buildings per town',np.bincount(np.array(lots)[:,0].astype(int)))
print('New km',sum(np.linalg.norm(np.diff(r,axis=0),axis=1).sum() for r in routes)/1000)
print('Road elevations',np.percentile(at(terrain,road_points),[0,1,50,99,100]))
