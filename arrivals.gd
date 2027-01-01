extends RefCounted

# Names the landscape when the player has crossed into a new one. Stays away during fights.
const Ecology=preload("res://flora/ecology.gd")
const SETTLE=2.6            # Seconds inside a landscape before its name appears.
const SHOWN=4.2
const REST=16.
var region=-1               # The landscape named last.
var next=-1
var held=0.
var left=0.
var wait=0.
var look=0.

func advance(g,dt:float):
 left=maxf(0.,left-dt)
 wait=maxf(0.,wait-dt)
 look-=dt
 if look>0.: return
 look=.3
 var p=Vector2(g.player.position.x,g.player.position.z)
 var y:float=g.height(p.x,p.y)
 if y<.3:
  held=0.
  return
 var here:int=g.forest.biome(p,y,g.forest.patches.get_noise_2dv(p))
 if here!=next:
  next=here
  held=0.
 held+=.3
 if region<0: region=here     # No title where the game starts.
 if here==region or held<SETTLE or wait>0. or g.hostiles.engaged() or g.hostiles.clock<g.hostiles.notice_until: return
 region=here
 left=SHOWN
 wait=REST

func draw(g):
 if left<=0. or region<0: return
 var fade=smoothstep(0.,.9,left)*smoothstep(0.,.6,SHOWN-left)
 var middle:float=g.hud.size.x*.5
 var text=" ".join(Ecology.NAMES[region].to_upper().split(""))
 var wide=ThemeDB.fallback_font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,30).x
 g.label(Vector2(middle,262.),text,30,Color(1.,1.,1.,fade),true)
 var span=(wide*.5+26.)*(.5+.5*fade)
 for side in [-1.,1.]: g.hud.draw_line(Vector2(middle+side*20.,280.),Vector2(middle+side*span,280.),Color(g.GOLD,fade*.9),2.,true)
 g.hud.draw_circle(Vector2(middle,280.),3.5,Color(g.GOLD,fade))
