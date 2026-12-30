"""Blender 4.3 + BlenderGIS. Bake projected DEM cuts and anonymous OSM guides."""
from pathlib import Path
import bpy
import numpy as np
import math, gzip, json

bpy.ops.preferences.addon_enable(module="BlenderGIS")
from BlenderGIS.operators import io_import_osm as osm
osm.OSMTAGS=osm.getTags()
R=6378137.
cell=math.pi*R/648000
for key,north,west,col,row in [('m',33,-17,342,1242),('t',29,-17,1287,2618),('h',21,-157,2698,1051)]:
    bpy.ops.object.select_all(action='SELECT')
    bpy.ops.object.delete()
    h=np.frombuffer(gzip.open('/tmp/'+key+'.gz').read(),dtype='>i2').reshape(3601,3601)
    x=math.radians(west+col/3600)*R
    y=R*math.asinh(math.tan(math.radians(north-row/3600)))
    # Wider Tenerife and Maui windows capture caldera walls and sea cliffs.
    step=1 if key=='m' else 2
    path='/tmp/'+key+'.asc'
    with open(path,'w') as f:
        f.write(f'ncols 641\nnrows 641\nxllcenter {x-320*step*cell}\nyllcenter {y-320*step*cell}\ncellsize {cell*step}\nNODATA_value -32768\n')
        for j in range(-320,321):
            lat=math.degrees(math.atan(math.sinh((y-j*step*cell)/R)))
            f.write(' '.join(map(str,h[round((north-lat)*3600),col-320*step:col+320*step+1:step]))+'\n')
    assert 'FINISHED' in bpy.ops.importgis.asc_file(filepath=path,fileCRS='EPSG:3857')
    base=bpy.context.scene.objects[0]
    dem=np.array([v.co.z for v in base.data.vertices]).reshape(641,641)
    np.save('/tmp/'+key+'.npy',dem)
    if key=='m':
        assert 'FINISHED' in bpy.ops.importgis.osm_file(filepath='/tmp/m.osm',filterTags={'building','highway'},useElevObj=True,objElevLst='0',buildingsExtrusion=False)
        buildings=bpy.data.objects['Areas:building'].data
        streets=bpy.data.objects['Ways:highway'].data
        sizes=[]
        for face in buildings.polygons:
            xy=np.array([buildings.vertices[i].co[:2] for i in face.vertices])
            if 40<face.area<450:
                sizes.append(sorted(np.ptp(xy,axis=0)*.842))
        spans=[(streets.vertices[e.vertices[0]].co-streets.vertices[e.vertices[1]].co).length*.842 for e in streets.edges]
        print('OSM guides',len(sizes),len(spans))
        Path('/tmp/guides.json').write_text(json.dumps([np.percentile(sizes,[25,50,75],axis=0).round(1).tolist(),round(float(np.percentile(spans,80)),1)]))
