extends RefCounted

# Pack seabed depth and signed distance to the coast in one static texture.
# The two chamfer passes approximate Euclidean distance on the terrain grid.
static func bake(elevation:Image,cell:float) -> Image:
 var size=elevation.get_size()
 var bytes=elevation.get_data()
 var distance:=PackedFloat32Array()
 distance.resize(bytes.size())
 distance.fill(32.)
 for y in size.y:
  var row=y*size.x
  for x in size.x:
   var i=row+x
   var level:int=bytes[i]-204
   if x+1<size.x and (level<0)!=(bytes[i+1]<204):
    var crossing=float(absi(level))/float(absi(level)+absi(bytes[i+1]-204))
    distance[i]=minf(distance[i],crossing)
    distance[i+1]=minf(distance[i+1],1.-crossing)
   if y+1<size.y and (level<0)!=(bytes[i+size.x]<204):
    var crossing=float(absi(level))/float(absi(level)+absi(bytes[i+size.x]-204))
    distance[i]=minf(distance[i],crossing)
    distance[i+size.x]=minf(distance[i+size.x],1.-crossing)

 for direction in [1,-1]:
  var start:Vector2i=Vector2i.ZERO if direction>0 else size-Vector2i.ONE
  var end:Vector2i=size if direction>0 else -Vector2i.ONE
  var stride:int=direction*size.x
  for y in range(start.y,end.y,direction):
   for x in range(start.x,end.x,direction):
    var i=y*size.x+x
    var d:float=distance[i]
    var has_x=x-direction>=0 and x-direction<size.x
    if has_x: d=minf(d,distance[i-direction]+1.)
    if y-direction>=0 and y-direction<size.y:
     d=minf(d,distance[i-stride]+1.)
     if has_x: d=minf(d,distance[i-stride-direction]+1.414214)
     if x+direction>=0 and x+direction<size.x:
      d=minf(d,distance[i-stride+direction]+1.414214)
    distance[i]=d

 var profile:=PackedFloat32Array()
 profile.resize(bytes.size()*2)
 for i in bytes.size():
  var depth=8.-float(bytes[i])*10./255.
  profile[i*2]=depth
  profile[i*2+1]=distance[i]*cell*(1. if bytes[i]<204 else -1.)
 var image=Image.create_from_data(size.x,size.y,false,Image.FORMAT_RGF,profile.to_byte_array())
 image.convert(Image.FORMAT_RGH)
 return image
