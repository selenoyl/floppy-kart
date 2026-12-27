# Generates the karts of the Dummy Dome in karts/bodies/ and karts/stats/. Run from the repo: python3 ../gen_dome_karts.py "$PWD"
import os
from math import *
here=os.path.dirname(os.path.abspath(__file__)); G_=open(here+'/gen_karts.py').read()
__file__=here+'/gen_karts.py'; exec(G_[G_.index('import os,sys'):G_.index('# Dentissimo:')])
# TeamMarks swaps this for the color of the team, wherever it finds it
def team(s): return s.r('StandardMaterial3D',resource_name='"Team"',albedo_color='Color(0.95, 0.6, 0.12, 1)',roughness=.35)
def save(s,t,f): # what has the color of the team goes together, or welding would mix it with the rest
    id_=t.split('"')[1]; own={i for i,q in enumerate(s.sub) if f'material = SubResource("{id_}")' in q}
    s.n('Team','Node3D'); team_=s.nodes.pop(); out=[]
    for q in s.nodes:
        m_=q.split('mesh = SubResource("s'); is_=f'material_override = {t}' in q or len(m_)>1 and int(m_[1].split('"')[0]) in own
        out.append(q.replace('parent="."','parent="Team"',1) if is_ else q)
    s.nodes=out[:1]+[team_]+out[1:]; s.save(f'karts/bodies/{f}.tscn')
def pill(s,n,r,h,at,m,rx=0,rz=0,parent='.'): s.n(n,'MeshInstance3D',parent,transform=T(*at,rx=rx,rz=rz),mesh=s.r('CapsuleMesh',material=m,radius=r,height=h,radial_segments=12,rings=4))
def ring(s,n,r1,r2,at,m,rx=0,rz=0): s.n(n,'MeshInstance3D',transform=T(*at,rx=rx,rz=rz),mesh=s.r('TorusMesh',material=m,inner_radius=r1,outer_radius=r2,rings=20,ring_segments=8))
def ball(s,n,r,at,m): s.n(n,'MeshInstance3D',transform=T(*at),mesh=s.r('SphereMesh',material=m,radius=r,height=2*r,radial_segments=16,rings=8))
def cockpit(s,d,g,seat=(.6,.12,.5)):
    s.box('Floor',(.86,.06,1.1),(0,-.08,0),d); s.box('Seat',seat,(0,.03,.16),g); s.box('SeatBack',(.6,.6,.12),(0,.4,.38),g,rx=8)
def solids(s,nose,tail,sides=(.18,.5,.9)):
    s.solid('Floor',(.9,.1,1.8),(0,-.06,0))
    for x,n in((-.48,'Left'),(.48,'Right')): s.solid(n,sides,(x,.12,0))
    s.solid('Nose',*nose); s.solid('Tail',*tail)
steel=lambda s: s.r('StandardMaterial3D',albedo_color='Color(0.78, 0.8, 0.84, 1)',metallic=.1,roughness=.4,emission_enabled='true',emission='Color(0.13, 0.14, 0.16, 1)')
# The Boot
s=Scene(); s.n('Boot','Node3D',None); t=team(s); w=s.mat((.95,.94,.9),0,.5); d=s.mat((.08,.08,.09),0,.6); g=s.mat((.55,.57,.6),0,.9)
shell(s,'Toe','boot_toe',t); shell(s,'Heel','boot_heel',t); shell(s,'SideL','boot_side',t,(-.44,0,0)); shell(s,'SideR','boot_side',t,(.44,0,0)); shell(s,'Sole','boot_sole',w)
for i,(z,y) in enumerate(((-.92,.315),(-.78,.355),(-.64,.4),(-.5,.45))):
    s.box(f'LaceA{i}',(.42,.04,.045),(0,y,z),w,rx=18)
    for sx,n in((-1,'L'),(1,'R')): s.cyl(f'Eye{i}{n}',.035,.035,.03,(sx*.23,y-.02,z),d,rx=18)
s.box('Tongue',(.5,.3,.07),(0,.62,-.36),t,rx=-22); s.box('Label',(.24,.13,.02),(0,.66,-.41),w,rx=-22)
for sx,n in((-1,'L'),(1,'R')): # bows
    ring(s,'Bow'+n,.055,.085,(sx*.1,.53,-.5),w,rx=70); s.box('End'+n,(.03,.03,.2),(sx*.07,.44,-.62),w,rx=20)
    for i in range(2): s.box(f'Bar{i}{n}',(.02,.3,.1),(sx*.49,.17,-.62+i*.19),w,rx=-24)
    s.box('Collar'+n,(.12,.05,.44),(sx*.44,.49,.2),d,rx=-30)
s.box('CollarBack',(.56,.08,.12),(0,.87,.5),d); ring(s,'Loop',.07,.1,(0,.74,1.0),w,rz=90)
for i,(x,z) in enumerate(((-.2,-1.02),(.2,-1.02),(-.3,-.3),(.3,-.3),(-.3,.25),(.3,.25),(-.2,.98),(.2,.98))): s.cyl(f'Stud{i}',.055,.035,.1,(x,-.2,z),d)
cockpit(s,d,g); solids(s,((.94,.5,.84),(0,.14,-.78)),((.9,.95,.6),(0,.38,.72))); steering(s,.46,-.2,62,.3,d); save(s,t,'boot')
# The Keeper: all hands
s=Scene(); s.n('Keeper','Node3D',None); t=team(s); w=s.mat((.95,.94,.9),0,.5); d=s.mat((.08,.08,.09),0,.6); g=s.mat((.2,.21,.24),0,.8); y=s.mat((.98,.82,.15),0,.6); c=steel(s); hl=glows(s,(1,.95,.75),1.5); tl=glows(s,(1,.1,.08))
shell(s,'Nose','keeper_nose',t); shell(s,'Tail','keeper_tail',t)
for sx,n in((-1,'L'),(1,'R')):
    s.box('Door'+n,(.09,.5,.84),(sx*.45,.14,.02),t); s.box('DoorTop'+n,(.11,.05,.84),(sx*.45,.41,.02),w)
    s.cyl('Arm'+n,.06,.06,.46,(sx*.3,.16,-1.08),d,rx=90); s.cyl('Cuff'+n,.13,.15,.16,(sx*.31,.12,-1.3),t); s.box('Strap'+n,(.3,.05,.3),(sx*.31,.14,-1.3),d)
    s.box('Palm'+n,(.34,.3,.14),(sx*.31,.34,-1.3),w); s.box('Pad'+n,(.26,.2,.03),(sx*.31,.34,-1.38),y)
    for i in range(4): pill(s,f'Finger{i}{n}',.052,(.3,.36,.34,.27)[i],(sx*(.18+i*.088),.6,-1.3),w,rz=-sx*(i-1.5)*4)
    pill(s,'Thumb'+n,.055,.28,(sx*.09,.42,-1.31),w,rz=sx*38)
    s.cyl('Lamp'+n,.07,.07,.04,(sx*.36,.3,-.97),hl,rx=90); s.box('Light'+n,(.1,.14,.03),(sx*.36,.55,1.045),tl)
    s.box('Post'+n,(.06,.5,.06),(sx*.42,1.05,.5),d)
s.box('Crossbar',(.92,.07,.07),(0,1.32,.5),w); s.box('Stripe',(.99,.12,.5),(0,.62,.72),w); s.box('Bumper',(1.12,.14,.1),(0,-.03,1.1),c)
for i in range(4): s.box(f'NetA{i}',(.015,.44,.015),(-.27+i*.18,1.07,.5),w)
for i in range(2): s.box(f'NetB{i}',(.8,.015,.015),(0,.98+i*.16,.5),w)
cockpit(s,d,g); solids(s,((.96,.56,.66),(0,.17,-.66)),((.96,.98,.66),(0,.39,.72))); s.solid('Hands',(.98,.72,.2),(0,.4,-1.3)); s.solid('Bar',(.92,.5,.1),(0,1.07,.5)); steering(s,.52,-.24,58,.36,d); save(s,t,'keeper')
# The Whistle
s=Scene(); s.n('Whistle','Node3D',None); t=team(s); w=s.mat((.95,.94,.9),0,.5); d=s.mat((.08,.08,.09),0,.6); g=s.mat((.16,.17,.2),0,.8); c=steel(s); o=s.mat((.8,.55,.28),0,.9); r=s.mat((.12,.3,.2),0,.9)
shell(s,'Mouth','whistle_mouth',t); s.box('Slot',(.6,.09,.02),(0,.12,-1.195),d); s.box('Lip',(.8,.05,.1),(0,.265,-1.06),c)
for sx,n in((-1,'L'),(1,'R')):
    s.box('Side'+n,(.09,.44,.86),(sx*.41,.12,.04),t); s.box('SideTop'+n,(.12,.05,.9),(sx*.41,.36,.04),c)
    s.n('Drum'+n,'MeshInstance3D',transform=T(sx*.4,.36,.72,rz=90),mesh=s.r('CylinderMesh',material=t,top_radius=.46,bottom_radius=.46,height=.1,radial_segments=32,rings=1))
    ring(s,'Rim'+n,.41,.48,(sx*.45,.36,.72),c,rz=90); s.cyl('Cap'+n,.12,.12,.04,(sx*.46,.36,.72),c,rz=90)
# the drum between its sides, open at the top, where the pea is
for i in range(13):
    a=radians(62+i*24.5); s.n(f'Shell{i}','MeshInstance3D',transform=T(0,.36+.42*cos(a),.72+.42*sin(a),rx=degrees(a)),mesh=s.r('BoxMesh',material=t,size=V(.72,.05,.2)))
ball(s,'Pea',.2,(.08,.56,.7),o); ring(s,'Loop',.08,.12,(0,.36,1.24),c,rz=90)
cord=[(0,.26,1.25),(.03,.1,1.33),(.09,-.05,1.36),(.17,-.18,1.36)]
for i,((x,y_,z),(x2,y2,z2)) in enumerate(zip(cord,cord[1:])): s.cyl(f'Cord{i}',.03,.03,hypot(x2-x,y2-y_,z2-z)+.04,((x+x2)/2,(y_+y2)/2,(z+z2)/2),r,rx=degrees(atan2(z2-z,y2-y_))-180,rz=-degrees(atan2(x2-x,y_-y2))*-1)
ball(s,'Knot',.05,cord[-1],r)
s.box('Floor2',(.8,.06,.6),(0,-.09,.7),d)
cockpit(s,d,g,(.58,.12,.46)); solids(s,((.86,.44,.86),(0,.12,-.76)),((.9,.92,.88),(0,.36,.72)),(.14,.44,.9)); steering(s,.44,-.22,62,.3,d); save(s,t,'whistle')
# The Firework
s=Scene(); s.n('Firework','Node3D',None); t=team(s); w=s.mat((.95,.94,.9),0,.5); d=s.mat((.08,.08,.09),0,.6); g=s.mat((.16,.17,.2),0,.8); y=s.mat((.98,.8,.12),.1,.4); wood=s.mat((.72,.53,.32),0,.85); fire=glows(s,(1,.55,.1),2.0); c=steel(s)
shell(s,'Cone','firework_nose',y); shell(s,'Tube','firework_tube',t); shell(s,'Stripe','firework_stripe',w); shell(s,'Tail','firework_tail',t)
for sx,n in((-1,'L'),(1,'R')):
    s.box('Side'+n,(.1,.44,.86),(sx*.36,.12,.04),t); s.box('SideTop'+n,(.12,.05,.88),(sx*.36,.36,.04),w)
    s.box('Fin'+n,(.36,.04,.42),(sx*.5,.26,.92),y); s.box('FinTip'+n,(.04,.24,.46),(sx*.69,.26,.94),w)
    s.cyl('Burner'+n,.11,.14,.16,(sx*.17,.16,1.12),d,rx=90); s.cyl('Glow'+n,.1,.1,.02,(sx*.17,.16,1.2),fire,rx=90)
    for e,z in(('F',-.68),('B',.68)): s.box('Strut'+e+n,(.24,.06,.1),(sx*.42,-.1,z),c)
s.box('FinTop',(.04,.42,.42),(0,.82,.86),y); s.box('FinTopTip',(.06,.08,.46),(0,1.04,.88),w)
s.box('Stick',(.07,.07,1.3),(0,-.14,1.1),wood); s.cyl('Fuse',.02,.02,.2,(0,.44,1.15),wood,rx=60); ball(s,'Spark',.05,(0,.5,1.24),fire)
cockpit(s,d,g,(.54,.12,.46)); solids(s,((.76,.56,1.1),(0,.14,-.9)),((.86,.84,.66),(0,.3,.74)),(.14,.44,.9)); s.solid('Fins',(1.4,.24,.46),(0,.26,.93)); steering(s,.44,-.24,62,.3,d); save(s,t,'firework')
seat=dict(knee_bend=0.0,most_lean_back=0.16,most_lean_sideways=0.25)
st('boot','The Boot','boot',engine_pitch=1.0,seat=V(0,.13,.2),**seat,top_speed=25.0,acceleration=17.0,braking=34.0,turn_rate=2.6,steer_response=10.0,grip=36.0,mass=220.0,spring_frequency=2.3,spring_damping=0.5,lean=0.08,kick=1.2)
st('keeper','The Keeper','keeper',engine_pitch=0.7,seat=V(0,.13,.2),**seat,top_speed=22.5,acceleration=15.0,braking=34.0,turn_rate=2.5,steer_response=9.0,grip=36.0,mass=360.0,size=1.25,armor=0.35,spring_frequency=2.0,spring_damping=0.5,lean=0.08,kick=1.0)
st('whistle','The Whistle','whistle',engine_pitch=1.6,seat=V(0,.13,.2),**seat,top_speed=24.0,acceleration=23.0,braking=40.0,turn_rate=3.3,steer_response=13.0,grip=44.0,mass=130.0,hop=2.9,spring_frequency=2.7,spring_damping=0.45,lean=0.06,kick=0.95)
st('firework','The Firework','firework',engine_pitch=1.3,seat=V(0,.13,.2),**seat,top_speed=28.0,acceleration=15.0,braking=30.0,turn_rate=2.15,steer_response=8.5,grip=33.0,mass=180.0,boost_power=1.5,spring_frequency=2.4,spring_damping=0.5,lean=0.07,kick=1.05)
