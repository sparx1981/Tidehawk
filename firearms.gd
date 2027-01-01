# The four guns the pilot carries. Lengths are metres, times are seconds.
# hip: where the gun sits when not aiming, and how it is turned. sight: height and depth of the
# sights on the gun, and how far the eye stays behind them. port: where empty cases fly out.
# power: one round against a soldier (1 is one rifle round). steel: the same against machines.
# steady: how much aiming tightens the spread.
# window: radius of a glass sight.
# hear: how far the shot carries, and how much attention it draws.
const ORDER=["rifle","pistol","shotgun","longshot"]
const ALL={
 "rifle":{"title":"CARBINE","rounds":30,"pace":.105,"reload":1.9,"range":70.,"power":1.,"steel":1.,"pellets":1,"loose":.010,"bloom":.16,"settle":2.6,
  "zoom":44.,"lens":38.,"kick":.42,"climb":.0045,"push":Vector3(.0,.5,1.5),"hear":[34.,.55],"buzz":[.22,.05],
  "hip":[Vector3(.100,-.112,-.335),Vector3(.016,.060,-.055)],"sight":Vector3(0.,.0680,-.008),"relief":.165,"window":.0128,
  "muzzle":Vector3(0.,0.,-.488),"port":Vector3(.026,.004,-.012),"glow":1.,"sound":"rifle","steady":.25},
 "pistol":{"title":"QUIET PISTOL","rounds":15,"pace":.17,"reload":1.7,"range":45.,"power":1.,"steel":.55,"pellets":1,"loose":.013,"bloom":.20,"settle":3.4,
  "zoom":50.,"lens":40.,"kick":.55,"climb":.0060,"push":Vector3(.0,1.4,1.3),"hear":[9.,.22],"buzz":[.16,.05],
  "hip":[Vector3(.082,-.092,-.420),Vector3(.012,.070,-.045)],"sight":Vector3(0.,.0196,.060),"relief":.360,
  "muzzle":Vector3(0.,.0008,-.261),"port":Vector3(.016,.010,-.014),"glow":.22,"sound":"pistol","steady":.30},
 "shotgun":{"title":"SHOTGUN","rounds":6,"pace":.86,"reload":.58,"range":38.,"power":.62,"steel":.55,"pellets":8,"loose":.030,"bloom":.5,"settle":2.2,
  "zoom":50.,"lens":54.,"kick":1.2,"climb":.0230,"push":Vector3(.0,1.7,3.4),"hear":[46.,.65],"buzz":[.55,.11],
  "hip":[Vector3(.108,-.108,-.345),Vector3(.016,.060,-.055)],"sight":Vector3(0.,.0430,.050),"relief":.300,
  "muzzle":Vector3(0.,.0034,-.562),"port":Vector3(.024,.004,-.032),"glow":1.5,"sound":"shotgun","steady":.55},
 "longshot":{"title":"LONG RIFLE","rounds":5,"pace":1.32,"reload":2.4,"range":320.,"power":5.,"steel":5.,"pellets":1,"loose":.016,"bloom":.7,"settle":1.5,
  "zoom":15.,"lens":46.,"kick":1.3,"climb":.0260,"push":Vector3(.0,1.5,3.8),"hear":[62.,.70],"buzz":[.60,.13],
  "hip":[Vector3(.105,-.126,-.335),Vector3(.016,.060,-.055)],"sight":Vector3(0.,.0640,.145),"relief":.090,
  "muzzle":Vector3(0.,0.,-.764),"port":Vector3(.022,.006,-.040),"glow":1.3,"sound":"longshot","steady":.02},
}
