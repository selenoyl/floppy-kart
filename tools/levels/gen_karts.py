# Generates the factory-built karts in karts/bodies/ and karts/stats/. Run from the repo: python3 ../gen_karts.py "$PWD"
import os,sys
from math import *
from PIL import Image
here=os.path.dirname(os.path.abspath(__file__)); G_=open(here+'/gen.py').read()
exec(G_[G_.index('import os,sys'):G_.index('# bathtub\n')]); exec(G_[G_.index('def st(f,name'):G_.index("st('office_chair'")])
def shell(s,n,f,m,at=(0,0,0),parent='.',ry=0): s.n(n,'MeshInstance3D',parent,transform=T(*at,ry=ry),mesh=s.e('ArrayMesh',f'res://karts/bodies/shells/{f}.res'),material_override=m)
def decal(s,f):
    im=Image.open(f'karts/bodies/{f}.png'); m=s.r('StandardMaterial3D',transparency=2,alpha_scissor_threshold=.5,albedo_texture=s.e('Texture2D',f'res://karts/bodies/{f}.png'),roughness=.5,texture_filter=5)
    def put(n,wide,at,rx=0,ry=0): s.n(n,'MeshInstance3D',transform=T(*at,rx=rx,ry=ry),cast_shadow=0,mesh=s.r('QuadMesh',material=m,size=f'Vector2({wide}, {round(wide*im.height/im.width,4)})'))
    return put
def glows(s,c,k=1.7): return s.r('StandardMaterial3D',shading_mode=0,albedo_color='Color(%s, 1)'%', '.join(str(round(q*k,3)) for q in c))
# Dentissimo: low, red and proud of it
s=Scene(); s.n('Dentissimo','Node3D',None); r=s.mat((.86,.05,.06),.1,.22); d=s.mat((.07,.07,.08),0,.5); w=s.mat((.95,.94,.9),0,.35); c=s.mat((.72,.74,.78),.7,.3); tan=s.mat((.62,.38,.2),0,.8)
shell(s,'Nose','dentissimo_nose',r); shell(s,'Tail','dentissimo_tail',r)
for sx,n in((-1,'L'),(1,'R')):
    shell(s,'Pod'+n,'dentissimo_pod',r,(sx*.44,0,0)); s.box('Inlet'+n,(.17,.18,.02),(sx*.44,.07,-.355),d)
    s.box('SideWall'+n,(.05,.34,.86),(sx*.31,.06,.02),r); s.box('Plate'+n,(.03,.2,.3),(sx*.66,-.04,-1.14),r); s.box('RearPlate'+n,(.03,.34,.36),(sx*.56,.78,1.0),r)
    s.box('WingPost'+n,(.04,.64,.12),(sx*.08,.57,.93),d); s.cyl('Pipe'+n,.05,.045,.46,(sx*.12,.12,.98),c,rx=84)
s.box('Floor',(.62,.06,1.0),(0,-.1,0),d); s.box('SeatBack',(.5,.5,.1),(0,.28,.4),tan,rx=10); s.box('Head',(.28,.18,.1),(0,.59,.44),tan)
s.box('FrontWing',(1.3,.03,.24),(0,-.09,-1.14),w); s.box('FrontFlap',(1.3,.025,.1),(0,-.03,-1.05),r,rx=20); s.box('RearWing',(1.12,.035,.26),(0,.88,.98),r,rx=8); s.box('RearFlap',(1.12,.17,.03),(0,.855,1.13),r)
shell(s,'Stripe','dentissimo_stripe',w)
steel=s.r('StandardMaterial3D',albedo_color='Color(0.78, 0.8, 0.84, 1)',metallic=.1,roughness=.45,emission_enabled='true',emission='Color(0.13, 0.14, 0.16, 1)')
arm=s.mat((.2,.21,.24),.3,.45)
for e,z in(('Front',-.68),('Back',.68)): # what the axles hang from: the body is too narrow for that
    s.box('Beam'+e,(.58,.07,.1),(0,-.02,z),steel)
    for sx,n in((-1,'L'),(1,'R')): s.box('Damper'+e+n,(.055,.2,.075),(sx*.24,-.1,z),steel)
    for sx,n in((-1,'L'),(1,'R')): # arms out in the open, high enough to see over the front wing
        for k,dz in enumerate((-.13,.13)): s.cyl(f'Arm{e}{n}{k}',.034,.034,.62,(sx*.32,.02,z+dz*.75),arm,rz=90-sx*17)
s.box('Lamp',(.1,.06,.03),(0,.17,1.09),glows(s,(1,.1,.08)))
p=decal(s,'dentissimo'); p('NameBack',.8,(0,.855,1.147)); p('NameL',.42,(-.594,.09,-.02),ry=-90); p('NameR',.42,(.594,.09,-.02),ry=90)
s.solid('Floor',(.9,.1,1.8),(0,-.06,0))
for x,n in((-.44,'Left'),(.44,'Right')): s.solid(n,(.3,.38,.76),(x,.09,0))
s.solid('Nose',(.56,.4,.7),(0,.09,-.72)); s.solid('Tail',(.56,.75,.5),(0,.28,.66)); s.solid('Wing',(1.14,.36,.36),(0,.8,1.0))
steering(s,.43,-.26,62,.5,d); s.save('karts/bodies/dentissimo.tscn')
# Brickwell: a truck, with bricks
s=Scene(); s.n('Brickwell','Node3D',None); b=s.mat((.1,.24,.5),.15,.3); d=s.mat((.08,.08,.09),0,.6); c=s.mat((.8,.82,.86),.75,.25); w=s.mat((.93,.92,.88),0,.4); br=s.mat((.7,.27,.17),0,.95); br2=s.mat((.6,.21,.13),0,.95); lea=s.mat((.36,.2,.12),0,.75)
shell(s,'Hood','brickwell_hood',b); shell(s,'Stripes','brickwell_stripes',w)
s.box('Grille',(.74,.24,.03),(0,.19,-1.0),d)
for i in range(4): s.box(f'Slat{i}',(.74,.022,.03),(0,.1+i*.06,-1.02),c)
s.box('Bumper',(1.3,.16,.12),(0,-.06,-1.1),c); s.box('BumperBack',(1.3,.14,.1),(0,-.04,1.12),c)
hl=glows(s,(1,.95,.75),1.5); tl=glows(s,(1,.1,.08))
for sx,n in((-1,'L'),(1,'R')):
    s.cyl('Light'+n,.085,.085,.05,(sx*.36,.2,-1.02),hl,rx=90); s.cyl('LightRim'+n,.105,.105,.04,(sx*.36,.2,-1.01),c,rx=90)
    shell(s,'FenderF'+n,'brickwell_fender',b,(sx*.62,0,-.68)); shell(s,'FenderB'+n,'brickwell_fender',b,(sx*.62,0,.68))
    s.box('Door'+n,(.07,.42,.82),(sx*.47,.17,.04),b); s.box('DoorTop'+n,(.1,.05,.82),(sx*.47,.39,.04),w); s.box('Step'+n,(.16,.05,.6),(sx*.6,-.1,0),c)
    s.box('Post'+n,(.05,.5,.05),(sx*.44,.68,-.32),b,rx=-14); s.box('Roll'+n,(.07,.95,.07),(sx*.4,.72,.52),c); s.box('Bed'+n,(.06,.34,.6),(sx*.47,.2,.8),b); s.box('Tail'+n,(.08,.14,.03),(sx*.4,.16,1.1),tl)
    s.cyl('Stack'+n,.045,.045,.75,(sx*.5,.72,.62),c)
s.box('PostTop',(.93,.05,.05),(0,.92,-.38),b); s.box('RollTop',(.87,.07,.07),(0,1.18,.52),c)
for i in range(4): s.cyl(f'Spot{i}',.065,.065,.06,(-.27+i*.18,1.28,.5),hl,rx=90); s.cyl(f'SpotRim{i}',.08,.07,.05,(-.27+i*.18,1.28,.53),d,rx=90)
s.box('Floor',(.94,.08,2.0),(0,-.04,.06),d); s.box('Bench',(.8,.12,.5),(0,.1,.2),lea); s.box('BenchBack',(.8,.55,.1),(0,.42,.45),lea,rx=8); s.box('Gate',(.94,.34,.06),(0,.2,1.08),b)
import random; random.seed(4)
for y in range(3):
    for i in range(4-(y==2)):
        for z in range(2): s.box(f'Brick{y}{i}{z}',(.19,.095,.22),(-.31+i*.207+(y%2)*.02+(y==2)*.1,.06+y*.1,.68+z*.24),(br,br2)[random.random()<.4],rx=random.uniform(-2,2))
p=decal(s,'brickwell'); p('NameBack',.7,(0,.22,1.115)); p('NameL',.62,(-.508,.2,.04),ry=-90); p('NameR',.62,(.508,.2,.04),ry=90)
s.solid('Floor',(1.0,.12,2.0),(0,-.04,0))
for x,n in((-.5,'Left'),(.5,'Right')): s.solid(n,(.14,.46,1.7),(x,.2,.2))
s.solid('Hood',(.96,.5,.7),(0,.2,-.7)); s.solid('Bed',(.95,.5,.62),(0,.2,.8)); s.solid('Roll',(.9,1.0,.1),(0,.74,.52)); s.solid('Bumper',(1.3,.18,.14),(0,-.05,-1.08))
steering(s,.62,-.27,52,.4,d); s.save('karts/bodies/brickwell.tscn')
# Amperator (called ohmy in the files): runs on a very long cord
s=Scene(); s.n('Ohmy','Node3D',None); w=s.mat((.93,.95,.97),.05,.16); d=s.mat((.08,.09,.11),0,.35); g=s.mat((.62,.66,.72),0,.7); cy=glows(s,(.25,.95,1),1.6); rl=glows(s,(1,.12,.2),1.5); o=s.mat((1,.5,.1),0,.6); c=s.mat((.85,.87,.9),.8,.25)
shell(s,'Nose','ohmy_nose',w); shell(s,'Tail','ohmy_tail',w); shell(s,'SideL','ohmy_side',w,(-.46,0,0)); shell(s,'SideR','ohmy_side',w,(.46,0,0))
s.box('Floor',(.86,.06,1.1),(0,-.08,0),d); s.box('Seat',(.62,.12,.5),(0,.03,.16),g); s.box('SeatBack',(.62,.62,.12),(0,.4,.38),g,rx=8); s.box('Head',(.3,.2,.1),(0,.77,.44),g)
s.box('LightF',(.62,.03,.05),(0,.21,-1.06),cy); s.box('LightB',(.5,.035,.05),(0,.4,.99),rl)
s.box('Tablet',(.5,.3,.03),(0,.56,-.44),d,rx=-18); s.box('Screen',(.46,.26,.01),(0,.561,-.423),glows(s,(.1,.3,.42),1.2),rx=-18); s.box('ScreenBar',(.3,.03,.01),(-.05,.6,-.427),cy,rx=-18); s.box('ScreenDot',(.05,.05,.01),(.15,.52,-.402),glows(s,(1,.25,.2)),rx=-18)
for sx,n in((-1,'L'),(1,'R')): s.box('Glow'+n,(.02,.025,.7),(sx*.565,-.05,0),cy)
cord=[(0,1.0),(-.02,1.2),(-.1,1.33),(-.24,1.38)]
for i,((y,z),(y2,z2)) in enumerate(zip(cord,cord[1:])): s.cyl(f'Cord{i}',.025,.025,hypot(y2-y,z2-z)+.025,(.16,(y+y2)/2,(z+z2)/2),o,rx=degrees(atan2(z2-z,y2-y)))
s.box('Plug',(.13,.14,.09),(.16,-.3,1.39),d,rx=-14)
for i in range(2): s.box(f'Prong{i}',(.02,.09,.03),(.13+i*.06,-.39,1.41),c,rx=-14)
p=decal(s,'ohmy'); p('NameBack',.52,(0,.27,1.1),rx=-28); p('NameL',.62,(-.566,.12,.0),ry=-90); p('NameR',.62,(.566,.12,.0),ry=90)
s.solid('Floor',(.9,.1,1.8),(0,-.06,0))
for x,n in((-.48,'Left'),(.48,'Right')): s.solid(n,(.18,.48,.9),(x,.12,0))
s.solid('Nose',(.94,.5,.7),(0,.14,-.72)); s.solid('Tail',(.9,.85,.56),(0,.32,.7))
steering(s,.44,-.22,62,.3,d); s.save('karts/bodies/ohmy.tscn')
st('dentissimo','Dentissimo','dentissimo',engine_pitch=1.25,seat=V(0,.03,.2),knee_bend=0.0,most_lean_back=0.2,most_lean_sideways=0.2,top_speed=29.0,acceleration=13.0,braking=34.0,turn_rate=2.3,steer_response=11.0,grip=36.0,mass=170.0,spring_frequency=2.8,spring_damping=0.55,lean=0.05)
st('brickwell','Brickwell','brickwell',engine_pitch=0.65,seat=V(0,.22,.18),knee_bend=1.0,most_lean_back=0.12,most_lean_sideways=0.3,top_speed=27.0,acceleration=13.0,braking=28.0,turn_rate=2.2,steer_response=7.5,grip=33.0,mass=420.0,armor=0.35,spring_frequency=1.8,spring_damping=0.4,lean=0.15)
st('ohmy','Amperator','ohmy',engine_pitch=1.0,is_electric='true',seat=V(0,.13,.2),knee_bend=0.0,most_lean_back=0.16,most_lean_sideways=0.25,top_speed=26.0,acceleration=21.0,braking=34.0,turn_rate=2.6,steer_response=11.0,grip=35.0,mass=230.0,spring_frequency=2.3,spring_damping=0.5,lean=0.08)
# billboards for them, to stand beside a road
for f in('dentissimo','brickwell','ohmy'):
    s=Scene(); s.n('Billboard','Node3D',None); w=s.mat((.93,.92,.88),0,.5); k=s.mat((.2,.22,.25),.3,.6)
    s.box('Frame',(12.5,6.5,.3),(0,6.2,-.1),w); s.box('Back',(12.1,6.1,.1),(0,6.2,-.28),k); s.box('Walk',(12.5,.12,1.0),(0,2.9,.35),k)
    for x,n in((-4,'L'),(4,'R')):
        s.box('Post'+n,(.55,10,.55),(x,3.4,-.6),k); s.n('Body'+n,'StaticBody3D',transform=T(x,3.4,-.6)); s.n('Shape','CollisionShape3D','Body'+n,shape=s.r('BoxShape3D',size=V(.55,10,.55)))
    s.n('Sign','StaticBody3D',transform=T(0,6.2,-.1)); s.n('Shape','CollisionShape3D','Sign',shape=s.r('BoxShape3D',size=V(12.5,6.5,.4)))
    s.n('Picture','MeshInstance3D',transform=T(0,6.2,.06),cast_shadow=0,mesh=s.r('QuadMesh',material=s.r('StandardMaterial3D',albedo_texture=s.e('Texture2D',f'res://ads/{f}.png'),roughness=.6,texture_filter=5),size='Vector2(12, 6)')); s.save(f'ads/billboard_{f}.tscn')
