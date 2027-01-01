extends RefCounted

# Short pulses for the phone, or for the controller when one is connected.
const LEVELS=[0.,.5,1.]
const GAP=90                # Milliseconds between pulses of the phone motor.
const FAINT=.2              # The phone skips anything lighter, such as single rounds.
var last=[]                 # Strength, seconds and where the last pulse went.
var ready_at=0

func pulse(g,strength:float,seconds=.12):
 var force=clampf(strength*LEVELS[g.preferences.of("buzz")],0.,1.)
 if force<=.01 or g.state!="": return
 if g.pad>=0:
  Input.start_joy_vibration(g.pad,force*.55,force,seconds)
  last=[force,seconds,"pad"]
  return
 var now=Time.get_ticks_msec()
 if strength<FAINT or now<ready_at: return
 ready_at=now+GAP
 last=[force,seconds,"phone"]
 if OS.has_feature("mobile"): Input.vibrate_handheld(clampi(roundi(seconds*1000.),10,400),clampf(force,.05,1.))

func stop(g):
 if g.pad>=0: Input.stop_joy_vibration(g.pad)
