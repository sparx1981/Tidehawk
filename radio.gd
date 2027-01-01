extends RefCounted
# Voices over the radio, shown as text. Each speaker has a colour and a short name.
# One message shows at a time. An urgent one cuts in, and the rest wait their turn.
const INK=Color(.018,.055,.074,.84)
const CHANNELS={
 "hq":{"name":"HEADQUARTERS","tone":Color("62e08f")},
 "pilot":{"name":"CO-PILOT","tone":Color("62e08f")},
 "pirate":{"name":"PIRATE RADIO","tone":Color("ffbf4d")},
 "enemy":{"name":"ENEMY RADIO","tone":Color("ff6a55")}
}
const WIDE=356.
const SIZE=17
const GAP=.5
var queue=[]
var now={}
var left=0.
var wait=0.

func clear():
 queue.clear()
 now={}
 left=0.
 wait=0.

func say(channel:String,text:String,urgent=false):
 var line={"channel":channel,"text":text}
 if now==line or queue.has(line): return
 if urgent:
  queue.push_front(line)
  left=0.
  wait=0.
  now={}
 elif queue.size()<3: queue.append(line)

# Long enough to read twice.
static func span(text:String) -> float: return 2.6+text.length()*.062

func advance(dt:float):
 if not now.is_empty():
  left-=dt
  if left>0.: return
  now={}
  wait=GAP
 wait-=dt
 if wait>0. or queue.is_empty(): return
 now=queue.pop_front()
 left=span(now.text)

func draw(g,y:float):
 if now.is_empty(): return
 var spec:Dictionary=CHANNELS[now.channel]
 var words=TextParagraph.new()
 words.add_string(now.text,ThemeDB.fallback_font,SIZE)
 words.width=WIDE-34.
 var tall:float=words.get_size().y+41.
 var fade:float=clampf(minf(left,span(now.text)-left)*5.,0.,1.)
 var box=Rect2(32.,y,WIDE,tall)
 g.hud.draw_rect(box,Color(INK,INK.a*fade))
 g.hud.draw_rect(Rect2(box.position,Vector2(5.,tall)),Color(spec.tone,fade))
 g.label(box.position+Vector2(18.,22.),spec.name,13,Color(spec.tone,fade))
 # Three bars that move while somebody talks.
 for i in 4: g.hud.draw_rect(Rect2(box.end.x-38.+i*7.,box.position.y+21.,4.,-(3.+8.*absf(sin(left*9.+i*1.7)))),Color(spec.tone,.85*fade))
 words.draw(g.hud.get_canvas_item(),box.position+Vector2(18.,30.),Color(1.,1.,1.,fade))
