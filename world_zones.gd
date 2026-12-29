extends RefCounted

const TERRITORIES = ["HQ Island", "Starter Island", "Western Agricultural",
 "Central Wetlands", "Eastern Highlands", "Urban Stronghold"]
const NAMES = ["Tidehawk Atoll", "Beacon Cay", "Saltmarsh Point", "Breaker Ridge",
 "Cane Valley", "Red Barn Flats", "Limestone Bluff", "Dustbowl Strip",
 "Heron Delta", "Silt Basin", "Sunken Lock", "Mistfall Gorge", "Ironclad Pass",
 "Cloudspire Peak", "Port Sovereign", "Citadel Core"]
const TERRITORY_BY_RANK = [0,1,1,1,2,2,2,2,3,3,3,4,4,4,5,5]
const POSITIONS = [Vector3(0,0,22), Vector3(-21,0,-11), Vector3(19,0,-26), Vector3(28,0,10)]

const EMPLACEMENTS = [
 ["beacon-cay/west","beacon-cay/east"],
 ["saltmarsh-point/west","saltmarsh-point/east"],
 ["breaker-ridge/west","breaker-ridge/east"]
]

var destroyed := {}
var discovered := [true, false, false, false]

func scan(point:Vector3) -> bool:
 var changed=false
 for rank in range(1,POSITIONS.size()):
  var offset:Vector3=point-POSITIONS[rank]
  if not discovered[rank] and Vector2(offset.x,offset.z).length()<=16.:
   discovered[rank]=true
   changed=true
 return changed

const SAVE_VERSION = 2

func read_checkpoint(path:String) -> Dictionary:
 if path.is_empty() or not FileAccess.file_exists(path): return {}
 var data=JSON.parse_string(FileAccess.get_file_as_string(path))
 if not data is Dictionary or (data.get("version")!=1 and data.get("version")!=SAVE_VERSION): return {}
 var rescued=data.get("rescued")
 var completed=data.get("completed")
 var known=data.get("discovered")
 if not (rescued is float or rescued is int) or rescued<0 or rescued>3 or rescued!=floor(rescued): return {}
 if not completed is bool or (completed and rescued!=3): return {}
 if not known is Array or known.size()!=POSITIONS.size(): return {}
 for flag in known:
  if not flag is bool: return {}
 var saved_destroyed=data.get("destroyed",[])
 if not saved_destroyed is Array: return {}
 var restored_destroyed={}
 for id in saved_destroyed:
  if not id is String: return {}
  # Only known IDs affect the current world. Future IDs can be read safely.
  restored_destroyed[id]=true
 for site in range(int(rescued)):
  for id in EMPLACEMENTS[site]: restored_destroyed[id]=true
 destroyed=restored_destroyed
 discovered=known.duplicate()
 discovered[0]=true
 for rank in range(1,int(rescued)+1): discovered[rank]=true
 return {"rescued":int(rescued),"completed":completed}

func write_checkpoint(path:String,rescued:int,completed:bool) -> Error:
 if path.is_empty(): return OK
 var temporary=path+".tmp"
 var file=FileAccess.open(temporary,FileAccess.WRITE)
 if file==null: return FileAccess.get_open_error()
 file.store_string(JSON.stringify({"version":SAVE_VERSION,"rescued":rescued,
  "completed":completed,"discovered":discovered,"destroyed":destroyed.keys()}))
 file.flush()
 var error=file.get_error()
 file.close()
 if error!=OK: return error
 return DirAccess.rename_absolute(temporary,path)

func service_pad_at(point:Vector3,rescued:int) -> int:
 for rank in range(0,rescued+1):
  var delta:Vector3=point-POSITIONS[rank]
  if Vector2(delta.x,delta.z).length()<3.35: return rank
 return -1
