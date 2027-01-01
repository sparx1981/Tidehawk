# The four guns the pilot carries. Invented designs: no real maker's shapes or marks.
# Every gun's barrel lies along Z at height 0 and points to -Z.
import math
from smith import *

def rail(gun,z0,z1,y,group="body",stuff="black"):
    """A mounting rail: a base with teeth every centimetre."""
    gun.add(ease(plate([(z0,y-.004),(z1,y-.004),(z1,y+.0035),(z0,y+.0035)],-.0078,.0078),.0006),group,stuff)
    count=int((z1-z0)/.010)
    shape=[(-.0078,0.),(-.0106,.0028),(-.0106,.0042),(-.0082,.0066),(.0082,.0066),(.0106,.0042),(.0106,.0028),(.0078,0.)]
    def tooth(i):
        z=z0+.005+i*.010
        return ease(sections([[(x,y+.0030+h,z-.0026) for x,h in shape],[(x,y+.0030+h,z+.0026) for x,h in shape]]),.0005)
    gun.add(copies(tooth,count),group,stuff,count)

def screw(gun,p,r,out,group="body",stuff="steel",slot=True,deep=.0016):
    """A bolt head that faces out to one side (+1 right, -1 left)."""
    o=rod((p[0],p[1],p[2]),(p[0]+out*deep,p[1],p[2]),r,sides=14)
    if slot: cut(o,rod((p[0]+out*deep*.45,p[1],p[2]),(p[0]+out*deep*2,p[1],p[2]),r*.48,sides=6))
    gun.add(ease(o,r*.12),group,stuff)

def cartridge(gun,tip,r,long,neck,group,fat=None,turn=(0,0,0)):
    """A round with its nose at tip, pointing to -Z."""
    x,y,z=tip
    body=long*.66
    o=lathe([(z+long,r*.96),(z+long-.0012,r*.96),(z+long-.0016,r*.82),(z+long-.0024,r*.82),(z+long-.003,r),(z+long-body*.82,r*.97),(z+long-body,neck),(z+long-body-.004,neck)],(x,y),14)
    nose=lathe([(z+long-body-.003,neck*.93),(z+long*.20,neck*.90),(z+long*.08,neck*.55),(z,neck*.10)],(x,y),12)
    for k,s in ((o,"brass"),(nose,"copper")): gun.add(move(k,turn=turn,about=tip),group,s)

def grip(gun,rows,stuff="poly",group="body",power=2.5,sides=22):
    gun.add(ease(loft(smooth_stations(rows,13),sides=sides,power=power),.0016),group,stuff)

def trigger(gun,z,y,guard,group="body",stuff="steel",long=.022):
    """The blade, and the loop around it: guard = [front z, back z, drop]."""
    blade=[(0.,.004),(-.0055,0.),(-.0050,-.008),(-.0030,-.015),(-.0042,-long),(-.0014,-long-.001),(.0012,-.015),(.0008,-.007),(.0036,.001)]
    gun.add(ease(plate([(z+a,y+b) for a,b in blade],-.0034,.0034),.0008),"trigger","bright")
    a,b,drop=guard
    outer=[(a,0.),(a+.001,-drop*.72),(a+.007,-drop),(b-.016,-drop),(b-.004,-drop*.80),(b,-.002)]
    inner=[(z_+(.0030 if z_<(a+b)*.5 else -.0030),min(0.,h+(.0030 if h<-drop*.5 else 0.))) for z_,h in outer]
    gun.add(ease(plate([(p,y+q) for p,q in outer]+[(p,y+q) for p,q in reversed(inner)],-.0062,.0062),.0009),group,stuff)

# ---- Carbine ----

def rifle():
    g=Gun("rifle")
    # Upper receiver, with the port the empty cases fly out of.
    up=[(-.104,-.014),(.104,-.014),(.106,.006),(.098,.026),(-.104,.026)]
    o=plate(up,-.0165,.0165)
    cut(o,plate([(-.040,-.0085),(.028,-.0085),(.028,.0125),(-.040,.0125)],.0055,.03))
    g.add(ease(o,.0022,2),"body","black")
    g.add(ease(plate([(-.043,-.0125),(.031,-.0125),(.031,-.0095),(-.043,-.0095)],.0160,.0190),.0006),"body","black")
    g.add(ease(plate([(.032,-.010),(.052,-.008),(.040,.014),(.032,.016)],.0120,.0235),.0030,2),"body","black")      # Case deflector.
    g.add(ease(rod((.0135,.004,.060),(.0255,.002,.078),.0068,sides=16),.0012),"body","black")
    g.add(ease(rod((.0250,.0021,.0775),(.0285,.0015,.0825),.0052,sides=16),.0008),"body","steel")
    # Bolt in the port. It jumps back with every shot.
    bolt=lathe([(-.052,.0098),(.088,.0098)],(.0,.0022),18)
    cut(bolt,box((.011,.0022,-.020),(.006,.0045,.030)))
    g.add(ease(bolt,.0006),"bolt","bright")
    # Charging handle.
    g.add(ease(plate([(.050,.0185),(.112,.0185),(.112,.0245),(.050,.0245)],-.0060,.0060),.0008),"charge","steel")
    g.add(ease(plate([(.106,.0165),(.118,.0172),(.118,.0250),(.106,.0255)],-.0245,.0245),.0018),"charge","steel")
    # Lower receiver, with the well for the magazine.
    low=[(-.084,-.014),(.103,-.014),(.103,-.030),(.084,-.046),(.046,-.046),(.040,-.040),(-.016,-.040),(-.020,-.074),(-.083,-.064)]
    o=plate(low,-.0145,.0145)
    cut(o,plate([(-.0790,-.030),(-.0240,-.030),(-.0250,-.090),(-.0800,-.090)],-.0112,.0112))
    g.add(ease(o,.0016,2),"body","black")
    g.add(ease(plate([(-.0845,-.0595),(-.0185,-.0695),(-.0195,-.0755),(-.0845,-.0655)],-.0162,.0162),.0014),"body","black")     # Flared lip.
    o=plate([(-.0830,-.0590),(-.0200,-.0690),(-.0210,-.0800),(-.0830,-.0700)],-.0113,.0113)
    lip=g.parts[-1][0]
    cut(lip,o)
    for side in (-1,1):
        for z,y,r in ((-.072,-.021,.0042),(.088,-.023,.0042),(.018,-.027,.0026),(.040,-.029,.0026)): screw(g,(side*.0140,y,z),r,side,slot=r>.004)
    # Selector, magazine catch and bolt catch.
    for side in (-1,1):
        g.add(ease(rod((side*.0140,-.0265,.064),(side*.0172,-.0265,.064),.0050,sides=16),.0008),"body","steel")
        g.add(ease(move(plate([(.060,-.0290),(.078,-.0280),(.080,-.0265),(.078,-.0245),(.060,-.0240)],*sorted((side*.0165,side*.0200))),turn=(.35,0,0),about=(0.,-.0265,.064)),.0008),"body","steel")
    g.add(ease(rod((.0140,-.030,-.008),(.0178,-.030,-.008),.0055,sides=16),.0009),"body","steel")
    g.add(ease(plate([(-.014,-.032),(-.004,-.032),(-.003,-.016),(-.008,-.012),(-.015,-.016)],-.0182,-.0140),.0009),"body","steel")
    trigger(g,.022,-.040,(-.014,.050,.030),stuff="black")
    grip(g,[(.066,-.040,.0135,.0200,.10),(.070,-.056,.0138,.0205,.20),(.076,-.076,.0142,.0195,.30),(.083,-.100,.0146,.0198,.32),(.091,-.124,.0150,.0210,.30),(.098,-.146,.0152,.0225,.26),(.100,-.152,.0140,.0210,.26)])
    # Buffer tube and shoulder stock.
    g.add(ease(lathe([(.100,.0165),(.106,.0165),(.107,.0142),(.262,.0142)],(0.,.004),24),.0006),"body","black")
    nut=lathe([(.1065,.0182),(.1135,.0182)],(0.,.004),24)
    cut(nut,*[box((math.cos(a)*.0185,.004+math.sin(a)*.0185,.1135),(.0042,.0042,.008),(0,0,a)) for a in (0.,1.571,3.1416,4.712)])
    g.add(ease(nut,.0006),"body","steel")
    o=plate([(.172,.0235),(.300,.0235),(.306,.016),(.306,-.094),(.298,-.100),(.288,-.096),(.226,-.030),(.172,-.018)],-.0175,.0175)
    cut(o,plate([(.244,-.022),(.290,-.022),(.290,-.074)],-.03,.03))
    g.add(ease(o,.0040,2),"body","poly")
    g.add(ease(plate([(.3045,.020),(.315,.0175),(.317,-.040),(.314,-.098),(.3045,-.098)],-.0180,.0180),.0034,2),"body","rubber")
    for k in range(9): g.add(ease(box((0.,.008-k*.0115,.3165),(.0300,.0035,.0028)),.0008),"body","rubber")
    g.add(ease(plate([(.196,-.022),(.220,-.027),(.214,-.034),(.196,-.030)],-.0100,.0100),.0015),"body","black")
    # Handguard: eight sides, slots to cool the barrel.
    ring=lambda r,z,c=.38:[(r*x,r*y,z) for x,y in ((1.,c),(c,1.),(-c,1.),(-1.,c),(-1.,-c),(-c,-1.),(c,-1.),(1.,-c))]
    o=sections([ring(.0225,-.104),ring(.0225,-.338)])
    hole=lathe([(-.50,.0160),(.10,.0160)],sides=20)
    cut(o,hole)
    tools=[]
    for k in range(5):
        z=-.134-k*.041
        slot=[(z-.0150,-.0032),(z-.0135,-.0042),(z+.0135,-.0042),(z+.0150,-.0032),(z+.0150,.0032),(z+.0135,.0042),(z-.0135,.0042),(z-.0150,.0032)]
        tools.append(plate(slot,-.04,.04))
        for a in (.785,-.785): tools.append(move(plate(slot,-.04,.04),turn=(0,0,a)))
        tools.append(move(plate(slot,-.04,-.012),turn=(0,0,1.571)))
    cut(o,*tools)
    g.add(ease(o,.0010),"body","black")
    g.add(ease(lathe([(-.1035,.0236),(-.112,.0236)],(0.,0.),8,phase=.5),.0010),"body","black")
    rail(g,-.336,.094,.0235)
    # Barrel, gas tube and flash hider.
    g.add(lathe([(-.100,.0100),(-.330,.0100),(-.332,.0086),(-.440,.0086)],sides=20),"body","barrel")
    o=pipe([(-.434,.0098),(-.436,.0112),(-.486,.0112),(-.488,.0104)],.0052,sides=20)
    cut(o,*[box((math.cos(a)*.0112,math.sin(a)*.0112,-.466),(.0130,.0030,.030),(0,0,a)) for a in (i*math.pi/3+.52 for i in range(6))])
    g.add(ease(o,.0006),"body","steel")
    g.add(ease(lathe([(-.428,.0108),(-.433,.0108)],sides=6),.0007),"body","steel")
    # Fold-down sights, lying flat.
    for z in (-.310,.066):
        g.add(ease(plate([(z-.012,.0300),(z+.014,.0300),(z+.014,.0365),(z+.006,.0420),(z-.010,.0420),(z-.012,.0380)],-.0115,.0115),.0012),"body","poly")
    # Small dot sight on a tall foot.
    y=.0680
    g.add(ease(plate([(-.030,.0330),(.012,.0330),(.010,.0420),(.006,.0520),(-.024,.0520),(-.028,.0420)],-.0085,.0085),.0014),"body","black")
    g.add(ease(plate([(-.030,.0325),(.012,.0325),(.012,.0395),(-.030,.0395)],-.0125,.0125),.0012),"body","black")
    screw(g,(.0120,.0355,-.018),.0040,1);screw(g,(.0120,.0355,.001),.0040,1)
    o=pipe([(-.040,.0150),(-.038,.0162),(-.026,.0162),(-.025,.0152),(.010,.0152),(.011,.0160),(.021,.0160),(.023,.0148)],.0128,(0.,y),32)
    g.add(ease(o,.0005),"body","black")
    g.add(ease(plate([(-.024,.0505),(.008,.0505),(.008,.0560),(-.024,.0560)],-.0120,.0120),.0012),"body","black")
    g.add(ease(rod((0.,y+.0140,-.008),(0.,y+.0215,-.008),.0068,sides=18),.0010),"body","black")
    o=rod((.0140,y,-.008),(.0245,y,-.008),.0080,sides=18)
    g.add(ease(o,.0010),"body","black")
    screw(g,(.0243,y,-.008),.0052,1,stuff="steel")
    g.add(rod((0.,y,-.0335),(0.,y,-.0330),.0130,sides=24),"glass","glass")
    # Magazine: thirty rounds on a curve, ribbed plastic.
    rings=[]
    for k in range(13):
        t=k/12.;a=-.04+t*.36
        z=-.0515-.032*t*t*1.35;yy=-.034-.158*t
        deep=.0262
        c,s=math.cos(a),math.sin(a)
        rings.append([(x,yy+d*s,z+d*c) for x,d in ((-.0098,-deep),(.0098,-deep),(.0108,-deep+.004),(.0108,deep-.002),(.0098,deep),(-.0098,deep),(-.0108,deep-.002),(-.0108,-deep+.004))])
    g.add(ease(sections(rings),.0006),"mag","poly")
    for k in range(6):
        t=.34+k*.108;a=-.04+t*.36
        z=-.0515-.032*t*t*1.35;yy=-.034-.158*t
        g.add(ease(box((0.,yy,z),(.0236,.0040,.0480),(-a,0,0)),.0011),"mag","poly")
    a=.32
    g.add(ease(box((0.,-.1945,-.0950),(.0262,.0095,.0590),(-a,0,0)),.0020,2),"mag","poly")
    for side in (-1,1): cartridge(g,(side*.0036,-.0300-(side+1)*.0022,-.0760),.0046,.0490,.0031,"mag")
    return g

# ---- Quiet pistol ----

def pistol():
    g=Gun("pistol")
    # Slide.
    o=sections([[(x,y,z) for x,y in ((.0128,-.0105),(.0128,.0070),(.0092,.0128),(-.0092,.0128),(-.0128,.0070),(-.0128,-.0105))] for z in (-.118,.072)])
    tools=[plate([(-.034,-.002),(.006,-.002),(.006,.03),(-.034,.03)],.0015,.03)]
    for k in range(7): tools+=[move(plate([(0.,-.02),(.0016,-.02),(.0042,.02),(.0026,.02)],*x),by=(0,0,.038+k*.0044)) for x in ((.0119,.02),(-.02,-.0119))]
    for k in range(5): tools+=[move(plate([(0.,-.02),(.0016,-.02),(.0042,.02),(.0026,.02)],*x),by=(0,0,-.110+k*.0044)) for x in ((.0119,.02),(-.02,-.0119))]
    cut(o,*tools)
    g.add(ease(o,.0009),"slide","steel")
    g.add(ease(lathe([(-.036,.0074),(.008,.0074)],(0.,.0028),16),.0006),"body","bright")
    g.add(ease(plate([(-.0355,.0060),(.0070,.0060),(.0070,.0118),(-.0355,.0118)],-.0030,.0078),.0008),"body","bright")
    # Sights, tall enough to see over the suppressor.
    g.add(ease(plate([(-.108,.0120),(-.098,.0120),(-.099,.0235),(-.1065,.0235)],-.0019,.0019),.0005),"slide","steel")
    o=plate([(.052,.0120),(.066,.0120),(.065,.0235),(.055,.0235)],-.0105,.0105)
    cut(o,box((0.,.0235,.060),(.0044,.0110,.03)))
    g.add(ease(o,.0006),"slide","steel")
    g.add(rod((0.,.0196,-.0989),(0.,.0196,-.0982),.00155,sides=14),"slide","white")
    for side in (-1,1): g.add(rod((side*.0062,.0196,.0647),(side*.0062,.0196,.0656),.00155,sides=14),"slide","white")
    # Frame, with a short rail under the barrel.
    o=plate([(-.114,-.0110),(.066,-.0110),(.074,-.0150),(.078,-.0120),(.080,-.0165),(.068,-.0270),(-.020,-.0270),(-.030,-.0265),(-.112,-.0265)],-.0122,.0122)
    cut(o,*[box((0.,-.0270,-.100+k*.0110),(.04,.0060,.0052)) for k in range(5)])
    g.add(ease(o,.0013),"body","poly")
    trigger(g,-.004,-.0265,(-.046,.022,.0290),stuff="poly",long=.018)
    grip(g,[(.040,-.0200,.0138,.0235,.05),(.042,-.0330,.0146,.0232,.16),(.046,-.0520,.0150,.0238,.24),(.052,-.0760,.0152,.0240,.27),(.058,-.0980,.0154,.0246,.27),(.062,-.1120,.0158,.0262,.25),(.063,-.1180,.0154,.0258,.25)])
    # Controls.
    g.add(ease(plate([(-.010,-.0150),(.016,-.0150),(.018,-.0120),(-.008,-.0115)],-.0150,-.0118),.0007),"body","steel")
    g.add(ease(plate([(-.038,-.0180),(-.026,-.0180),(-.026,-.0140),(-.038,-.0140)],-.0145,-.0118),.0007),"body","steel")
    g.add(ease(rod((-.0135,-.0380,.022),(-.0166,-.0380,.022),.0042,sides=14),.0008),"body","poly")
    for side in (-1,1):
        for z,y in ((-.002,-.0200),(.034,-.0210)): screw(g,(side*.0118,y,z),.0020,side,slot=False,deep=.0010)
    # Suppressor.
    o=lathe([(-.116,.0066),(-.128,.0066)],(0.,.0008),16)
    g.add(o,"body","bright")
    o=pipe([(-.1240,.0146),(-.1255,.0158),(-.1400,.0158),(-.1410,.0150),(-.1425,.0150),(-.1435,.0160),(-.2590,.0160),(-.2610,.0146)],.0052,(0.,.0008),32)
    cut(o,*[box((math.cos(a)*.0162,.0008+math.sin(a)*.0162,-.1328),(.0022,.0018,.012),(0,0,a)) for a in (i*math.pi/8 for i in range(16))])
    g.add(ease(o,.0006),"body","black")
    # Magazine.
    rows=[]
    for k in range(6):
        t=k/5.
        y=-.016-.104*t;z=.0405+.0222*t;a=.25
        c,s=math.cos(a),math.sin(a)
        rows.append([(x,y-d*s,z+d*c) for x,d in pill((.0105,.0180),sides=12,power=4.)])
    g.add(ease(sections(rows),.0005),"mag","steel")
    g.add(ease(move(loft([(.0640,-.1175,.0158,.0270,.25),(.0655,-.1230,.0158,.0275,.25),(.0662,-.1262,.0140,.0255,.25)],power=3.2),by=(0,0,0)),.0010),"mag","poly")
    cartridge(g,(0.,-.0110,.0280),.0050,.0290,.0047,"mag",turn=(.18,0,0))
    return g

# ---- Pump shotgun ----

def shotgun():
    g=Gun("shotgun")
    # Receiver with a rounded back.
    o=plate([(-.118,-.0400),(.050,-.0400),(.074,-.0345),(.092,-.0200),(.096,.0000),(.088,.0190),(.060,.0270),(-.118,.0270)],-.0185,.0185)
    cut(o,plate([(-.070,-.0080),(.006,-.0080),(.006,.0150),(-.070,.0150)],.0060,.03),
        plate([(-.092,-.06),(-.016,-.06),(-.016,-.0340),(-.092,-.0340)],-.0115,.0115))
    g.add(ease(o,.0042,2),"body","steel")
    bolt=lathe([(-.086,.0118),(.030,.0118)],(0.,.0034),18)
    g.add(ease(bolt,.0008),"bolt","bright")
    g.add(ease(plate([(-.088,-.0376),(-.020,-.0362),(-.020,-.0342),(-.088,-.0352)],-.0108,.0108),.0006),"body","bright")          # Shell lifter.
    for side in (-1,1):
        for z,y in ((.022,-.0250),(-.008,-.0250)): screw(g,(side*.0182,y,z),.0036,side,slot=False)
    # Barrel, tube for the shells, and the clamp that holds them together.
    g.add(pipe([(-.110,.0150),(-.130,.0132),(-.180,.0118),(-.560,.0112),(-.562,.0108)],.0092,(0.,.0034),26),"body","barrel")
    g.add(lathe([(-.110,.0135),(-.480,.0135)],(0.,-.0245),24),"body","barrel")
    cap=lathe([(-.478,.0146),(-.508,.0146),(-.513,.0110)],(0.,-.0245),20)
    cut(cap,*[box((math.cos(a)*.0150,-.0245+math.sin(a)*.0150,-.494),(.0024,.0030,.022),(0,0,a)) for a in (i*math.pi/5 for i in range(10))])
    g.add(ease(cap,.0007),"body","steel")
    g.add(ease(plate([(-.470,-.0420),(-.452,-.0420),(-.452,.0170),(-.470,.0170)],-.0105,.0105),.0030,2),"body","steel")
    screw(g,(.0100,-.0105,-.461),.0036,1)
    # Ghost ring at the back, bright post in front.
    g.add(ease(plate([(.016,.0255),(.060,.0255),(.058,.0330),(.020,.0330)],-.0110,.0110),.0010),"body","steel")
    o=rod((0.,.0430,.048),(0.,.0430,.0535),.0098,sides=24)
    cut(o,rod((0.,.0430,.04),(0.,.0430,.06),.0062,sides=24))
    g.add(ease(o,.0006),"body","steel")
    for side in (-1,1): g.add(ease(plate([(.043,.0320),(.060,.0320),(.056,.0520),(.048,.0520)],*sorted((side*.0102,side*.0126))),.0008),"body","steel")
    g.add(ease(plate([(-.556,.0140),(-.520,.0140),(-.522,.0180),(-.536,.0420),(-.543,.0420),(-.552,.0200)],-.0024,.0024),.0006),"body","steel")
    g.add(rod((0.,.0400,-.546),(0.,.0400,-.528),.0016,sides=10),"body","red")
    # Wooden pump with finger grooves, on two action bars.
    rows=[]
    for k in range(37):
        t=k/36.;z=-.412+t*.160
        groove=.0016*(1. if .12<t<.88 and k%4 in (1,2) else 0.)
        swell=.0240+.0030*math.sin(t*math.pi)
        end=min(1.,min(t,1-t)*14.+.72)
        rows.append((z,(swell-groove)*end))
    rings=[[(r*1.02*math.cos(2*math.pi*i/24),-.0235+r*(.92 if math.sin(2*math.pi*i/24)>0 else 1.)*math.sin(2*math.pi*i/24)*.96,z) for i in range(24)] for z,r in rows]
    o=sections(rings)
    cut(o,lathe([(-.50,.0142),(-.10,.0142)],(0.,-.0245),20),box((0.,.0100,-.33),(.0250,.0340,.30)))
    g.add(ease(o,.0008,angle=40.),"pump","wood")
    for side in (-1,1): g.add(ease(plate([(-.262,-.0215),(-.060,-.0215),(-.060,-.0165),(-.262,-.0165)],*sorted((side*.0128,side*.0152))),.0005),"pump","bright")
    # Trigger group.
    g.add(ease(plate([(-.018,-.0390),(.062,-.0380),(.060,-.0450),(-.016,-.0450)],-.0110,.0110),.0012),"body","black")
    trigger(g,.020,-.0440,(-.016,.056,.0300),stuff="black")
    g.add(ease(rod((.0108,-.0415,-.006),(.0140,-.0415,-.006),.0040,sides=14),.0008),"body","red")
    # Walnut stock with a pistol grip wrist.
    stations=[(.066,-.0120,.0178,.0270,1.45),(.088,-.0230,.0172,.0250,1.28),(.112,-.0420,.0165,.0225,1.05),(.134,-.0580,.0168,.0240,1.08),(.170,-.0660,.0180,.0330,1.32),(.220,-.0680,.0190,.0440,1.45),(.280,-.0720,.0200,.0540,1.50),(.338,-.0760,.0205,.0620,1.53),(.342,-.0762,.0200,.0612,1.53)]
    g.add(ease(loft(smooth_stations(stations,22),sides=26,power=2.3),.0016),"body","wood")
    g.add(ease(loft([(.3420,-.0762,.0205,.0620,1.53),(.3600,-.0770,.0205,.0625,1.53),(.3640,-.0772,.0185,.0600,1.53)],sides=26,power=2.3),.0012),"body","rubber")
    g.add(ease(loft([(.3395,-.0761,.0207,.0623,1.53),(.3425,-.0762,.0207,.0623,1.53)],sides=26,power=2.3),.0003),"body","white")
    # Four spare shells on the left.
    g.add(ease(plate([(-.100,-.0200),(.010,-.0200),(.010,.0130),(-.100,.0130)],-.0220,-.0180),.0012),"body","poly")
    for k in range(4):
        z=-.087+k*.0280
        shell(g,(-.0315,-.0260,z),"body",upright=True)
        o=rod((-.0315,-.0120,z),(-.0315,.0050,z),.0122,sides=16)
        cut(o,rod((-.0315,-.03,z),(-.0315,.03,z),.0104,sides=16))
        g.add(ease(o,.0005),"body","poly")
    # One more, for the hand that loads.
    shell(g,(0.,0.,0.),"shell")
    return g

def shell(g,at,group,upright=False):
    """A cartridge of red plastic on a brass foot. Lies along Z, or stands up with its foot down."""
    brass=lathe([(.0300,.0110),(.0287,.0110),(.0285,.0101),(.0150,.0101)],sides=18)
    hull=lathe([(.0155,.0099),(-.0270,.0099),(-.0290,.0088),(-.0290,.0050),(-.0275,.0030)],sides=18)
    for o,stuff in ((brass,"brass"),(hull,"red")):
        if upright: move(o,turn=(math.pi/2,0,0));move(o,by=(0,.0300,0))
        g.add(move(o,by=at),group,stuff)

# ---- Long rifle ----

def longshot():
    g=Gun("longshot")
    # Chassis: one long side view in sand colour.
    o=plate([(-.400,-.0100),(.120,-.0100),(.128,-.0200),(.120,-.0420),(.046,-.0420),(.040,-.0480),(-.012,-.0480),(-.018,-.0560),(-.094,-.0560),(-.104,-.0430),(-.385,-.0360),(-.400,-.0260)],-.0200,.0200)
    cut(o,plate([(-.090,-.020),(-.022,-.020),(-.022,-.10),(-.090,-.10)],-.0125,.0125),
        *[plate([(z-.0160,-.0270),(z-.0130,-.0300),(z+.0130,-.0300),(z+.0160,-.0270),(z+.0160,-.0220),(z+.0130,-.0190),(z-.0130,-.0190),(z-.0160,-.0220)],*x) for z in (-.150,-.200,-.250,-.300,-.350) for x in ((-.03,-.0160),(.0160,.03))])
    g.add(ease(o,.0042,2),"body","tan")
    for side in (-1,1):
        for z in (.006,-.118): screw(g,(side*.0196,-.0300 if z>0 else -.0260,z),.0044,side)
    # Action, barrel with flutes, and muzzle brake.
    o=lathe([(-.120,.0168),(-.118,.0174),(.118,.0174),(.122,.0150)],(0.,.0020),28)
    cut(o,plate([(-.078,.0000),(-.004,.0000),(-.004,.0130),(-.078,.0130)],.0040,.03))
    g.add(ease(o,.0009),"body","black")
    o=lathe([(-.116,.0150),(-.190,.0140),(-.300,.0116),(-.690,.0104)],sides=24)
    cut(o,*[box((math.cos(a)*.0140,math.sin(a)*.0140,-.475),(.0052,.0030,.33),(0,0,a)) for a in (i*math.pi/3 for i in range(6))])
    g.add(ease(o,.0005),"body","steel")
    o=pipe([(-.686,.0118),(-.690,.0146),(-.760,.0146),(-.764,.0130)],.0060,sides=24)
    cut(o,*[box((0.,0.,z),(.05,.0140,.0090)) for z in (-.708,-.726,-.744)])
    g.add(ease(o,.0008),"body","steel")
    # Bolt: lift, pull, push, drop.
    o=lathe([(-.070,.0100),(.128,.0100),(.130,.0118),(.152,.0118),(.156,.0090)],(0.,.0020),20)
    g.add(ease(o,.0006),"bolt","bright")
    g.add(ease(rod((.0060,.0010,.104),(.0420,-.0150,.114),.0042,.0036,sides=12),.0004),"bolt","steel")
    o=move(lathe([(0.,.0045),(.0030,.0074),(.0130,.0092),(.0220,.0084),(.0250,.0050)],sides=18),turn=(0.,0,0))
    o.data.transform(Matrix.Translation((.0400,-.0142,.1135))@Vector((0,0,1)).rotation_difference(Vector((.0360,-.0160,.010))).to_matrix().to_4x4())
    g.add(ease(o,.0005),"bolt","poly")
    # Sight rail and telescope.
    rail(g,-.110,.110,.0210)
    y=.0640
    tube=[(-.205,.0262),(-.203,.0282),(-.150,.0282),(-.118,.0160),(-.112,.0152),(.076,.0152),(.082,.0170),(.098,.0206),(.142,.0206),(.145,.0190)]
    g.add(ease(pipe(tube,.0128,(0.,y),36),.0006),"body","black")
    for z0,r0,r1 in ((-.2045,.0125,.0264),(.1445,.0125,.0192)):        # Wide openings at both ends.
        pass
    g.add(ease(pipe([(.104,.0216),(.106,.0222),(.126,.0222),(.128,.0216)],.0200,(0.,y),24),.0006),"body","black")
    o=pipe([(.108,.0228),(.124,.0228)],.0210,(0.,y),24)
    cut(o,*[box((math.cos(a)*.0230,y+math.sin(a)*.0230,.116),(.0016,.0022,.03),(0,0,a)) for a in (i*math.pi/12 for i in range(24))])
    g.add(ease(o,.0003),"body","rubber")
    g.add(ease(plate([(-.030,y-.0170),(.022,y-.0170),(.022,y+.0170),(-.030,y+.0170)],-.0170,.0170),.0060,2),"body","black")
    for a,b,r in (((0.,y+.0160,-.004),(0.,y+.0360,-.004),.0118),((.0160,y,-.004),(.0340,y,-.004),.0112),((-.0160,y,-.004),(-.0300,y,-.004),.0122)):
        va,vb=Vector(a),Vector(b);d=(vb-va).normalized()
        o=rod(a,b,r,sides=24)
        other=Vector((0,0,1));third=d.cross(other)
        ridges=[]
        for i in range(16):
            t=i*math.pi/8;p=va+d*(vb-va).length*.70+(other*math.cos(t)+third*math.sin(t))*r
            ridges.append(rod(p-d*.0045,p+d*.03,.0011,sides=6))
        cut(o,*ridges)
        g.add(ease(o,.0008),"body","black")
        g.add(ease(rod(va-d*.002,va+d*.0030,r+.0016,sides=24),.0006),"body","black")
    for z in (-.070,.056):
        o=pipe([(z-.0090,.0192),(z+.0090,.0192)],.0150,(0.,y),28)
        g.add(ease(o,.0012),"body","black")
        g.add(ease(plate([(z-.0090,.0270),(z+.0090,.0270),(z+.0090,y-.0140),(z-.0090,y-.0140)],-.0125,.0125),.0016),"body","black")
        for side in (-1,1): g.add(ease(box((side*.0192,y,z),(.0060,.0130,.0180)),.0012),"body","black");screw(g,(side*.0200,.0330,z),.0036,side) if side>0 else None
        for s2 in (-.0045,.0045): g.add(ease(rod((.0192,y+.0060,z+s2),(.0192,y+.0085,z+s2),.0022,sides=10),.0004),"body","steel")
    g.add(rod((0.,y,-.1990),(0.,y,-.1984),.0262,sides=28),"glass","glass")
    g.add(rod((0.,y,.1400),(0.,y,.1406),.0190,sides=24),"glass","glass")
    trigger(g,.030,-.0420,(-.010,.060,.0300),stuff="black")
    grip(g,[(.080,-.038,.0150,.0230,.06),(.083,-.056,.0146,.0215,.12),(.087,-.078,.0150,.0205,.18),(.092,-.102,.0156,.0210,.20),(.097,-.126,.0160,.0222,.19),(.101,-.146,.0164,.0240,.16),(.102,-.152,.0154,.0228,.16)],stuff="poly")
    # Skeleton stock with a raised cheek rest.
    o=plate([(.112,-.0110),(.190,-.0100),(.330,-.0100),(.336,-.0180),(.336,-.1100),(.326,-.1180),(.300,-.1180),(.290,-.1080),(.180,-.0480),(.112,-.0410)],-.0170,.0170)
    cut(o,plate([(.196,-.0300),(.300,-.0300),(.300,-.0880)],-.03,.03))
    g.add(ease(o,.0050,2),"body","tan")
    g.add(ease(loft([(.170,.0100,.0165,.0130,1.571),(.176,.0110,.0190,.0140,1.571),(.290,.0110,.0190,.0140,1.571),(.296,.0100,.0165,.0130,1.571)],sides=20,power=3.),.0012),"body","rubber")
    for z in (.200,.266): g.add(ease(rod((0.,-.0200,z),(0.,.0060,z),.0045,sides=12),.0005),"body","steel")
    g.add(ease(plate([(.3345,-.0080),(.3520,-.0110),(.3555,-.0600),(.3520,-.1160),(.3345,-.1190)],-.0195,.0195),.0042,2),"body","rubber")
    # Bipod, folded forward under the barrel.
    g.add(ease(plate([(-.392,-.0350),(-.358,-.0370),(-.358,-.0520),(-.392,-.0500)],-.0180,.0180),.0020),"body","black")
    for side in (-1,1):
        g.add(ease(rod((side*.0170,-.0450,-.376),(side*.0200,-.0440,-.560),.0062,sides=12),.0006),"body","black")
        g.add(rod((side*.0200,-.0440,-.555),(side*.0210,-.0436,-.610),.0042,sides=12),"body","bright")
        g.add(ease(rod((side*.0210,-.0436,-.606),(side*.0214,-.0434,-.628),.0076,sides=12),.0012),"body","rubber")
    # Magazine for five rounds.
    o=plate([(-.0880,-.030),(-.0240,-.030),(-.0270,-.1060),(-.0920,-.0980)],-.0115,.0115)
    g.add(ease(o,.0016),"mag","steel")
    g.add(ease(plate([(-.0940,-.0960),(-.0240,-.1045),(-.0245,-.1120),(-.0945,-.1035)],-.0140,.0140),.0020),"mag","poly")
    for side in (-1,1): g.add(ease(plate([(-.0800,-.0600),(-.0340,-.0610),(-.0350,-.0650),(-.0805,-.0640)],*sorted((side*.0110,side*.0122))),.0004),"mag","steel")
    cartridge(g,(.0030,-.0260,-.0840),.0060,.0560,.0042,"mag")
    return g

ALL={"rifle":rifle,"pistol":pistol,"shotgun":shotgun,"longshot":longshot}
