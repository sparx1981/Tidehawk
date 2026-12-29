extends RefCounted

const TERRITORIES = ["HQ Island", "Starter Island", "Western Agricultural",
 "Central Wetlands", "Eastern Highlands", "Urban Stronghold"]
const NAMES = ["Tidehawk Atoll", "Beacon Cay", "Saltmarsh Point", "Breaker Ridge",
 "Cane Valley", "Red Barn Flats", "Limestone Bluff", "Dustbowl Strip",
 "Heron Delta", "Silt Basin", "Sunken Lock", "Mistfall Gorge", "Ironclad Pass",
 "Cloudspire Peak", "Port Sovereign", "Citadel Core"]
const TERRITORY_BY_RANK = [0,1,1,1,2,2,2,2,3,3,3,4,4,4,5,5]
const POSITIONS = [Vector3(0,0,22), Vector3(-21,0,-11), Vector3(19,0,-26), Vector3(28,0,10)]

var discovered := [true, false, false, false]

func scan(point:Vector3):
 for rank in range(1,POSITIONS.size()):
  var offset:Vector3=point-POSITIONS[rank]
  if Vector2(offset.x,offset.z).length()<=16.:
   discovered[rank]=true
