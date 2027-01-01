# One-off generator for the hand-placeable scenes; output is what gets committed.
import os,sys
os.chdir(sys.argv[1])
class Scene:
    def __init__(s): s.ext=[];s.sub=[];s.nodes=[];s.mats={};s.boxes={}
    def e(s,t,p): s.ext.append(f'[ext_resource type="{t}" path="{p}" id="e{len(s.ext)}"]'); return f'ExtResource("e{len(s.ext)-1}")'
    def r(s,t,**k):
        i=f's{len(s.sub)}'; s.sub.append(f'[sub_resource type="{t}" id="{i}"]\n'+''.join(f'{a} = {b}\n' for a,b in k.items())); return f'SubResource("{i}")'
    def n(s,name,typ=None,parent='.',inst=None,**k):
        h=f'[node name="{name}"'+(f' type="{typ}"' if typ else '')+(f' parent="{parent}"' if parent is not None else '')+(f' instance={inst}' if inst else '')+']'
        s.nodes.append(h+'\n'+''.join(f'{a} = {b}\n' for a,b in k.items()))
    def mat(s,c,metal=0,rough=.7):
        key=(c,metal,rough)
        if key not in s.mats: s.mats[key]=s.r('StandardMaterial3D',albedo_color='Color(%s, 1)'%', '.join(map(str,c)),metallic=metal,roughness=rough)
        return s.mats[key]
    def box(s,name,size,pos,m,rx=0,parent='.'):
        s.n(name,'MeshInstance3D',parent,transform=T(*pos,rx=rx),mesh=s.r('BoxMesh',material=m,size=V(*size)))
    def cyl(s,name,r1,r2,h,pos,m,rx=0,rz=0,parent='.'):
        s.n(name,'MeshInstance3D',parent,transform=T(*pos,rx=rx,rz=rz),mesh=s.r('CylinderMesh',material=m,top_radius=r1,bottom_radius=r2,height=h,radial_segments=12,rings=1))
    def solid(s,name,size,pos,rx=0):
        s.n('Solid'+name,'CollisionShape3D',transform=T(*pos,rx=rx),shape=s.r('BoxShape3D',size=V(*size)))
    def save(s,p):
        open(p,'w').write('[gd_scene format=3]\n\n'+'\n'.join(s.ext)+('\n\n' if s.ext else '')+'\n'.join(s.sub)+'\n'+'\n'.join(s.nodes))
from math import sin,cos,pi,atan2
# A weak light from the front and low down, without shadows, so the dark side of things still has shape.
def fill(s,yaw,energy,c): s.n('Fill','DirectionalLight3D',transform=T(0,8,0,rx=-12,ry=yaw),light_color='Color(%s, %s, %s, 1)'%c,light_energy=energy,light_specular=0.0)
def sound(s,name,f,parent='.',db=0,far=60,size=6,flat=False):
    st=s.e('AudioStream',f'res://sounds/{f}.wav') if f else None; k={'stream':st} if st else {}
    if flat: s.n(name,'AudioStreamPlayer',parent,volume_db=float(db),**k)
    else: s.n(name,'AudioStreamPlayer3D',parent,volume_db=float(db),unit_size=float(size),max_distance=float(far),**k)
def V(*a): return 'Vector3(%s)'%', '.join(f'{x:g}' for x in a)
def puff(s,n,parent,col,amount,life,size,v0,v1,spread,grav=(0,0,0),**k):
    m=s.r('SphereMesh',radius=size/2,height=size,radial_segments=6,rings=3,material=s.r('StandardMaterial3D',shading_mode=0,vertex_color_use_as_albedo='true'))
    s.n(n,'CPUParticles3D',parent,emitting='false',cast_shadow=0,amount=amount,lifetime=life,local_coords='false',mesh=m,direction=V(0,1,0),spread=float(spread),gravity=V(*grav),initial_velocity_min=float(v0),initial_velocity_max=float(v1),scale_amount_curve=s.r('Curve',_data='[Vector2(0, 0.6), 0.0, 0.0, 0, 0, Vector2(1, 0), 0.0, 0.0, 0, 0]',point_count=2),color='Color(%s, 1)'%', '.join(map(str,col)),**k)
def Tt(x,y,z,pitch,yaw): return T(x,y,z,rx=pitch,ry=yaw)
def T(x,y,z,rx=0,rz=0,ry=0):
    a,b,g=rx*pi/180,ry*pi/180,rz*pi/180
    X=[[1,0,0],[0,cos(a),-sin(a)],[0,sin(a),cos(a)]];Y=[[cos(b),0,sin(b)],[0,1,0],[-sin(b),0,cos(b)]];Z=[[cos(g),-sin(g),0],[sin(g),cos(g),0],[0,0,1]]
    m=lambda A,B:[[sum(A[i][k]*B[k][j] for k in range(3)) for j in range(3)] for i in range(3)]
    M=m(Y,m(X,Z)); return 'Transform3D(%s)'%', '.join(f'{round(v,5)+0:g}' for v in [*M[0],*M[1],*M[2],x,y,z])
def steering(s,y,z,tilt,column,m): # a wheel where the hands are, facing the driver, on a pole away from it
    k_=s.mat((.07,.07,.08),0,.5); s.n('Steering','Node3D',transform=T(0,y,z,rx=tilt))
    s.n('Rim','MeshInstance3D','Steering',mesh=s.r('TorusMesh',material=k_,inner_radius=.165,outer_radius=.205,rings=20,ring_segments=8))
    s.cyl('Hub',.05,.06,.05,(0,-.015,0),m,parent='Steering'); s.box('SpokeA',(.34,.02,.035),(0,-.01,0),m,parent='Steering'); s.box('SpokeB',(.035,.02,.17),(0,-.01,.09),m,parent='Steering')
    a=tilt*pi/180; s.cyl('Column',.028,.028,column,(0,y-cos(a)*column/2,z-sin(a)*column/2),m,rx=tilt)
# bathtub
s=Scene(); s.n('Bathtub','Node3D',None); w=s.mat((.93,.93,.9),0,.25); g=s.mat((.85,.65,.2),.8,.3); d=s.mat((.95,.4,.1))
s.box('Floor',(1.0,.1,1.7),(0,0,0),w)
for x,n in((-.52,'Left'),(.52,'Right')): s.box(n,(.1,.5,1.8),(x,.22,0),w); s.box(n+'Rim',(.18,.07,1.96),(x,.49,0),w)
s.box('Front',(1.0,.5,.1),(0,.22,-.88),w);s.box('Back',(1.0,.62,.1),(0,.28,.88),w)
s.box('FrontRim',(1.2,.07,.18),(0,.49,-.9),w);s.box('BackRim',(1.2,.07,.18),(0,.61,.9),w)
s.cyl('TapPipe',.045,.045,.35,(0,.65,-.9),g);s.cyl('TapSpout',.045,.045,.3,(0,.8,-.77),g,rx=90)
s.cyl('TapHot',.07,.07,.08,(-.25,.57,-.9),g);s.cyl('TapCold',.07,.07,.08,(.25,.57,-.9),g)
s.box('Stripe',(1.16,.12,.4),(0,.18,.2),d)
s.solid('Floor',(1.0,.1,1.7),(0,0,0))
for x,n in((-.52,'Left'),(.52,'Right')): s.solid(n,(.16,.56,1.9),(x,.25,0))
s.solid('Front',(1.1,.6,.18),(0,.25,-.88)); s.solid('Back',(1.1,.7,.18),(0,.3,.88)); s.solid('Taps',(.6,.35,.2),(0,.7,-.88))
steering(s,.44,-.24,62,.66,g); s.save('karts/bodies/bathtub.tscn')
# trolley
s=Scene(); s.n('ShoppingTrolley','Node3D',None); m=s.mat((.7,.73,.77),.7,.35); r=s.mat((.85,.1,.12))
s.box('Base',(.85,.08,1.5),(0,0,0),m)
for i in range(4):
    y=.2+i*.2
    for x,n in((-.45,'L'),(.45,'R')): s.box(f'Rail{n}{i}',(.035,.035,1.5),(x,y,0),m)
    s.box(f'RailF{i}',(.9,.035,.035),(0,y,-.75),m)
    s.box(f'RailB{i}',(.9,.035,.035),(0,y,.75),m)
for i in range(6):
    z=-.75+i*.3
    for x,n in((-.45,'L'),(.45,'R')): s.box(f'Post{n}{i}',(.03,.8,.03),(x,.42,z),m)
for i in range(1,4): s.box(f'PostF{i}',(.03,.8,.03),(-.45+i*.225,.42,-.75),m)
s.box('HandleL',(.04,.04,.3),(-.45,.86,.88),m);s.box('HandleR',(.04,.04,.3),(.45,.86,.88),m)
s.cyl('Handle',.05,.05,1.0,(0,.86,1.02),r,rz=90)
s.solid('Floor',(.9,.1,1.5),(0,0,0))
for x,n in((-.45,'Left'),(.45,'Right')): s.solid(n,(.08,.85,1.5),(x,.42,0))
s.solid('Front',(.9,.85,.08),(0,.42,-.75)); s.solid('Back',(.9,.85,.08),(0,.42,.75)); s.solid('Handle',(1.0,.1,.32),(0,.86,.92))
steering(s,.445,-.36,58,.44,m); s.save('karts/bodies/shopping_trolley.tscn')
# office chair
s=Scene(); s.n('OfficeChair','Node3D',None); b=s.mat((.13,.16,.22)); m=s.mat((.6,.6,.62),.7,.35); e=s.mat((.85,.1,.12))
s.box('FrameLong',(.12,.1,1.7),(0,0,0),m);s.box('FrameFront',(1.1,.1,.12),(0,0,-.62),m);s.box('FrameBack',(1.1,.1,.12),(0,0,.62),m)
s.cyl('Post',.07,.07,.3,(0,.17,0),m);s.box('Seat',(.8,.16,.75),(0,.38,0),b);s.box('Backrest',(.75,.85,.13),(0,.95,.42),b,rx=8)
for x,n in((-.45,'L'),(.45,'R')): s.box('Arm'+n,(.1,.06,.5),(x,.68,.05),b);s.box('ArmPost'+n,(.05,.32,.05),(x,.53,.05),m)
s.box('Engine',(.5,.34,.36),(0,.24,.8),e);s.cyl('ExhaustL',.05,.05,.4,(-.15,.45,.95),m,rx=60);s.cyl('ExhaustR',.05,.05,.4,(.15,.45,.95),m,rx=60)
s.solid('Frame',(1.1,.12,1.7),(0,0,0)); s.solid('Seat',(.8,.42,.75),(0,.26,0)); s.solid('Backrest',(.75,.85,.16),(0,.95,.42),8)
for x,n in((-.45,'Left'),(.45,'Right')): s.solid('Arm'+n,(.1,.35,.5),(x,.54,.05))
s.solid('Engine',(.5,.5,.5),(0,.28,.85))
steering(s,.845,-.6,28,.9,m); s.box('Nose',(.12,.1,.24),(0,0,-.95),m); s.save('karts/bodies/office_chair.tscn')
# stats
def st(f,name,body,**k):
    open(f'karts/stats/{f}.tres','w').write(f'[gd_resource type="Resource" script_class="KartStats" format=3]\n\n[ext_resource type="Script" path="res://karts/kart_stats.gd" id="1"]\n[ext_resource type="PackedScene" path="res://karts/bodies/{body}.tscn" id="2"]\n\n[resource]\nscript = ExtResource("1")\ndisplay_name = "{name}"\nbody_scene = ExtResource("2")\n'+''.join(f'{a} = {b}\n' for a,b in k.items()))
st('office_chair','Office Chair','office_chair')
st('bathtub','Bathtub','bathtub',engine_pitch=0.72,seat=V(0,.06,.3),knee_bend=0.0,most_lean_back=0.3,most_lean_sideways=0.35,top_speed=28.0,acceleration=9.0,braking=22.0,turn_rate=1.9,steer_response=6.0,grip=29.0,mass=320.0,spring_frequency=1.6,spring_damping=0.35,lean=0.16)
st('shopping_trolley','Shopping Trolley','shopping_trolley',engine_pitch=1.35,seat=V(0,.05,.18),knee_bend=0.0,most_lean_back=0.16,most_lean_sideways=0.13,top_speed=21.0,acceleration=20.0,braking=34.0,turn_rate=3.0,high_speed_turn=0.6,steer_response=12.0,grip=40.0,mass=110.0,spring_frequency=2.8,spring_damping=0.35)
st('humvee','Humvee','humvee',engine_pitch=0.62,seat=V(0,.2,.32),knee_bend=0.0,most_lean_back=0.14,most_lean_sideways=0.3,top_speed=26.0,acceleration=13.0,braking=28.0,turn_rate=2.1,steer_response=7.0,grip=32.0,mass=430.0,spring_frequency=1.8,spring_damping=0.4,lean=0.14,size=1.5,gun=1,turret_speed=7.0,armor=0.35)
st('tank','Tank','tank',engine_pitch=0.42,seat=V(0,.55,.22),knee_bend=0.0,most_lean_back=0.3,most_lean_sideways=0.3,top_speed=17.0,reverse_speed=9.0,acceleration=10.0,braking=26.0,turn_rate=1.9,high_speed_turn=0.85,steer_response=7.0,grip=60.0,mass=1500.0,hop=0.6,spring_frequency=2.2,spring_damping=0.6,lean=0.05,size=1.9,gun=2,turret_speed=1.7,armor=0.85,has_treads='true')
# kart
s=Scene(); sc=s.e('Script','res://karts/kart.gd'); of=s.e('Resource','res://karts/stats/office_chair.tres')
pm=s.r('PhysicsMaterial',friction=0.3,bounce=0.25); tyre=s.mat((.08,.08,.09)); hub=s.mat((.9,.8,.15))
sh=s.r('ConvexPolygonShape3D',points='PackedVector3Array(%s)'%', '.join(f'{x}, {y}, {z}' for y in(-.3,.3) for x,z in((.75,.72),(.75,-.72),(.5,-1),(-.5,-1),(-.75,-.72),(-.75,.72),(-.5,1),(.5,1)))); tm=s.r('CylinderMesh',material=tyre,top_radius=.28,bottom_radius=.28,height=.2,radial_segments=14,rings=1); hm=s.r('BoxMesh',material=hub,size=V(.22,.3,.1))
s.n('Kart','RigidBody3D',None,max_contacts_reported=8,physics_material_override=pm,center_of_mass_mode=1,center_of_mass=V(0,0,0),collision_layer=2,collision_mask=3,continuous_cd='true',can_sleep='false',script=sc,stats=of)
s.n('Shape','CollisionShape3D',transform=T(0,.22,0),shape=sh)
for n,x,z in(('FrontLeft',-.62,-.68),('FrontRight',.62,-.68),('BackLeft',-.62,.68),('BackRight',.62,.68)):
    s.n(n,'RayCast3D',transform=T(x,.2,z),target_position=V(0,-.73,0))
    s.n('Visual','Node3D',n,transform=T(0,-.4,0))
    s.n('Tire','MeshInstance3D',n+'/Visual',transform=T(0,0,0,rz=90),mesh=tm); s.n('Hub','MeshInstance3D',n+'/Visual',mesh=hm)
for n in('Front','Back'): s.n('Axle'+n,'MeshInstance3D',transform=T(0,-.2,-.68 if n=='Front' else .68),cast_shadow=0,visibility_range_end=45.0,mesh=s.e('ArrayMesh','res://karts/axle.res'))
s.n('Shell','AnimatableBody3D',collision_layer=16,collision_mask=0,sync_to_physics='false',physics_material_override=pm)
ws=s.r('CylinderShape3D',radius=.24,height=.2)
for n,x,z in(('FrontLeft',-.62,-.68),('FrontRight',.62,-.68),('BackLeft',-.62,.68),('BackRight',.62,.68)): s.n('Wheel'+n,'CollisionShape3D','Shell',transform=T(x,-.13,z,rz=90),shape=ws)
sm=s.r('BoxMesh',material=s.r('StandardMaterial3D',shading_mode=0,vertex_color_use_as_albedo='true'),size=V(.09,.09,.09))
for n,x in(('Left',-.62),('Right',.62)): s.n('Sparks'+n,'CPUParticles3D',transform=T(x,-.25,.95),emitting='false',amount=14,lifetime=.35,local_coords='false',mesh=sm,direction=V(0,.6,1),spread=25.0,initial_velocity_min=2.0,initial_velocity_max=5.0)
s.n('ScrapeSparks','CPUParticles3D',emitting='false',amount=70,lifetime=.4,local_coords='false',mesh=s.r('BoxMesh',material=s.r('StandardMaterial3D',shading_mode=0,vertex_color_use_as_albedo='true'),size=V(.08,.08,.08)),direction=V(0,1,0),spread=32.0,initial_velocity_min=3.0,initial_velocity_max=8.0,gravity=V(0,-16,0),color='Color(2.2, 1.5, 0.5, 1)',color_ramp=s.r('Gradient',offsets='PackedFloat32Array(0, 0.5, 1)',colors='PackedColorArray(1, 1, 1, 1, 1, 0.6, 0.3, 1, 0.5, 0.1, 0.05, 1)'))
s.n('Halo','MeshInstance3D',transform=T(0,.55,.05),visible='false',cast_shadow=0,mesh=s.r('SphereMesh',radius=1.0,height=2.0,radial_segments=24,rings=12,material=s.r('ShaderMaterial',shader=s.e('Shader','res://levels/glow.gdshader'),**{'shader_parameter/is_halo':'true','shader_parameter/strength':1.4})))
s.n('Sounds','Node3D',script=s.e('Script','res://karts/kart_sounds.gd'))
for n,f in(('Engine','engine'),('Skid','skid'),('Scrape','scrape'),('Treads','treads'),('Boost','boost'),('Crash','crash')): sound(s,n,f,'Sounds',-3 if n=='Boost' else 0)
KE='Effects'; s.n(KE,'Node3D',script=s.e('Script','res://karts/kart_effects.gd')); one={'one_shot':'true','explosiveness':1.0}
puff(s,'Dust',KE,(.86,.82,.74),26,.7,.55,3,6.5,88,(0,1.5,0),position=V(0,-.3,0),**one)
rainbow=s.r('Gradient',offsets='PackedFloat32Array(0, 0.25, 0.5, 0.75, 1)',colors='PackedColorArray(1, 0.25, 0.3, 1, 1, 0.85, 0.15, 1, 0.3, 0.9, 0.4, 1, 0.25, 0.65, 1, 1, 0.9, 0.35, 1, 1)')
puff(s,'Confetti',KE,(1,1,1),46,1.5,.1,4,9,50,(0,-7,0),position=V(0,.4,0),color_initial_ramp=rainbow,angular_velocity_max=400.0,**one); puff(s,'Stars',KE,(1,.85,.15),14,.7,.1,3,6,80,(0,-3,0),position=V(0,.8,0),**one); puff(s,'Nuts',KE,(.55,.56,.6),22,1.1,.12,4,9,60,(0,-18,0),position=V(0,.3,0),**one)
for q,x in(('Left',-.62),('Right',.62)):
    puff(s,'Smoke'+q,KE,(.88,.88,.9),22,.7,.42,.4,1.4,40,(0,1.2,0),position=V(x,-.3,.8))
    puff(s,'Flame'+q,KE,(1,.5,.1),26,.28,.3,5,9,9,position=V(x*.55,.05,1.0)); s.nodes[-1]=s.nodes[-1].replace('direction = Vector3(0, 1, 0)','direction = Vector3(0, 0.05, 1)')
sound(s,'Fixed','fixed','Sounds',-4)
s.save('karts/kart.tscn')
s=Scene(); tyre=s.mat((.08,.08,.09)); hub=s.mat((.9,.8,.15))
s.n('LooseWheel','RigidBody3D',None,mass=8.0,collision_layer=0,collision_mask=1,continuous_cd='true',physics_material_override=s.r('PhysicsMaterial',friction=0.5,bounce=0.72),script=s.e('Script','res://karts/loose_wheel.gd'))
s.n('Shape','CollisionShape3D',transform=T(0,0,0,rz=90),shape=s.r('CylinderShape3D',radius=.28,height=.2))
s.n('Tire','MeshInstance3D',transform=T(0,0,0,rz=90),mesh=s.r('CylinderMesh',material=tyre,top_radius=.28,bottom_radius=.28,height=.2,radial_segments=14,rings=1)); s.n('Hub','MeshInstance3D',mesh=s.r('BoxMesh',material=hub,size=V(.22,.3,.1)))
s.save('karts/loose_wheel.tscn')
# cone
s=Scene(); o=s.mat((1,.4,.05)); w=s.mat((.95,.95,.95))
s.n('Cone','RigidBody3D',None,script=s.e('Script','res://levels/loose_thing.gd'),collision_layer=32,collision_mask=63,mass=3.0); s.nodes[-1]=s.nodes[-1].replace('type="RigidBody3D"]','type="RigidBody3D" groups=["props"]]'); s.box('Base',(.5,.06,.5),(0,.03,0),o); s.cyl('Body',.04,.19,.7,(0,.4,0),o); s.cyl('Band',.1,.135,.16,(0,.45,0),w)
s.n('Shape','CollisionShape3D',transform=T(0,.03,0),shape=s.r('BoxShape3D',size=V(.5,.06,.5)))
s.n('BodyShape','CollisionShape3D',transform=T(0,.4,0),shape=s.r('CylinderShape3D',height=.7,radius=.13))
sound(s,'Knock','grab',far=40); s.save('levels/cone.tscn')
# dummy
s=Scene(); sc=s.e('Script','res://dummies/dummy.gd'); sk=s.e('Shader','res://dummies/chest_skin.gdshader'); y=s.mat((.98,.78,.1)); d=s.mat((.12,.12,.13)); w=s.mat((.95,.95,.95))
pm=s.r('PhysicsMaterial',friction=0.7,bounce=0.25)
s.n('Dummy','CharacterBody3D',None,groups=0,collision_layer=4,collision_mask=61,script=sc)
s.nodes[-1]=s.nodes[-1].replace('groups = 0\n','').replace('type="CharacterBody3D"]','type="CharacterBody3D" groups=["dummies"]]')
s.n('Capsule','CollisionShape3D',transform=T(0,.75,0),shape=s.r('CapsuleShape3D',radius=.28,height=1.5))
s.n('Parts','Node3D'); s.n('Joints','Node3D')
def cap(n,m,rad,h,at=T(0,0,0)): s.n(n,'MeshInstance3D',P,transform=at,mesh=s.r('CapsuleMesh',material=m,radius=rad,height=h,radial_segments=12,rings=3))
def ball(n,m,rad,at): s.n(n,'MeshInstance3D',P,transform=T(*at),mesh=s.r('SphereMesh',material=m,radius=rad,height=rad*2,radial_segments=12,rings=6))
def part(n,mass,at,shape):
    global P
    s.n(n,'RigidBody3D','Parts',top_level='true',transform=T(*at),collision_layer=0,collision_mask=0,mass=mass,physics_material_override=pm,freeze='true',freeze_mode=1,continuous_cd='true',can_sleep='false',linear_damp=0.1,angular_damp=1.4)
    P='Parts/'+n; s.n('Shape','CollisionShape3D',P,shape=shape)
C=lambda rad,h:s.r('CapsuleShape3D',radius=rad,height=h)
def bx(n,m,size,at): s.n(n,'MeshInstance3D',P,transform=T(*at),mesh=s.r('BoxMesh',material=m,size=V(*size)))
def body(sk):
    # Two capsules that share the ball at the waist, so bending there leaves no gap.
    part('Torso',12.0,(0,.85,0),C(.2,.52)); s.nodes[-1]=s.nodes[-1].replace('shape =','transform = %s\nshape ='%T(0,.06,0)); cap('PaintBody',s.r('ShaderMaterial',shader=sk),.2,.52,T(0,.06,0))
def hips(): part('Hips',8.0,(0,.79,0),C(.2,.52))
WAIST=((0,.85,0),.75,.5,90)
hips(); cap('PaintHips',y,.197,.367,T(0,-.0765,0)); s.n('Belt','MeshInstance3D',P,transform=T(0,-.06,0),mesh=s.r('CylinderMesh',material=d,top_radius=.207,bottom_radius=.207,height=.07,radial_segments=12))
body(sk)
part('Head',5.0,(0,1.36,0),s.r('SphereShape3D',radius=.2)); ball('PaintHead',y,.2,(0,0,0))
for x,n in((-.075,'L'),(.075,'R')): ball('Eye'+n,s.mat((.01,.01,.012),0,.08),.042,(x,.035,-.178))
bx('Mouth',d,(.1,.02,.02),(0,-.075,-.183))
ears_=s.r('ShaderMaterial',shader=s.e('Shader','res://dummies/ear_skin.gdshader'))
for x,n in((-.19,'L'),(.19,'R')): ball('Ear'+n,ears_,.055,(x,0,0))
for S,x in(('L',-1),('R',1)):
    part('Arm'+S,2.5,(x*.215,.91,0),C(.07,.32)); cap('PaintArm',y,.07,.32); ball('Shoulder',d,.085,(0,.13,0))
    part('Forearm'+S,2.0,(x*.215,.63,0),C(.07,.32)); cap('PaintForearm',y,.065,.32); ball('Elbow',d,.075,(0,.14,0)); ball('Hand',d,.09,(0,-.14,0))
    part('Thigh'+S,5.0,(x*.11,.45,0),C(.085,.34)); cap('PaintThigh',y,.085,.34)
    part('Shin'+S,4.0,(x*.11,.17,0),C(.08,.34)); cap('PaintShin',y,.075,.32); ball('Knee',d,.085,(0,.13,0)); bx('Foot',d,(.14,.09,.27),(0,-.12,-.05))
def joint(n,a,at,sw,tw,rz=-90):
    # The cone opens along the joint's X axis, so turn X to point along the limb.
    s.nodes.append(f'[node name="{n}" type="ConeTwistJoint3D" parent="Joints"]\ntop_level = true\ntransform = {T(*at,rz=rz)}\nnode_a = NodePath("../../Parts/{a}")\nnode_b = NodePath("../../Parts/{n}")\nswing_span = {sw}\ntwist_span = {tw}\n')
joint('Torso','Hips',*WAIST); joint('Head','Torso',(0,1.17,0),.95,.7,90)
for S,x in(('L',-1),('R',1)):
    joint('Arm'+S,'Torso',(x*.2,1.04,0),2.1,1.1); joint('Forearm'+S,'Arm'+S,(x*.215,.77,0),1.7,.6)
    joint('Thigh'+S,'Hips',(x*.11,.6,0),1.5,.5); joint('Shin'+S,'Thigh'+S,(x*.11,.31,0),1.6,.4)
for n,f in(('Voice',None),('Thud','thud'),('Hands',None)): sound(s,n,f,'Parts/Torso',-4,45)
s.n('Sounds','Node',script=s.e('Script','res://dummies/dummy_sounds.gd'))
IV='Parts/Torso/ItemView'; s.n('ItemView','Node3D','Parts/Torso',transform=T(.42,.22,.05),script=s.e('Script','res://items/item_view.gd')); s.n('Hold','Node3D',IV)
puff(s,'Wind',IV,(.9,.96,1),90,.55,.3,14,22,13); s.nodes[-1]=s.nodes[-1].replace('direction = Vector3(0, 1, 0)','direction = Vector3(0, 0, -1)').replace('local_coords = false','local_coords = true'); puff(s,'Fizz',IV,(1,.93,.82),60,.55,.2,6,11,16,(0,-6,0)); s.nodes[-1]=s.nodes[-1].replace('direction = Vector3(0, 1, 0)','direction = Vector3(0, 0.2, 1)')
bub=s.r('StandardMaterial3D',transparency=1,albedo_color='Color(0.75, 0.92, 1, 0.28)',roughness=0.05,rim_enabled='true',rim=1.0,cull_mode=2)
cream=s.mat((1,.96,.86),0,.6); s.n('Cream','Node3D',IV,visible='false')
for q,(x,y,z,r) in enumerate(((0,.02,-.15,.13),(.09,.08,-.13,.08),(-.1,.05,-.13,.09),(.05,-.09,-.14,.08),(-.05,-.12,-.13,.06),(0,.13,-.1,.08),(.12,-.04,-.1,.06))): s.n(f'Blob{q}','MeshInstance3D',IV+'/Cream',transform=T(x,y,z),mesh=s.r('SphereMesh',material=cream,radius=r,height=r*1.7,radial_segments=12,rings=6))
s.n('Bubble','MeshInstance3D',IV,top_level='true',visible='false',cast_shadow=0,mesh=s.r('SphereMesh',material=bub,radius=1.5,height=2.7,radial_segments=14,rings=7))
sound(s,'Blower','blower',IV,-5); sound(s,'Pop','pop',IV,-2); sound(s,'Jet','jet',IV,-3)
puff(s,'Flames',IV,(1,.55,.1),50,.3,.3,7,11,10); s.nodes[-1]=s.nodes[-1].replace('direction = Vector3(0, 1, 0)','direction = Vector3(0, -1, 0)')
puff(s,'Smoke',IV,(.75,.75,.78),40,1.1,.42,2,4,30,(0,1.5,0)); s.nodes[-1]=s.nodes[-1].replace('direction = Vector3(0, 1, 0)','direction = Vector3(0, -1, 0)')
puff(s,'Puff','.',(.86,.82,.74),9,.5,.3,1.2,3.2,85,(0,1,0),one_shot='true',explosiveness=1.0,top_level='true'); s.n('Dizzy','Node3D',top_level='true',script=s.e('Script','res://dummies/dizzy.gd'))
s.save('dummies/dummy.tscn')
# people beside the track: the dummy's body with other things to wear. Fronts face -z.
def walker(path,job,dress,paint_,yelp,squeak,grum,extra):
    global s,pm
    s=Scene(); pm=s.r('PhysicsMaterial',friction=0.7,bounce=0.25)
    s.n('Person','CharacterBody3D',None,collision_layer=4,collision_mask=61,script=s.e('Script','res://dummies/dummy.gd'),paint=paint_,**extra)
    s.nodes[-1]=s.nodes[-1].replace('type="CharacterBody3D"]','type="CharacterBody3D" groups=["dummies", "pedestrians"]]')
    s.n('Capsule','CollisionShape3D',transform=T(0,.75,0),shape=s.r('CapsuleShape3D',radius=.28,height=1.5)); s.n('Parts','Node3D'); s.n('Joints','Node3D'); dress('start')
    hips(); dress('Hips'); part('Torso',12.0,(0,.85,0),C(.2,.52)); s.nodes[-1]=s.nodes[-1].replace('shape =','transform = %s\nshape ='%T(0,.06,0)); dress('Torso'); part('Head',5.0,(0,1.36,0),s.r('SphereShape3D',radius=.2)); dress('Head')
    for S_,x in(('L',-1),('R',1)):
        for nm,ms,at,sh in(('Arm',2.5,(x*.215,.91,0),C(.07,.32)),('Forearm',2.0,(x*.215,.63,0),C(.07,.32)),('Thigh',5.0,(x*.11,.45,0),C(.085,.34)),('Shin',4.0,(x*.11,.17,0),C(.08,.34))): part(nm+S_,ms,at,sh); dress(nm,x)
    joint('Torso','Hips',*WAIST); joint('Head','Torso',(0,1.17,0),.95,.7,90)
    for S_,x in(('L',-1),('R',1)):
        joint('Arm'+S_,'Torso',(x*.2,1.04,0),2.1,1.1); joint('Forearm'+S_,'Arm'+S_,(x*.215,.77,0),1.7,.6); joint('Thigh'+S_,'Hips',(x*.11,.6,0),1.5,.5); joint('Shin'+S_,'Thigh'+S_,(x*.11,.31,0),1.6,.4)
    for nm,f in(('Voice',None),('Thud','clang' if 'clang' in squeak else 'thud'),('Hands',None)): sound(s,nm,f,'Parts/Torso',-3,55,8)
    arr=lambda L:'Array[AudioStream]([%s])'%', '.join(s.e('AudioStream',f'res://sounds/{q}.wav') for q in L)
    s.n('Sounds','Node',script=s.e('Script','res://dummies/dummy_sounds.gd'),squeaks=arr(squeak),yelps=arr(yelp),grumble=s.e('AudioStream',f'res://sounds/{grum}.wav'))
    puff(s,'Puff','.',(.86,.82,.74),9,.5,.3,1.2,3.2,85,(0,1,0),one_shot='true',explosiveness=1.0,top_level='true'); s.n('Dizzy','Node3D',top_level='true',script=s.e('Script','res://dummies/dizzy.gd'))
    s.n('Brain','Node',script=s.e('Script','res://people/pedestrian_brain.gd'),job=job); s.save(path)
def bxr(n,m,size,at,rz=0,**k): s.n(n,'MeshInstance3D',P,transform=T(*at,rz=rz),mesh=s.r('BoxMesh',material=m,size=V(*size)),**k)
def cylr(n,m,r1,r2,h,at,rx=0,rz=0,**k): s.n(n,'MeshInstance3D',P,transform=T(*at,rx=rx,rz=rz),mesh=s.r('CylinderMesh',material=m,top_radius=r1,bottom_radius=r2,height=h,radial_segments=20,rings=1),**k)
def bystander(p,x=0,works=False):
    global y,d,brow,hat,vest,trim
    if p=='start': y=s.mat((.6,.62,.65)); d=s.mat((.12,.12,.13)); brow=s.mat((.01,.01,.012),0,.3); hat=s.mat((.97,.97,.95),0,.35); vest=s.mat((1,.45,.05),0,.9); trim=s.r('StandardMaterial3D',albedo_color='Color(0.95, 1, 0.5, 1)',emission_enabled='true',emission='Color(0.6, 0.7, 0.2, 1)',emission_energy_multiplier=0.5)
    elif p=='Torso':
        cap('PaintBody',s.r('ShaderMaterial',shader=s.e('Shader','res://dummies/chest_skin.gdshader')),.2,.52,T(0,.06,0))
        if works: cylr('Vest',vest,.215,.225,.3,(0,.07,.012)); cylr('Trim',trim,.224,.226,.035,(0,-.01,.012)); cylr('Trim2',trim,.219,.221,.035,(0,.12,.012))
    elif p=='Hips': cap('PaintHips',y,.197,.367,T(0,-.0765,0)); cylr('Belt',d,.207,.207,.07,(0,-.06,0))
    elif p=='Head':
        ball('PaintHead',y,.2,(0,0,0)); bx('Mouth',d,(.1,.02,.02),(0,-.075,-.183))
        for xx,q in((-.075,'L'),(.075,'R')): ball('Eye'+q,s.mat((.01,.01,.012),0,.08),.042,(xx,.035,-.178)); bxr('AngryBrow'+q,brow,(.11,.03,.03),(xx,.095,-.185),rz=(-24 if xx<0 else 24),visible='false')
        for xx,q in((-.19,'L'),(.19,'R')): ball('Ear'+q,d,.055,(xx,0,0))
        if works: s.n('Hat','MeshInstance3D',P,transform=T(0,.09,0),mesh=s.r('SphereMesh',material=hat,radius=.215,height=.2,is_hemisphere='true',radial_segments=16,rings=5)); cylr('Brim',hat,.26,.26,.02,(0,.09,-.03)); bxr('Ridge',hat,(.05,.05,.3),(0,.27,0))
    elif p=='Arm': cap('PaintArm',y,.07,.32); ball('Shoulder',d,.085,(0,.13,0))
    elif p=='Forearm':
        cap('PaintForearm',y,.065,.32); ball('Elbow',d,.075,(0,.14,0)); ball('Hand',d,.09,(0,-.14,0))
        if works and x<0: bxr('Clipboard',s.mat((.5,.32,.17)),(.34,.03,.44),(.06,-.2,-.2)); bxr('Paper',s.mat((.97,.97,.95)),(.29,.012,.37),(.06,-.18,-.21)); [bxr(f'Line{i}',d,(.2,.006,.014),(.06,-.172,-.09-.06*i)) for i in range(5)]
        elif works: cylr('Pencil',s.mat((1,.75,.1)),.014,.014,.2,(0,-.2,-.08),rx=60)
    elif p=='Thigh': cap('PaintThigh',y,.085,.34)
    else: cap('PaintShin',y,.075,.32); ball('Knee',d,.085,(0,.13,0)); bx('Foot',d,(.14,.09,.27),(0,-.12,-.05))
def inspector(p,x=0): bystander(p,x,True)
def zero(p,x=0):
    global old,hair,knit,cane,sk2
    if p=='start': old=s.mat((.72,.69,.6),0,.85); hair=s.mat((.86,.86,.9),0,.95); knit=s.mat((.62,.4,.6),0,.95); cane=s.mat((.35,.2,.1),0,.4)
    elif p=='Hips': cap('PaintHips',old,.197,.367,T(0,-.0765,0)); cylr('Skirt',s.mat((.36,.3,.45),0,.95),.2,.31,.42,(0,-.28,0))
    elif p=='Torso': cap('PaintBody',s.r('ShaderMaterial',shader=s.e('Shader','res://dummies/chest_skin.gdshader')),.2,.52,T(0,.06,0)); cylr('Jumper',knit,.213,.222,.42,(0,.0,0)); cylr('Shawl',knit,.15,.27,.2,(0,.2,.01)); [ball(f'Pearl{i}',hair,.022,(.12*sin(-.9+.3*i),.27-.03*cos(-.9+.3*i),-.12*cos(-.9+.3*i)-.05)) for i in range(7)]
    elif p=='Head':
        ball('Skull',old,.2,(0,0,0)); ball('Hair',hair,.205,(0,.045,.035)); ball('Bun',hair,.1,(0,.2,.1)); ink_=s.mat((.02,.02,.02),0,.1); gold=s.mat((.8,.62,.25),.8,.3)
        for xx,q in((-.08,'L'),(.08,'R')): ball('Eye'+q,ink_,.036,(xx,.025,-.178)); s.n('Lens'+q,'MeshInstance3D',P,transform=T(xx,.025,-.2,rx=90),mesh=s.r('TorusMesh',material=gold,inner_radius=.05,outer_radius=.062,rings=16,ring_segments=6))
        bxr('Bridge',gold,(.06,.01,.01),(0,.03,-.21)); bxr('Smile',ink_,(.08,.016,.02),(0,-.08,-.183)); [ball('Ear'+q,s.mat((.3,.3,.3)),.05,(xx,0,0)) for xx,q in((-.19,'L'),(.19,'R'))]
    elif p=='Arm': cap('Sleeve',knit,.078,.33)
    elif p=='Forearm':
        cap('Skin',old,.062,.32); ball('Hand',s.mat((.3,.3,.3)),.08,(0,-.14,0))
        if x>0: cylr('Cane',cane,.018,.018,.62,(0,-.42,-.06),rx=0); cylr('Handle',cane,.022,.022,.16,(0,-.12,-.06),rx=90)
        else: bxr('Handbag',s.mat((.55,.1,.14),0,.4),(.1,.2,.28),(0,-.33,0)); bxr('Clasp',s.mat((.8,.62,.25),.8,.3),(.11,.03,.05),(0,-.24,0))
    elif p=='Thigh': cap('Skin',old,.075,.34)
    else: cap('Sock',s.mat((.8,.78,.74)),.07,.32); bxr('Slipper',s.mat((.85,.45,.6),0,.95),(.14,.09,.26),(0,-.12,-.05))
YP=('yelp1','yelp2','yelp3'); SQ=('squeak1','squeak2','squeak3')
def golfer(p,x=0):
    bystander(p,x)
    if p=='Head': s.n('Cap','MeshInstance3D',P,transform=T(0,.07,0),mesh=s.r('SphereMesh',material=s.mat((.95,.95,.92),0,.8),radius=.212,height=.19,is_hemisphere='true',radial_segments=16,rings=5)); bxr('Peak',s.mat((.1,.5,.25),0,.7),(.26,.025,.2),(0,.085,-.24)); ball('Button',s.mat((.1,.5,.25),0,.7),.03,(0,.26,0))
    elif p=='Torso': cylr('Pullover',s.mat((.96,.93,.84),0,.95),.214,.224,.34,(0,.05,.008)); cylr('Hem',s.mat((.1,.5,.25),0,.9),.226,.227,.045,(0,-.1,.008))
    elif p=='Forearm' and x>0: cylr('Shaft',s.mat((.75,.77,.8),.7,.25),.012,.012,.78,(0,-.5,-.04)); bxr('Iron',s.mat((.75,.77,.8),.7,.25),(.03,.09,.16),(0,-.87,-.09))
walker('people/golfer.tscn',0,golfer,'Color(0.95, 0.55, 0.6, 1)',YP,SQ,'grumble',dict(hit_cost=14.0))
def cowboy(p,x=0):
    bystander(p,x)
    if p=='Head': felt_=s.mat((.4,.25,.13),0,.9); cylr('Brim',felt_,.36,.38,.03,(0,.13,0)); cylr('Crown',felt_,.15,.2,.2,(0,.23,0)); cylr('Band',s.mat((.1,.06,.04),0,.6),.202,.206,.04,(0,.155,0))
    elif p=='Torso': cylr('Waistcoat',s.mat((.36,.2,.11),0,.8),.215,.224,.34,(0,.03,.012)); cylr('Kerchief',s.mat((.75,.1,.08),0,.9),.13,.2,.1,(0,.25,0))
walker('people/cowboy.tscn',0,cowboy,'Color(0.95, 0.55, 0.6, 1)',YP,SQ,'grumble',dict(hit_cost=14.0))
def recruit(p,x=0):
    bystander(p,x); og=s.mat((.31,.36,.19),0,.9); od=s.mat((.22,.26,.13),0,.75)
    if p=='Head': s.n('Helmet','MeshInstance3D',P,transform=T(0,.055,.01),mesh=s.r('SphereMesh',material=od,radius=.235,height=.24,is_hemisphere='true',radial_segments=16,rings=5)); cylr('HelmetRim',od,.236,.245,.05,(0,.04,.01)); bxr('Strap',d,(.03,.2,.03),(-.17,-.07,-.08)); bxr('Strap2',d,(.03,.2,.03),(.17,-.07,-.08))
    elif p=='Torso': cylr('Jacket',og,.215,.224,.36,(0,.04,.01)); bxr('PocketL',od,(.1,.09,.03),(-.09,.09,-.205)); bxr('PocketR',od,(.1,.09,.03),(.09,.09,-.205)); bxr('Pack',od,(.3,.34,.16),(0,.05,.27))
    elif p=='Arm': cap('Sleeve',og,.082,.3,T(0,.01,0))
def sergeant(p,x=0):
    bystander(p,x); kh=s.mat((.55,.47,.3),0,.9); bn=s.mat((.33,.24,.13),0,.8)
    if p=='Head': cylr('Brim',bn,.34,.34,.025,(0,.13,0)); cylr('Crown',bn,.11,.2,.19,(0,.22,0)); bxr('Tache',s.mat((.12,.07,.04)),(.17,.045,.04),(0,-.035,-.195)); cylr('Whistle',s.mat((.8,.8,.82),.7,.3),.025,.025,.06,(.05,-.085,-.21),rx=90)
    elif p=='Torso': cylr('Shirt',kh,.215,.224,.36,(0,.04,.01)); [bxr(f'Medal{i}',s.mat(c_,.4,.4),(.035,.06,.02),(-.13+i*.045,.11,-.215)) for i,c_ in enumerate(((.85,.65,.2),(.8,.2,.15),(.3,.45,.8),(.85,.65,.2)))]
    elif p=='Arm': cap('Sleeve',kh,.082,.3,T(0,.01,0)); [bxr(f'Stripe{i}',s.mat((.9,.75,.25)),(.02,.025,.12),(.08 if x>0 else -.08,.06-i*.04,0)) for i in range(3)]
walker('people/recruit.tscn',0,recruit,'Color(0.85, 0.7, 0.5, 1)',YP,SQ,'grumble',dict(hit_cost=14.0))
walker('people/sergeant.tscn',0,sergeant,'Color(0.85, 0.55, 0.45, 1)',YP,SQ,'grumble',dict(hit_cost=20.0))
walker('people/bystander.tscn',0,bystander,'Color(0.6, 0.62, 0.65, 1)',YP,SQ,'grumble',dict(hit_cost=14.0))
walker('people/inspector.tscn',1,inspector,'Color(0.82, 0.74, 0.58, 1)',YP,SQ,'grumble',dict(hit_cost=20.0))
walker('people/subject_zero.tscn',2,zero,'Color(0.72, 0.69, 0.6, 1)',YP,('clang',),'grumble',dict(is_unmovable='true',bendiness=0.25))
# the leaderboard, small for during the race and big for after it
def board(path,big):
    s=Scene(); h=42 if big else 27; f=25 if big else 17; w=690 if big else 190
    lil=s.e('FontFile','res://menu/fonts/lilita_one.woff2')
    s.n('Leaderboard','PanelContainer',None,theme=s.e('Theme','res://menu/theme.tres'),mouse_filter=2,script=s.e('Script','res://levels/leaderboard.gd'),row_height=float(h),arrives_in_turn=str(big).lower(),**{'theme_override_styles/panel':s.r('StyleBoxEmpty')})
    s.n('Column','VBoxContainer',mouse_filter=2)
    def lab(n,par,text,wd,al,expand=False,vis=True,uniq=True): s.n(n,'Label',par,**({'unique_name_in_owner':'true'} if False else {}),custom_minimum_size=f'Vector2({wd}, 0)',text=f'"{text}"',horizontal_alignment=al,vertical_alignment=1,clip_text='true',mouse_filter=2,**({'size_flags_horizontal':3} if expand else {}),**({} if vis else {'visible':'false'}),**{'theme_override_fonts/font':lil,'theme_override_font_sizes/font_size':f})
    cols=(('Launched','Launched',96),('Time','Time',146),('Won','',50),('Points','Points',84))
    if big:
        s.n('Head','MarginContainer','Column',mouse_filter=2,**{'theme_override_constants/margin_left':14,'theme_override_constants/margin_right':14}); s.n('Line','HBoxContainer','Column/Head',mouse_filter=2,**{'theme_override_constants/separation':10})
        lab('Racer','Column/Head/Line','',60,0,True)
        for n,t_,wd in cols: lab(n,'Column/Head/Line',t_,wd,2); s.nodes[-1]=s.nodes[-1].replace(f'font_size = {f}','font_size = 18')
    s.n('List','Control','Column',unique_name_in_owner='true',mouse_filter=2)
    row=s.e('PackedScene','res://levels/%s.tscn'%('results_row' if big else 'leaderboard_row'))
    for i in range(8): s.n(f'Row{i}',None,'Column/List',inst=row)
    s.save(path)
    s=Scene(); lil=s.e('FontFile','res://menu/fonts/lilita_one.woff2')
    s.n('Row','Control',None,custom_minimum_size=f'Vector2({w}, {h-3})',offset_right=float(w),offset_bottom=float(h-3),mouse_filter=2)
    s.n('Back','Panel',anchor_right=1.0,anchor_bottom=1.0,mouse_filter=2,**{'theme_override_styles/panel':s.r('StyleBoxFlat',bg_color='Color(1, 1, 1, 1)',**{f'corner_radius_{q}':7 for q in('top_left','top_right','bottom_right','bottom_left')})})
    s.n('Line','HBoxContainer',anchor_right=1.0,anchor_bottom=1.0,offset_left=14.0 if big else 8.0,offset_right=-14.0 if big else -8.0,mouse_filter=2,**{'theme_override_constants/separation':10 if big else 7})
    def lab2(*a,**k): lab(*a,**k); s.nodes[-1]=s.nodes[-1].replace('custom_minimum','unique_name_in_owner = true\ncustom_minimum',1)
    def lab(n,par,text,wd,al,expand=False,vis=True): s.n(n,'Label',par,custom_minimum_size=f'Vector2({wd}, 0)',text=f'"{text}"',horizontal_alignment=al,vertical_alignment=1,mouse_filter=2,**({'size_flags_horizontal':3} if expand else {}),**({} if vis else {'visible':'false'}),**{'theme_override_constants/outline_size':0,'theme_override_fonts/font':lil,'theme_override_font_sizes/font_size':f})
    lab2('Place','Line','1',26 if big else 13,1); s.n('Paint','ColorRect','Line',unique_name_in_owner='true',custom_minimum_size='Vector2(%d, %d)'%((22,22) if big else (12,12)),size_flags_vertical=4,mouse_filter=2)
    lab2('Name','Line','Name',60,0,True)
    for n,t_,wd in cols: lab2(n,'Line','',wd if big else 0,2,vis=big or n=='Time')
    s.save('levels/%s.tscn'%('results_row' if big else 'leaderboard_row'))
board('levels/leaderboard.tscn',False); board('levels/results_board.tscn',True)
# item models, facing forward and about half a metre across
def sph(s,n,rad,at,m,sc=(1,1,1),parent='.'): s.n(n,'MeshInstance3D',parent,position=V(*at),scale=V(*sc),mesh=s.r('SphereMesh',material=m,radius=rad,height=rad*2,radial_segments=14,rings=7))
s=Scene(); wood=s.mat((.72,.5,.28)); red_=s.mat((.8,.1,.08),0,.4)
s.n('Plunger','Node3D',None); s.cyl('Handle',.035,.035,.62,(0,0,.12),wood,rx=90); s.cyl('Neck',.05,.13,.1,(0,0,-.22),red_,rx=90); s.cyl('Cup',.17,.2,.14,(0,0,-.33),red_,rx=90); s.save('items/plunger.tscn')
s=Scene(); o_=s.mat((1,.42,.05),0,.45); k_=s.mat((.1,.1,.12),0,.5)
s.n('Blower','Node3D',None); s.box('Body',(.26,.3,.36),(0,0,.14),o_); s.cyl('Tube',.07,.09,.42,(0,-.04,-.22),k_,rx=-90); s.cyl('Nozzle',.11,.07,.12,(0,-.04,-.46),k_,rx=-90); s.box('Handle',(.06,.06,.3),(0,.24,.14),k_); s.box('Post',(.06,.1,.06),(0,.18,.02),k_); s.box('Post2',(.06,.1,.06),(0,.18,.26),k_); s.save('items/blower.tscn')
s=Scene(); cr=s.mat((.75,.08,.1),0,.5); tin=s.mat((.85,.87,.9),.6,.3); lab_=s.mat((.98,.78,.1),0,.5)
s.n('Soda','Node3D',None); s.box('Crate',(.6,.26,.44),(0,-.05,0),cr); s.box('Stripe',(.61,.07,.45),(0,-.05,0),lab_)
for i in range(6): s.cyl(f'Can{i}',.075,.075,.3,(-.19+.19*(i%3),.09,-.1+.2*(i//3)),tin)
s.save('items/soda.tscn')
s=Scene(); wh=s.mat((.96,.96,.94)); og=s.mat((1,.5,.05)); bk=s.mat((.03,.03,.03),0,.2)
s.n('Goose','Node3D',None); sph(s,'Body',.26,(0,0,.08),wh,(1,.9,1.45)); sph(s,'Tail',.12,(0,.1,.44),wh,(1,.7,1.4)); s.cyl('Neck',.06,.09,.42,(0,.3,-.24),wh,rx=-12); sph(s,'Head',.11,(0,.54,-.3),wh,(1,.95,1.25)); s.cyl('Beak',.015,.055,.17,(0,.52,-.48),og,rx=-90)
for x,q in((-.09,'L'),(.09,'R')):
    sph(s,'Eye'+q,.025,(x*1.02,.57,-.36),bk); s.box('Brow'+q,(.07,.02,.03),(x*.85,.62,-.38),bk); s.nodes[-1]=s.nodes[-1]; s.cyl('Leg'+q,.02,.02,.2,(x,-.27,.05),og); s.box('Foot'+q,(.1,.02,.16),(x,-.37,0),og); sph(s,'Wing'+q,.17,(x*2.5,.05,.12),wh,(.35,.75,1.4))
s.save('items/goose.tscn')
s=Scene(); bw=s.r('StandardMaterial3D',transparency=1,albedo_color='Color(0.7, 0.9, 1, 0.6)',roughness=0.1,rim_enabled='true',rim=1.0); core=s.mat((.72,.53,.33)); s.n('Wrap','Node3D',None); s.cyl('Roll',.21,.21,.5,(0,0,0),bw,rz=90); s.cyl('Core',.08,.08,.52,(0,0,0),core,rz=90)
for i in range(4):
    for a in range(10): sph(s,f'Bump{i}_{a}',.05,(-.18+.12*i,.2*sin(a*pi/5+i*.3),.2*cos(a*pi/5+i*.3)),bw)
s.save('items/wrap.tscn')
s=Scene(); s.n('Rope','Node3D',None); rp=s.mat((.85,.75,.5)); s.n('Line','Node3D'); s.cyl('Mesh',.03,.03,1.0,(0,0,-.5),rp,rx=90,parent='Line'); s.n('End',None,inst=s.e('PackedScene','res://items/plunger.tscn')); s.save('items/rope.tscn')
blk=(.09,.09,.1)
s=Scene(); s.n('Grease','Node3D',None); gr=s.mat((.95,.75,.1),0,.4); s.cyl('Can',.15,.15,.36,(0,0,0),gr); s.cyl('Lid',.16,.16,.04,(0,.19,0),s.mat((.8,.8,.84),.6,.3)); s.cyl('Spout',.02,.05,.2,(.03,.28,-.04),s.mat((.8,.8,.84),.6,.3),rx=-18); s.cyl('Label',.153,.153,.14,(0,0,0),s.mat(blk,0,.5)); sph(s,'Drip',.045,(.05,.36,-.09),s.mat((.12,.1,.05),0,.05)); s.save('items/grease.tscn')
s=Scene(); s.n('Puddle','Node3D',None); gm=s.mat((.07,.06,.03),.3,.06)
for q,(x,z,r) in enumerate(((0,0,1.25),(.9,.5,.7),(-.95,.35,.75),(.4,-.95,.75),(-.5,-.85,.6),(-.2,1.05,.65),(1.5,-.4,.28),(-1.45,-.5,.32))): s.cyl(f'Pool{q}',r,r*1.04,.025,(x,.012+q*.002,z),gm); s.nodes[-1]=s.nodes[-1].rstrip()+'\ncast_shadow = 0\n'
s.save('items/puddle.tscn')
s=Scene(); s.n('Airbag','Node3D',None); s.box('Pack',(.46,.34,.3),(0,0,0),s.mat((.93,.93,.96),0,.8)); s.box('Strap',(.48,.07,.31),(0,.02,0),s.mat((.85,.12,.1),0,.5)); s.cyl('Button',.07,.08,.06,(0,.2,0),s.mat((.85,.12,.1),0,.3)); sph(s,'Bulge',.2,(0,0,-.12),s.mat((.93,.93,.96),0,.8),(1,.75,.7)); s.save('items/airbag.tscn')
s=Scene(); s.n('Bowling','Node3D',None); s.n('Ball','MeshInstance3D',mesh=s.r('SphereMesh',material=s.mat((.12,.2,.62),.1,.12),radius=.28,height=.56,radial_segments=28,rings=14)); hole=s.mat(blk)
for q,(x,z) in enumerate(((-.05,-.03),(.05,-.03),(0,.07))): s.cyl(f'Hole{q}',.026,.026,.02,(x,.265,z),hole)
s.n('Stripe','MeshInstance3D',mesh=s.r('CylinderMesh',material=s.mat((.95,.93,.85),0,.3),top_radius=.283,bottom_radius=.283,height=.03,radial_segments=28,rings=1)); s.save('items/bowling.tscn')
s=Scene(); s.n('Spring','Node3D',None); st_=s.mat((.35,.85,1),.3,.3); 
for q in range(5): s.n(f'Coil{q}','MeshInstance3D',transform=T(0,-.2+q*.1,0,rx=6),mesh=s.r('TorusMesh',material=st_,inner_radius=.13,outer_radius=.19,rings=18,ring_segments=8))
s.cyl('Base',.22,.22,.05,(0,-.28,0),s.mat((.85,.12,.1),0,.4)); s.cyl('Top',.22,.22,.05,(0,.28,0),s.mat((.85,.12,.1),0,.4)); s.save('items/spring.tscn')
s=Scene(); s.n('Toolbox','Node3D',None); tr=s.mat((.85,.14,.1),.1,.35); sl=s.mat((.75,.77,.8),.6,.3); s.box('Box',(.56,.24,.28),(0,-.04,0),tr); s.box('Lid',(.58,.07,.3),(0,.11,0),s.mat((.6,.09,.07),.1,.35)); s.box('Handle',(.28,.04,.05),(0,.24,0),sl); s.box('PostL',(.04,.1,.05),(-.13,.19,0),sl); s.box('PostR',(.04,.1,.05),(.13,.19,0),sl); s.box('Latch',(.08,.1,.02),(0,.06,-.155),sl); s.box('Spanner',(.05,.3,.03),(.2,.24,.05),sl,rx=14); s.save('items/toolbox.tscn')
def glove(s,back):
    r_=s.mat((.86,.1,.1),0,.3); sph(s,'Fist',.2,(0,0,-.18+back),r_,(1,.95,1.15)); sph(s,'Thumb',.09,(-.16,.06,-.16+back),r_,(1,.9,1.5)); s.cyl('Cuff',.13,.15,.13,(0,0,.06+back),s.mat((.96,.94,.9),0,.6),rx=90)
s=Scene(); s.n('Glove','Node3D',None); glove(s,0); st_=s.mat((.75,.77,.8),.6,.3)
for q in range(4): s.n(f'Coil{q}','MeshInstance3D',transform=T(0,0,.16+q*.06,rx=84),mesh=s.r('TorusMesh',material=st_,inner_radius=.07,outer_radius=.1,rings=14,ring_segments=6))
s.save('items/glove.tscn')
s=Scene(); s.n('GloveRope','Node3D',None); s.n('Line','Node3D'); st_=s.mat((.75,.77,.8),.6,.3)
for q in range(26): s.n(f'Coil{q}','MeshInstance3D','Line',transform=T(0,0,-(q+.5)/26,rx=78),mesh=s.r('TorusMesh',material=st_,inner_radius=.13,outer_radius=.17,rings=14,ring_segments=6))
s.n('End','Node3D'); keep=s.n
s.n=lambda n,typ=None,parent='.',**k: keep(n,typ,'End' if parent=='.' else parent,**k); glove(s,0); s.n=keep; s.nodes=[x.replace('name="End" type="Node3D" parent="."]','name="End" type="Node3D" parent="."]\nscale = Vector3(2, 2, 2)') for x in s.nodes]; s.save('items/glove_rope.tscn')
s=Scene(); s.n('Pie','Node3D',None); s.cyl('Tin',.27,.2,.09,(0,-.05,0),s.mat((.8,.82,.86),.6,.3)); s.cyl('Crust',.28,.27,.04,(0,.01,0),s.mat((.8,.52,.24))); cr_=s.mat((1,.96,.86),0,.6); sph(s,'Cream',.23,(0,.04,0),cr_,(1,.5,1)); sph(s,'Dollop',.11,(0,.15,0),cr_,(1,.8,1)); sph(s,'Cherry',.05,(0,.25,0),s.mat((.85,.05,.1),0,.15)); s.save('items/pie.tscn')
# item crate: rows of these float over the road
s=Scene(); s.n('ItemCrate','Node3D',None,script=s.e('Script','res://items/item_crate.gd')); s.nodes[-1]=s.nodes[-1].replace('type="Node3D"]','type="Node3D" groups=["item_crates"]]')
s.n('Box','Node3D',transform=T(0,.95,0)); hzm_=s.r('ShaderMaterial',shader=s.e('Shader','res://items/crate.gdshader')); s.n('Mesh','MeshInstance3D','Box',mesh=s.r('BoxMesh',material=hzm_,size=V(1.05,1.05,1.05)))
for i in range(4): s.n(f'Mark{i}','Label3D','Box',transform=T(.54*sin(i*pi/2),0,.54*cos(i*pi/2),ry=i*90),text='"!"',font=s.e('FontFile','res://menu/fonts/lilita_one.woff2') if i==0 else s.nodes and 'ExtResource("e2")',font_size=150,pixel_size=0.005,outline_size=24,outline_modulate='Color(0.05, 0.06, 0.08, 1)',modulate='Color(1, 0.85, 0.2, 1)',double_sided='false')
puff(s,'Burst','.',(1,.85,.3),18,.5,.18,3,7,90,(0,-9,0),position=V(0,1,0),one_shot='true',explosiveness=1.0); sound(s,'Pop','item',db=-3,far=35)
s.save('items/item_crate.tscn')
s=Scene(); s.n('Effect','Node3D',None,script=s.e('Script','res://items/effect.gd')); sound(s,'Sound',None,far=140,size=12)
one={'one_shot':'true','explosiveness':1.0}
puff(s,'Foam','.',(1,.94,.84),110,.9,.75,5,15,90,(0,-12,0),**one); puff(s,'Cans','.',(.85,.1,.1),30,1.2,.32,8,16,70,(0,-18,0),**one); puff(s,'Bolts','.',(.16,.16,.18),45,1.1,.13,6,13,75,(0,-18,0),**one); puff(s,'Stars','.',(1,.85,.15),13,.9,.1,4,8,85,(0,-7,0),**one); puff(s,'Puffs','.',(.9,.87,.8),14,.6,.5,1.5,4,90,(0,.8,0),**one); puff(s,'Springs','.',(.35,.85,1),8,1.3,.1,6,11,65,(0,-17,0),angle_max=360.0,**one); s.nodes[-1]=__import__('re').sub(r'mesh = \S+',f'mesh = {s.r("TorusMesh",inner_radius=.07,outer_radius=.13,rings=8,ring_segments=4,material=s.r("StandardMaterial3D",shading_mode=0,vertex_color_use_as_albedo="true"))}',s.nodes[-1],count=1); puff(s,'Feathers','.',(.97,.97,.95),18,.9,.22,2,5,90,(0,-3,0),**one)
puff(s,'Cream','.',(1,.96,.86),34,.9,.3,3,8,85,(0,-14,0),**one)
s.n('Bag','MeshInstance3D',visible='false',cast_shadow=0,mesh=s.r('SphereMesh',material=s.mat((.97,.97,1),0,.9),radius=1.0,height=1.8))
fl=s.r('StandardMaterial3D',shading_mode=0,transparency=1,albedo_color='Color(1.6, 1.4, 1, 0.8)'); s.n('Flash','MeshInstance3D',visible='false',cast_shadow=0,mesh=s.r('SphereMesh',material=fl,radius=1.0,height=2.0))
s.n('Word','Label3D',visible='false',billboard=1,no_depth_test='true',render_priority=2,outline_render_priority=1,font=s.e('FontFile','res://menu/fonts/lilita_one.woff2'),fixed_size='true',font_size=96,outline_size=28,pixel_size=0.0007,outline_modulate='Color(0.05, 0.05, 0.08, 1)',text='"BONK!"',visibility_range_end=26.0); s.save('items/effect.tscn')
# test box
s=Scene(); sc=s.e('Script','res://levels/test_box.gd'); k=s.e('PackedScene','res://karts/kart.tscn'); pd=s.e('Script','res://dummies/player_input.gd'); cc=s.e('Script','res://levels/follow_camera.gd'); dm=s.e('PackedScene','res://dummies/dummy.tscn'); bd=s.e('Script','res://dummies/bad_driver.gd'); c=s.e('PackedScene','res://levels/cone.tscn'); sh=s.e('Shader','res://levels/grid.gdshader')
G=[s.e('Resource',f'res://karts/stats/{f}.tres') for f in('office_chair','bathtub','shopping_trolley')]; ks=s.e('Script','res://karts/kart_stats.gd')
gm=s.r('ShaderMaterial',shader=sh); wm=s.mat((.8,.72,.2)); 
sky=s.r('ProceduralSkyMaterial',sky_top_color='Color(0.45, 0.6, 0.75, 1)',sky_horizon_color='Color(0.8, 0.83, 0.85, 1)',ground_horizon_color='Color(0.8, 0.83, 0.85, 1)',ground_bottom_color='Color(0.5, 0.5, 0.5, 1)')
env=s.r('Environment',background_mode=2,sky=s.r('Sky',sky_material=sky),ambient_light_source=2,ambient_light_color='Color(0.75, 0.82, 0.95, 1)',ambient_light_energy=0.45,tonemap_mode=0)
s.n('TestBox','Node3D',None,script=sc,garage=f'Array[{ks}]([{", ".join(G)}])')
s.n('Environment','WorldEnvironment',environment=env)
s.n('Sun','DirectionalLight3D',transform=T(0,20,0,rx=-55,ry=35),light_energy=0.75,shadow_enabled='true',directional_shadow_max_distance=80.0)
H=60
s.n('Floor','StaticBody3D',transform=T(0,-.5,0)); s.n('Shape','CollisionShape3D','Floor',shape=s.r('BoxShape3D',size=V(2*H,1,2*H))); s.n('Mesh','MeshInstance3D','Floor',mesh=s.r('BoxMesh',material=gm,size=V(2*H,1,2*H)))
for n,x,z,sx,sz in(('North',0,-H,2*H+1,1),('South',0,H,2*H+1,1),('West',-H,0,1,2*H),('East',H,0,1,2*H)):
    n='Wall'+n; s.n(n,'StaticBody3D',transform=T(x,1.5,z)); s.n('Shape','CollisionShape3D',n,shape=s.r('BoxShape3D',size=V(sx,3,sz))); s.n('Mesh','MeshInstance3D',n,mesh=s.r('BoxMesh',material=wm,size=V(sx,3,sz)))
s.n('Cones','Node3D')
for i in range(8): s.n(f'Slalom{i}',None,'Cones',inst=c,transform=T(20,0,30-i*8))
for r in range(4):
    for q in range(r+1): s.n(f'Pins{r}_{q}',None,'Cones',inst=c,transform=T(-20+(q-r/2)*.9,0,-30-r*.9))
rm=s.mat((.9,.45,.12)); fm=s.mat((.75,.2,.2))
def solid(n,size,tr,m):
    s.n(n,'StaticBody3D','Stunts',transform=tr); s.n('Shape','CollisionShape3D','Stunts/'+n,shape=s.r('BoxShape3D',size=V(*size))); s.n('Mesh','MeshInstance3D','Stunts/'+n,mesh=s.r('BoxMesh',material=m,size=V(*size)))
def ramp(n,x,z,w,l,deg,m):
    # Near edge of the top surface sits on the floor at z; the ramp climbs towards -z.
    a=deg*pi/180;h=1.0; solid(n,(w,h,l),T(x,l/2*sin(a)-h/2*cos(a),z-l/2*cos(a)-h/2*sin(a),rx=deg),m)
s.n('Stunts','Node3D')
ramp('SmallRamp',-45,16,8,7,12,rm); ramp('BigRamp',42,20,8,9,22,rm); ramp('Flipper',30,-15,1.1,4,24,fm)
for i in range(5):
    n=f'Bump{i}'; s.n(n,'StaticBody3D','Stunts',transform=T(-45,-1.3,-20-i*4,rz=90)); s.n('Shape','CollisionShape3D','Stunts/'+n,shape=s.r('CylinderShape3D',height=8.0,radius=1.55)); s.n('Mesh','MeshInstance3D','Stunts/'+n,mesh=s.r('CylinderMesh',material=rm,top_radius=1.55,bottom_radius=1.55,height=8.0,radial_segments=48))
s.n('Kart',None,inst=k,transform=T(0,1,40)); s.n('ParkedKarts','Node3D')
for i,x in((1,-5),(2,5)): s.n(f'Parked{i}',None,'ParkedKarts',inst=k,transform=T(x,1,44),stats=G[i])
s.n('People','Node3D')
for i,(x,z,c3) in enumerate(((-12,8,(.9,.3,.25)),(-3,-8,(.3,.6,.95)),(9,-20,(.4,.8,.35)),(42,-18,(.95,.95,.95)),(-32,36,(.75,.45,.9)))):
    s.n(f'Person{i}',None,'People',inst=dm,transform=T(x,.1,z,ry=180+i*40),paint='Color(%s, 1)'%', '.join(map(str,c3)))
s.n('RovingKart',None,'ParkedKarts',inst=k,transform=T(-10,1,20),stats=G[2])
s.n('BadDriver',None,'People',inst=dm,transform=T(-10,.1,23),paint='Color(1, 0.5, 0.1, 1)')
s.nodes.append('[node name="Brain" type="Node" parent="People/BadDriver" node_paths=PackedStringArray("starting_kart")]\n'+f'script = {bd}\nstarting_kart = NodePath("../../../ParkedKarts/RovingKart")\n')
s.n('Player',None,inst=dm,transform=T(-2,.1,40))
s.nodes.append('[node name="PlayerInput" type="Node" parent="Player" node_paths=PackedStringArray("camera")]\n'+f'script = {pd}\ncamera = NodePath("../../FollowCamera")\n')
s.nodes.append('[node name="FollowCamera" type="Camera3D" parent="." node_paths=PackedStringArray("target")]\n'+f'current = true\nfar = 400.0\nscript = {cc}\ntarget = NodePath("../Player")\n')
ic=s.e('PackedScene','res://items/item_crate.tscn'); s.n('ItemCrates','Node3D')
for i in range(6): s.n(f'Crate{i}',None,'ItemCrates',inst=ic,transform=T(-7.5+i*3,0,24))
ws=s.e('Script','res://items/weapon_spot.gd'); s.n('Weapons','Node3D')
for i,(k_,x,z) in enumerate(((19,4,31),(18,8,31),(21,12,31),(21,-45,-46))): s.n(f'Spot{i}','Marker3D','Weapons',transform=T(x,.3,z),script=ws,kind=k_,seconds=12.0)
hd=s.e('PackedScene','res://levels/hud.tscn'); s.n('HUD',None,inst=hd); box=s; s=Scene(); s.n('HUD','CanvasLayer',None)
def lab(n,x0,y0,x1,y1,ax,ay,size,text,al=0): s.n(n,'Label','.',anchor_left=ax,anchor_right=ax,anchor_top=ay,anchor_bottom=ay,offset_left=x0,offset_top=y0,offset_right=x1,offset_bottom=y1,text=f'"{text}"',horizontal_alignment=al,**{'theme_override_font_sizes/font_size':size,'theme_override_constants/outline_size':8,'theme_override_colors/font_outline_color':'Color(0, 0, 0, 0.7)'})
lab('Online',-424,16,-24,100,1.0,0.0,28,'',2)
sb=lambda c,b:s.r('StyleBoxFlat',bg_color=c,border_color='Color(0.05, 0.06, 0.08, 0.9)',**{f'border_width_{q}':b for q in('left','top','right','bottom')},**{f'corner_radius_{q}':12 for q in('top_left','top_right','bottom_right','bottom_left')})
s.n('Progress','ProgressBar','.',visible='false',anchor_left=0.5,anchor_right=0.5,anchor_top=1.0,anchor_bottom=1.0,offset_left=-220.0,offset_top=-72.0,offset_right=220.0,offset_bottom=-40.0,mouse_filter=2,max_value=1.0,step=0.0,show_percentage='false',**{'theme_override_styles/background':sb('Color(0.05, 0.06, 0.08, 0.65)',4),'theme_override_styles/fill':sb('Color(1, 0.75, 0.1, 1)',4)})
tp=s.e('Script','res://levels/tuning_panel.gd')
s.nodes.append('[node name="Tuning" type="PanelContainer" parent="."]\n'+f'visible = false\nanchor_left = 1.0\nanchor_right = 1.0\noffset_left = -404.0\noffset_top = 16.0\noffset_right = -16.0\ngrow_horizontal = 0\nscript = {tp}\n')
s.n('Item','Panel',visible='false',anchor_top=1.0,anchor_bottom=1.0,offset_left=24.0,offset_top=-164.0,offset_right=164.0,offset_bottom=-24.0,**{'theme_override_styles/panel':s.r('StyleBoxFlat',bg_color='Color(0.09, 0.1, 0.13, 0.72)',border_width_left=3,border_width_top=3,border_width_right=3,border_width_bottom=3,border_color='Color(0.98, 0.78, 0.1, 1)',**{'corner_radius_'+c_:18 for c_ in('top_left','top_right','bottom_right','bottom_left')})})
s.n('Pie','Control',anchor_right=1.0,anchor_bottom=1.0,mouse_filter=2,visible='false',script=s.e('Script','res://levels/pie_splat.gd'))
s.n('Icon','TextureRect','Item',anchor_right=1.0,anchor_bottom=1.0,offset_left=10.0,offset_top=10.0,offset_right=-10.0,offset_bottom=-10.0,expand_mode=1,stretch_mode=5)
s.n('Ammo','Label','Item',visible='false',anchor_left=1.0,anchor_top=1.0,anchor_right=1.0,anchor_bottom=1.0,offset_left=-90.0,offset_top=-52.0,offset_right=-9.0,offset_bottom=-2.0,horizontal_alignment=2,vertical_alignment=2,**{'theme_override_colors/font_outline_color':'Color(0.07, 0.08, 0.11, 1)','theme_override_constants/outline_size':12,'theme_override_fonts/font':s.e('FontFile','res://menu/fonts/lilita_one.woff2'),'theme_override_font_sizes/font_size':38})
s.n('Spare','Label','Item',visible='false',anchor_left=1.0,anchor_top=1.0,anchor_right=1.0,anchor_bottom=1.0,offset_left=10.0,offset_top=-52.0,offset_right=110.0,offset_bottom=-2.0,horizontal_alignment=0,vertical_alignment=2,**{'theme_override_colors/font_outline_color':'Color(0.07, 0.08, 0.11, 1)','theme_override_constants/outline_size':9,'theme_override_fonts/font':s.e('FontFile','res://menu/fonts/lilita_one.woff2'),'theme_override_font_sizes/font_size':26})
s.save('levels/hud.tscn'); box.save('levels/test_box.tscn')
# start menu backdrop and main scene
s=Scene(); sc=s.e('Script','res://menu/backdrop.gd'); k=s.e('PackedScene','res://karts/kart.tscn'); dm=s.e('PackedScene','res://dummies/dummy.tscn'); c=s.e('PackedScene','res://levels/cone.tscn'); sh=s.e('Shader','res://levels/grid.gdshader'); st=s.e('Resource','res://karts/stats/office_chair.tres')
s.n('Backdrop','Node3D',None,script=sc)
sky=s.r('ProceduralSkyMaterial',sky_top_color='Color(0.45, 0.6, 0.75, 1)',sky_horizon_color='Color(0.8, 0.83, 0.85, 1)',ground_horizon_color='Color(0.8, 0.83, 0.85, 1)',ground_bottom_color='Color(0.5, 0.5, 0.5, 1)')
s.n('Environment','WorldEnvironment',environment=s.r('Environment',background_mode=2,sky=s.r('Sky',sky_material=sky),ambient_light_source=2,ambient_light_color='Color(0.75, 0.82, 0.95, 1)',ambient_light_energy=0.45,tonemap_mode=0))
s.n('Sun','DirectionalLight3D',transform=T(0,20,0,rx=-50,ry=-30),light_energy=0.75,shadow_enabled='true',directional_shadow_max_distance=30.0)
s.n('Floor','StaticBody3D',transform=T(0,-.5,0)); s.n('Shape','CollisionShape3D','Floor',shape=s.r('BoxShape3D',size=V(120,1,120))); s.n('Mesh','MeshInstance3D','Floor',mesh=s.r('BoxMesh',material=s.r('ShaderMaterial',shader=sh),size=V(120,1,120)))
s.n('Kart',None,inst=k,transform=T(1.5,.6,0,ry=150),stats=st)
s.n('Driver',None,inst=dm,transform=T(1.5,.1,3)); s.n('Friend',None,inst=dm,transform=T(3.4,.1,-.9,ry=195),paint='Color(0.3, 0.6, 0.95, 1)'); s.n('Friend2',None,inst=dm,transform=T(.1,.1,-1.6,ry=165),paint='Color(0.9, 0.3, 0.25, 1)')
s.n('Cone',None,inst=c,transform=T(.4,0,1.1))
s.n('Camera','Camera3D',transform=T(-.4,1.5,5.2,rx=-8),fov=50.0,current='true')
s.save('menu/backdrop.tscn')
s=Scene(); sc=s.e('Script','res://menu/game.gd'); on=s.e('Script','res://online/online.gd'); b,c=[s.e('PackedScene',f'res://menu/{x}.tscn') for x in('start_menu','pause_menu')]
s.n('Game','Node',None,process_mode=3,script=sc); s.n('Online','Node',script=on); s.n('StartMenu',None,inst=b); s.n('PauseMenu',None,inst=c)
sound(s,'Click','click',db=-6,flat=True); sound(s,'Tick','tick',db=-10,flat=True)
# menu/game.tscn is edited by hand now

# cardboard box
s=Scene(); m=s.mat((.72,.53,.33),0,.9); tp=s.mat((.85,.75,.55),0,.6)
s.n('CardboardBox','RigidBody3D',None,script=s.e('Script','res://levels/loose_thing.gd'),collision_layer=32,collision_mask=63,mass=2.0); s.nodes[-1]=s.nodes[-1].replace('type="RigidBody3D"]','type="RigidBody3D" groups=["props"]]')
s.box('Body',(.9,.9,.9),(0,.45,0),m); s.box('Tape',(.16,.91,.91),(0,.45,0),tp); s.n('Shape','CollisionShape3D',transform=T(0,.45,0),shape=s.r('BoxShape3D',size=V(.9,.9,.9)))
sound(s,'Knock','box',far=40); s.save('levels/cardboard_box.tscn')
# boost pad
s=Scene(); sc=s.e('Script','res://levels/boost_pad.gd'); s.n('BoostPad','Area3D',None,collision_layer=0,collision_mask=2,script=sc)
s.nodes[-1]+='plate_material = '+s.r('ShaderMaterial',shader=s.e('Shader','res://levels/boost_pad.gdshader'))+'\ncurtain_material = '+s.r('ShaderMaterial',shader=s.e('Shader','res://levels/glow.gdshader'))+'\n'
s.n('Shape','CollisionShape3D',transform=T(0,.7,0),shape=s.r('BoxShape3D',size=V(3.4,1.4,4)))
s.save('levels/boost_pad.tscn')
# ramp: the low edge faces +z, and the middle of its foot is the origin
s=Scene(); s.n('Ramp','StaticBody3D',None,physics_material_override=s.r('PhysicsMaterial',friction=0.1)); rw,rl_,rh=4.6,7.0,1.45
hz_=s.r('ShaderMaterial',shader=s.e('Shader','res://levels/hazard.gdshader')); st_=s.mat((.2,.36,.42),.1,.6)
s.n('Wedge','MeshInstance3D',transform=T(0,rh/2,-rl_/2,ry=90),mesh=s.r('PrismMesh',material=st_,left_to_right=1.0,size=V(rl_,rh,rw)))
an=atan2(rh,rl_)*180/pi; ln=(rh*rh+rl_*rl_)**.5; tp=s.r('StandardMaterial3D',albedo_color='Color(0.16, 0.17, 0.2, 1)',roughness=0.6); yl=s.r('StandardMaterial3D',shading_mode=0,albedo_color='Color(1.1, 0.8, 0.12, 1)')
s.n('Top','Node3D',transform=T(0,rh/2,-rl_/2,rx=an)); s.box('Deck',(rw+.04,.03,ln),(0,.0,0),tp,parent='Top')
for sx,q_ in((-1,'L'),(1,'R')):
    s.n('Edge'+q_,'MeshInstance3D','Top',transform=T(sx*(rw/2-.08),.02,0),mesh=s.r('BoxMesh',material=hz_,size=V(.26,.03,ln-.04)))
    for i in range(3): s.n(f'Chevron{q_}{i}','MeshInstance3D','Top',transform=T(sx*.62,.02,2-i*2,ry=sx*-35),mesh=s.r('BoxMesh',material=yl,size=V(1.6,.03,.42)))
s.n('Shape','CollisionShape3D',shape=s.r('ConvexPolygonShape3D',points='PackedVector3Array(%s)'%', '.join(f'{a:g}, {b:g}, {c:g}' for x in(-rw/2,rw/2) for a,b,c in((x,.015,0),(x,rh+.015,-rl_),(x,-.3,-rl_),(x,-.3,0)))))
s.save('levels/ramp.tscn')
s=Scene(); s.n('SpeedBump','StaticBody3D',None,physics_material_override=s.r('PhysicsMaterial',friction=0.1)); br,bh=1.3,.17
s.n('Mesh','MeshInstance3D',transform=T(0,bh-br,0,rz=90),mesh=s.r('CylinderMesh',material=s.r('ShaderMaterial',shader=s.e('Shader','res://levels/bump.gdshader')),top_radius=br,bottom_radius=br,height=15.0,radial_segments=48,rings=1))
s.n('Shape','CollisionShape3D',transform=T(0,bh-br,0,rz=90),shape=s.r('CylinderShape3D',radius=br,height=15.0)); s.save('levels/speed_bump.tscn')
# lab track
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__))); import trackshape as ts
s=Scene(); sc=s.e('Script','res://levels/lab_track.gd'); rs=s.e('Script','res://levels/track_road.gd'); rc=s.e('Script','res://levels/race.gd'); pd=s.e('Script','res://dummies/player_input.gd'); cc=s.e('Script','res://levels/follow_camera.gd'); dm=s.e('PackedScene','res://dummies/dummy.tscn'); hd=s.e('PackedScene','res://levels/hud.tscn')
c=s.e('PackedScene','res://levels/cone.tscn'); cb=s.e('PackedScene','res://levels/cardboard_box.tscn'); bp=s.e('PackedScene','res://levels/boost_pad.tscn'); rsh=s.e('Shader','res://levels/road.gdshader'); hz=s.e('Shader','res://levels/hazard.gdshader')
G=[s.e('Resource',f'res://karts/stats/{f}.tres') for f in('office_chair','bathtub','shopping_trolley')]; ks=s.e('Script','res://karts/kart_stats.gd')
s.n('LabTrack','Node3D',None,script=sc,garage=f'Array[{ks}]([{", ".join(G)}])')
env=s.r('Environment',background_mode=1,background_color='Color(0.38, 0.47, 0.53, 1)',ambient_light_source=2,ambient_light_color='Color(0.76, 0.82, 0.92, 1)',ambient_light_energy=0.42,tonemap_mode=2,tonemap_exposure=1.12,tonemap_white=4.0,glow_enabled='true',glow_intensity=0.8,glow_strength=1.1,glow_bloom=0.04,glow_hdr_threshold=1.0,adjustment_enabled='true',adjustment_contrast=1.05,adjustment_saturation=1.08,fog_enabled='true',fog_light_color='Color(0.42, 0.52, 0.59, 1)',fog_density=0.0021,fog_sky_affect=0.0)
s.n('Environment','WorldEnvironment',environment=env)
s.n('Lights','DirectionalLight3D',transform=T(0,20,0,rx=-58,ry=28),light_color='Color(1, 0.93, 0.82, 1)',light_energy=1.0,shadow_enabled='true',shadow_blur=1.5,shadow_normal_bias=3.0,shadow_bias=.06,directional_shadow_mode=1,directional_shadow_max_distance=80.0); fill(s,-150,.32,(.86,.92,1))
X0,X1,Z0,Z1=-250,205,-240,265; CX,CZ=(X0+X1)/2,(Z0+Z1)/2; W,D=X1-X0,Z1-Z0
ps=s.e('Shader','res://levels/panels.gdshader'); kbs=s.e('Shader','res://levels/kerb.gdshader')
def panels(col,size,**k): return s.r('ShaderMaterial',shader=ps,**{'shader_parameter/paint':'Color(%s, 1)'%', '.join(map(str,col)),'shader_parameter/panel_size':'Vector2(%s, %s)'%size},**{'shader_parameter/'+a:b for a,b in k.items()})
floor=panels((.25,.29,.32),(8,8),shine=.45); wall=panels((.56,.63,.65),(12,6),join_width=.08); walk=panels((.5,.52,.53),(2,2),join_width=.03); bank=panels((.36,.35,.33),(1.6,1.6),dirt=.5,join_width=.02,shine=.0); under=panels((.4,.43,.46),(4,4)); trim=s.mat((.16,.42,.47)); dark=s.mat((.13,.15,.18),.3,.6)
def block(n,size,at,m,ry=0,solid=True,parent='.',mesh=True):
    s.n(n,'StaticBody3D' if solid else 'Node3D',parent,transform=T(*at,ry=ry)); q=n if parent=='.' else parent+'/'+n
    s.n('Mesh','MeshInstance3D',q,mesh=box_mesh(size,m))
    if solid: s.n('Shape','CollisionShape3D',q,shape=box_shape(size))
_bm={}; _bs={}
def box_mesh(size,m):
    if (size,m) not in _bm: _bm[size,m]=s.r('BoxMesh',material=m,size=V(*size))
    return _bm[size,m]
def box_shape(size):
    if size not in _bs: _bs[size]=s.r('BoxShape3D',size=V(*size))
    return _bs[size]
block('Floor',(W,1,D),(CX,-.9,CZ),s.r('ShaderMaterial',shader=s.e('Shader','res://levels/floor.gdshader'),**{'shader_parameter/specks':s.e('Texture2D','res://levels/noise.png')}))
for n,at,size in(('North',(CX,14,Z0),(W,30,2)),('South',(CX,14,Z1),(W,30,2)),('West',(X0,14,CZ),(2,30,D)),('East',(X1,14,CZ),(2,30,D))):
    block('Wall'+n,size,at,wall); o=1.1*(1 if n in('North','West') else -1)
    block('Trim'+n,(size[0] if size[0]>2 else .3,1.6,size[2] if size[2]>2 else .3),(at[0]+(o if size[0]==2 else 0),5,at[2]+(o if size[2]==2 else 0)),trim,solid=False)
H=ts.handles(); n=len(ts.P); pts=[]
for i in list(range(n))+[0]: pts+=[*H[i][0],*H[i][1],*ts.P[i]]
cv=s.r('Curve3D',bake_interval=1.0,_data='{\n"points": PackedVector3Array(%s),\n"tilts": PackedFloat32Array(%s)\n}'%(', '.join(f'{x:.4g}' for x in pts),', '.join(['0']*(n+1))),point_count=n+1)
hzm=s.r('ShaderMaterial',shader=hz)
ls=s.e('Shader','res://levels/led_strip.gdshader')
s.n('Road','Path3D',curve=cv,script=rs,road_material=s.r('ShaderMaterial',shader=rsh),kerb_material=s.r('ShaderMaterial',shader=kbs),sidewalk_material=walk,bank_material=bank,wall_material=hzm,underside_material=under,hoop_material=s.r('ShaderMaterial',shader=ls,**{'shader_parameter/is_ring':'true','shader_parameter/chasers':3.0,'shader_parameter/paint':'Color(0.1, 0.75, 1, 1)'}),led_material=s.r('ShaderMaterial',shader=ls),corkscrew_from=1177.0,corkscrew_to=1287.0,jump_from=0.0,jump_to=0.0)
# placing things by distance along the road
from math import dist,atan2,hypot
S=ts.sample(); acc=[0]
for i in range(1,len(S)+1): acc.append(acc[-1]+dist(S[i-1],S[i%len(S)]))
import bisect,random
LEN=acc[-1]
def on(d,side,up=0):
    d%=LEN; i=min(bisect.bisect_right(acc,d)-1,len(S)-1); a,b=S[i],S[(i+1)%len(S)]; f=(d-acc[i])/(acc[i+1]-acc[i]); p=[a[k]+(b[k]-a[k])*f for k in range(3)]
    dx,dz=b[0]-a[0],b[2]-a[2]; h=hypot(dx,dz); return (p[0]-dz/h*side,p[1]+up,p[2]+dx/h*side),atan2(-dx,-dz)*180/pi
JF,JT=[min((d/10 for d in range(15000,17000)),key=lambda d:abs(on(d,0)[0][2]-z)+(99 if on(d,0)[0][1]<5 else 0)) for z in(129,151)]
s.nodes=[q.replace("jump_from = 0.0",f"jump_from = {JF}").replace("jump_to = 0.0",f"jump_to = {JT}") for q in s.nodes]; print("jump",JF,JT)
def bend(d): # degrees turned over 30 m, positive to the left
    return (on(d+15,0)[1]-on(d-15,0)[1]+180)%360-180
RAMPS=((124,3.5),(846,-3),(1955,0)); BUMPS=(222,690,1030,1410,1880,2358)
s.n('Props','Node3D'); k=0
def cone(d,side):
    global k; (x,y,z),_=on(d,side,.02 if abs(side)<7.5 else .16); s.n(f'Cone{k}',None,'Props',inst=c,transform=T(x,y,z)); k+=1
def boxes(d,sides,rows=2):
    global k
    for sd in sides:
        (x,y,z),r=on(d,sd,.02 if abs(sd)<7 else .16)
        for lvl in range(rows): s.n(f'Box{k}',None,'Props',inst=cb,transform=T(x,y+lvl*.92,z,ry=r)); k+=1
row=lambda a,b:[a+i*.95 for i in range(b)]
boxes(190,row(-6.6,5)); boxes(560,row(2.4,5)); boxes(1010,row(-1.45,4),3); boxes(1385,row(-6.6,5)); boxes(1790,row(1.5,5)); boxes(2180,row(-1.45,4),3)
boxes(300,row(1.2,4)); boxes(452,row(-6.8,3)); boxes(735,row(3,4),3); boxes(1075,row(2.6,4)); boxes(1676,row(-6.8,4)); boxes(1745,row(-6.6,3)); boxes(2030,row(-6.4,4),3); boxes(2310,row(2.8,4))
for i in range(7): cone(760+i*11,-3 if i%2 else 3)
for i in range(6): cone(1470+i*9,-4.5)
for i in range(6): cone(2290+i*11,3 if i%2 else -3)
for d,sd in((400,-4),(960,3.5),(1440,4),(2100,4.5)):
    for i in range(5): cone(d+i*8,sd)
for d,sd in RAMPS:
    for i in range(3):
        for x in(-1,1): cone(d-9-i*4,sd+x*(3.1+i*.7))
for i in range(5):
    for x in(-1,1): cone(1120+i*6,x*(7.2-i*.35))
s.n('ItemCrates','Node3D'); ic=s.e('PackedScene','res://items/item_crate.tscn'); q=0
for d in (240,490,930,1345,1650,1990,2250):
    for sd in (-5.4,-1.8,1.8,5.4):
        (x,y,z),_r=on(d,sd); s.n(f'Crate{q}',None,'ItemCrates',inst=ic,transform=T(x,y,z)); q+=1
for d,sd in RAMPS[:3]:
    for x in(-1.2,1.2):
        (x_,y,z),_r=on(d+15,sd+x,2.3); s.n(f'Crate{q}',None,'ItemCrates',inst=ic,transform=T(x_,y,z)); q+=1
s.n('Bumps','Node3D'); rmp=s.e('PackedScene','res://levels/ramp.tscn'); bmp=s.e('PackedScene','res://levels/speed_bump.tscn')
for i,(d,sd) in enumerate(RAMPS):
    (x,y,z),r=on(d,sd); (_x,y2,_z),_=on(d+4,sd); s.n(f'Ramp{i}',None,'Bumps',inst=rmp,transform=Tt(x,y,z,atan2(y2-y,4)*180/pi,r))
for i,d in enumerate(BUMPS):
    for j in range(3):
        (x,y,z),r=on(d+j*5,0); (_x,y2,_z),_=on(d+j*5+1,0); s.n(f'Bump{i}_{j}',None,'Bumps',inst=bmp,transform=Tt(x,y,z,atan2(y2-y,1)*180/pi,r))
s.n('BoostPads','Node3D')
PADS=((90,3.5),(330,-3.5),(640,3),(880,-3),(1325,0),(1438,-.5),(1680,-3.5),(1930,3),(2110,-3),(2390,3.5),(JF-27,-1.9),(JF-27,1.9))
for d,_s in PADS:
    for b in BUMPS: assert not b-8<d<b+18,('pad on a bump',d,b)
for i,(d,sd) in enumerate(PADS):
    (x,y,z),r=on(d,sd,.01); (x2,y2,z2),_=on(d+4,sd,.01); pitch=atan2(y2-y,4)*180/pi
    s.n(f'Pad{i}',None,'BoostPads',inst=bp,transform=T(x,y,z,rx=pitch,ry=r) if abs(pitch)>.2 else T(x,y,z,ry=r))
ws=s.e('Script','res://items/weapon_spot.gd'); s.n('Weapons','Node3D'); q=0
for k_,at in ((19,on(560,8.2,.5)[0]),(19,on(1500,-8.2,.5)[0]),(19,(-228,.1,-222)),(18,on(2230,8.2,.5)[0]),(18,(122,.1,168)),(21,on(980,-8.2,.5)[0]),(21,(0,.1,-100))):
    s.n(f'Spot{q}','Marker3D','Weapons',transform=T(*at),script=ws,kind=k_,seconds=25.0); q+=1
s.n('Chickens','Node3D',script=s.e('Script','res://levels/chickens.gd'),road='NodePath("../Road")'); s.nodes[-1]=s.nodes[-1].replace('parent="."]','parent="." node_paths=PackedStringArray("road")]')
def sign(n,text,tr,size,parent='.',col='Color(1, 1, 1, 1)'): s.n(n,'Label3D',parent,transform=tr,text=f'"{text}"',font_size=size,pixel_size=0.02,modulate=col,outline_size=0,double_sided='false')
# the net under the jump
(nx,ny,nz),nr=on((JF+JT)/2,0); s.n('BounceNet','Area3D',transform=T(nx,5.1,nz,ry=nr),collision_layer=0,collision_mask=14); s.nodes[-1]=s.nodes[-1].replace('type="Area3D" parent="."]','type="Area3D" parent="." node_paths=PackedStringArray("road")]')+f'\nscript = {s.e("Script","res://levels/bounce_net.gd")}\nroad = NodePath("../Road")\n'
NW,NL=23,JT-JF-.6; s.n('Shape','CollisionShape3D','BounceNet',transform=T(0,.35,0),shape=box_shape((NW,1.9,round(NL,1))))
s.n('Net','MeshInstance3D','BounceNet',mesh=s.r('PlaneMesh',size=f'Vector2({NW}, {NL:.1f})',subdivide_width=14,subdivide_depth=14),material_override=s.r('ShaderMaterial',shader=s.e('Shader','res://levels/net.gdshader')),cast_shadow=0)
for q,sz,at in(('Left',(.35,.35,NL),(-NW/2,0,0)),('Right',(.35,.35,NL),(NW/2,0,0)),('Near',(NW,.35,.35),(0,0,NL/2)),('Far',(NW,.35,.35),(0,0,-NL/2))): s.n('Frame'+q,'MeshInstance3D','BounceNet',transform=T(*at),mesh=box_mesh(sz,hzm))
[s.n(f'Leg{k}','MeshInstance3D','BounceNet',transform=T((k%2*2-1)*NW/2,-2.8,(k//2*2-1)*NL/2),mesh=box_mesh((.35,5.6,.35),hzm)) for k in range(4)]
s.n('Sound','AudioStreamPlayer3D','BounceNet',stream=s.e('AudioStream','res://sounds/boing.wav'),unit_size=18.0,max_distance=90.0)
# gantries over the road
s.n('Gantries','Node3D'); beam=s.mat((.1,.11,.14)); yel='Color(0.98, 0.78, 0.1, 1)'
for i,(d,text) in enumerate(((0,'CRASH LAB'),(610,'SLOW DOWN'),(1138,'KEEP LIMBS INSIDE'),(JF-56,'MIND THE GAP'),(1700,'LOW CEILING'),(2060,'ALMOST THERE'))):
    (x,y,z),r=on(d,0); g=f'Gantry{i}'; s.n(g,'Node3D','Gantries',transform=T(x,y,z,ry=r)); g='Gantries/'+g
    for q,sx in(('L',-10.9),('R',10.9)): s.box('Post'+q,(.56,8,.56),(sx,3.5,0),dark,parent=g)
    s.box('Beam',(22.4,1.8,.6),(0,7,0),beam,parent=g); sign('Title',text,T(0,7,.35),80,g,yel)
# arrow boards on the outside of sharp corners
s.n('Arrows','Node3D'); ab=0; d=60
while d<LEN-40:
    b=bend(d)
    if abs(b)>38 and all(abs(bend(d+e))<=abs(b)+.01 for e in range(-24,25,3)):
        for e in(-12,0,12):
            side=(1 if b>0 else -1)*10.25; (x,y,z),r=on(d+e,side,1.95); q=f'Board{ab}'; ab+=1
            s.n(q,'Node3D','Arrows',transform=T(x,y,z,ry=r+(1 if b>0 else -1)*-38)); s.box('Back',(3.4,1.3,.12),(0,0,0),beam,parent='Arrows/'+q); s.box('Pole',(.16,2.7,.16),(0,-.85,-.12),dark,parent='Arrows/'+q); sign('Text','<<<' if b>0 else '>>>',T(0,.08,.08),98,'Arrows/'+q,yel)
        d+=40
    d+=3
# big signs on the walls
teal='Color(0.12, 0.36, 0.42, 1)'; red='Color(0.62, 0.12, 0.09, 1)'
for n_,text,tr,size,col in(('SafetySign','SAFETY FIRST',T(90,20,Z0+1.06),520,teal),('DaysSign','0 DAYS SINCE LAST ACCIDENT',T(X0+1.06,20,40,ry=90),330,red),('ExitSign','NO EXIT',T(X1-1.06,20,-60,ry=-90),520,red)): sign(n_,text,tr,size,col=col)
# lamps and roof beams, kept out of the way of the light
s.n('Ceiling','Node3D'); lamp=s.r('StandardMaterial3D',shading_mode=0,albedo_color='Color(1.5, 1.45, 1.3, 1)')
q=0
for ix in range(6):
    x=X0+45+ix*73
    s.n(f'Beam{ix}','MeshInstance3D','Ceiling',transform=T(x,27.5,CZ),mesh=box_mesh((1.2,1.6,D),dark),cast_shadow=0)
    for iz in range(8): s.n(f'Lamp{q}','MeshInstance3D','Ceiling',transform=T(x,25.5,Z0+35+iz*62),mesh=box_mesh((2,.3,14),lamp),cast_shadow=0); [s.n(f'Rod{q}_{e}','MeshInstance3D','Ceiling',transform=T(x,26.2,Z0+35+iz*62+(e*2-1)*5),mesh=box_mesh((.12,1.3,.12),beam),cast_shadow=0) for e in(0,1)]; q+=1
# clutter on the lab floor, well away from the road
rnd=random.Random(7); s.n('Clutter','Node3D'); crate=[panels(cc_,(2.4,2.4),join_width=.12,dirt=.35) for cc_ in((.45,.33,.2),(.2,.36,.42),(.5,.2,.14))]; steel=s.mat((.5,.53,.56),.4,.5)
flat=[(a[0],a[2]) for a in S[::4]]; used=[]; q=0; science=[]
while len(used)<95:
    x,z=rnd.uniform(X0+10,X1-10),rnd.uniform(Z0+10,Z1-10); near=min(hypot(x-a,z-b) for a,b in flat)
    if near<19 or near>60 or any(hypot(x-a,z-b)<11 for a,b in used): continue
    used.append((x,z)); r=rnd.choice((0,90,rnd.uniform(0,90))); kind=rnd.random()
    if near<34 and kind<.55: science.append((x,z)); continue
    if kind<.6:
        m=rnd.choice(crate); block(f'Crate{q}',(3,3,3),(x,1.1,z),m,r,parent='Clutter'); q+=1
        if rnd.random()<.7: block(f'Crate{q}',(3,3,3),(x+3.3*cos(-r*pi/180),1.1,z+3.3*sin(-r*pi/180)),rnd.choice(crate),r,parent='Clutter'); q+=1
        if rnd.random()<.6: block(f'Crate{q}',(3,3,3),(x+.5,4.1,z),rnd.choice(crate),r+12,parent='Clutter'); q+=1
    elif kind<.85: block(f'Rack{q}',(9,6,2.4),(x,2.6,z),steel,r,parent='Clutter'); q+=1
    else: block(f'Tank{q}',(4,9,4),(x,4.1,z),trim,r,parent='Clutter'); q+=1
# lab equipment beside the road, facing it
s.n('Science','Node3D'); lds=s.e('Shader','res://levels/leds.gdshader'); scr=s.e('Shader','res://levels/screen.gdshader'); led=s.r('ShaderMaterial',shader=lds); shell=s.mat((.13,.14,.17),.2,.5); white=s.mat((.8,.83,.85),.1,.4)
quad=lambda w,h,m: s.r('QuadMesh',material=m,size=f'Vector2({w}, {h})')
rack_q=quad(2.6,4.6,led); paints=('0.2, 1, 0.6','0.25, 0.75, 1','1, 0.65, 0.15'); scrs=[s.r('ShaderMaterial',shader=scr,**{'shader_parameter/kind':k_,'shader_parameter/seed':float(k_*3+c_),'shader_parameter/paint':f'Color({paints[c_]}, 1)'}) for k_ in range(3) for c_ in range(3)]
desk_q=[quad(2.2,1.4,m_) for m_ in scrs]; big_q=[quad(26,13,m_) for m_ in scrs]
liquids=[(s.r('StandardMaterial3D',transparency=1,shading_mode=0,albedo_color=f'Color({c_}, 0.42)'),f'Color({c_}, 1)') for c_ in('0.25, 1, 0.45','0.2, 0.75, 1','1, 0.35, 0.75')]
skin=s.mat((.98,.78,.1)); eye=s.mat((.02,.02,.02),0,.2); head_m=s.r('SphereMesh',material=skin,radius=.55,height=1.1); eye_m=s.r('SphereMesh',material=eye,radius=.1,height=.2); tank_m=[s.r('CylinderMesh',material=m_,top_radius=1.3,bottom_radius=1.3,height=4.4,radial_segments=20) for m_,_ in liquids]; cap_m=s.r('CylinderMesh',material=shell,top_radius=1.5,bottom_radius=1.6,height=.7,radial_segments=20)
tank_s=s.r('CylinderShape3D',radius=1.6,height=6.0)
for i,(x,z) in enumerate(science):
    a,b=min(flat,key=lambda f:hypot(x-f[0],z-f[1])); r=atan2(a-x,b-z)*180/pi; g=f'Kit{i}'; s.n(g,'Node3D','Science',transform=T(x,-.4,z,ry=r)); g='Science/'+g; kd=i%4
    if kd in(0,2):
        for j in range(3):
            ox=(j-1)*3; s.n(f'Rack{j}','MeshInstance3D',g,transform=T(ox,2.5,0),mesh=box_mesh((2.8,5,1.8),shell)); s.n(f'Lights{j}','MeshInstance3D',g,transform=T(ox,2.5,.92),mesh=rack_q)
        size=(8.8,5,1.8); at=(0,2.5,0)
    elif kd==1:
        for j in range(3):
            s.n(f'Cap{j}','MeshInstance3D',g,transform=T((j-1)*4,.35,0),mesh=cap_m); s.n(f'Lid{j}','MeshInstance3D',g,transform=T((j-1)*4,5.4,0),mesh=cap_m); s.n(f'Head{j}','MeshInstance3D',g,transform=T((j-1)*4,2.7+.3*j,0,rz=15*(j-1)),mesh=head_m)
            for sx in(-1,1): s.n(f'Eye{j}{"LR"[sx>0]}','MeshInstance3D',g+f'/Head{j}',transform=T(sx*.2,.08,.49),mesh=eye_m)
            s.n(f'Tank{j}','MeshInstance3D',g,transform=T((j-1)*4,2.9,0),mesh=tank_m[(i+j)%3],cast_shadow=0)
        size=(11,6,3); at=(0,3,0)
    else:
        s.n('Desk','MeshInstance3D',g,transform=T(0,.75,0),mesh=box_mesh((8,1.5,2),white)); size=(8,3.4,2); at=(0,1.7,0)
        for j in range(3): s.n(f'Back{j}','MeshInstance3D',g,transform=T((j-1)*2.6,2.5,0,ry=(1-j)*12),mesh=box_mesh((2.4,1.6,.2),shell)); s.n(f'Stand{j}','MeshInstance3D',g,transform=T((j-1)*2.6,1.7,-.02),mesh=box_mesh((.5,.5,.12),shell)); s.n(f'Screen{j}','MeshInstance3D',g,transform=T((j-1)*2.6+(1-j)*.025,2.5,.12,ry=(1-j)*12),mesh=desk_q[(i+j*4)%9])
    s.n('Body','StaticBody3D',g); s.n('Shape','CollisionShape3D',g+'/Body',transform=T(*at),shape=box_shape(size))
for i,(x,z,r) in enumerate(((X1-1.05,40,-90),(X1-1.05,-150,-90),(-40,Z0+1.05,0),(X0+1.05,-60,90),(X0+1.05,130,90),(90,Z1-1.05,180),(-170,Z1-1.05,180))): s.n(f'WallScreen{i}','MeshInstance3D','Science',transform=T(x,14,z,ry=r),mesh=big_q[(i*4)%9],cast_shadow=0)
# people, each at a crossing with stripes painted across the road
s.nodes.append('[node name="Crowd" type="Node3D" parent="." node_paths=PackedStringArray("road", "race")]\n'+f'script = {s.e("Script","res://people/crowd.gd")}\nroad = NodePath("../Road")\nrace = NodePath("../Race")\n')
WK=[s.e('PackedScene',f'res://people/{q}.tscn') for q in('bystander','inspector','subject_zero')]; prnd=random.Random(5)
stripe=box_mesh((.9,.02,3.6),s.mat((.88,.88,.84),0,.8)); s.n('Crossings','Node3D'); q=0; coats=((.6,.62,.65),(.82,.74,.58),(.45,.62,.6),(.66,.5,.42),(.55,.6,.45),(.5,.52,.66),(.72,.58,.62),(.4,.42,.45))
def person(kind,d,sd,col=None):
    global q
    (x,y,z),r=on(d,sd,.16); s.n(f'Person{q}',None,'Crowd',inst=WK[kind],transform=T(x,y,z,ry=r+(90 if sd>0 else -90)),**({'paint':'Color(%s, 1)'%', '.join(map(str,col))} if col else {})); q+=1
CROSSINGS=((62,4),(275,2),(425,2),(790,3),(905,3),(1095,2),(1495,2),(1720,2),(1845,3),(2225,2))
for ci,(d,many) in enumerate(CROSSINGS+((2085,0),)):
    for i in range(8): (x,y,z),r=on(d,-6.3+i*1.8,.012); (_x,y1,_z),_=on(d+1.5,-6.3+i*1.8); (_x,y0,_z),_=on(d-1.5,-6.3+i*1.8); s.n(f'Stripe{ci}_{i}','MeshInstance3D','Crossings',transform=Tt(x,y,z,atan2(y1-y0,3)*180/pi,r),mesh=stripe,cast_shadow=0)
    for i in range(many): person(0,d+(i-(many-1)/2)*1.6,8.7*(-1)**i,coats[(ci*3+i)%8])
for d,sd in((150,8.7),(700,-8.7),(1000,8.7),(1960,-8.7)): person(1,d,sd)
person(2,2085,-6)
# ads
s.n('Ads','Node3D')
for i,(d,sd,f) in enumerate(((100,1,'dentissimo'),(700,-1,'ohmy'),(1090,1,'brickwell'),(1900,1,'dentissimo'),(2230,-1,'ohmy'))):
    (x,y,z),r=on(d,sd*19); s.n(f'Ad{i}',None,'Ads',inst=s.e('PackedScene',f'res://ads/billboard_{f}.tscn'),transform=T(x,y-.5,z,ry=r-sd*14))
s.n('Karts','Node3D')
s.n('Player',None,inst=dm)
s.nodes.append('[node name="PlayerInput" type="Node" parent="Player" node_paths=PackedStringArray("camera")]\n'+f'script = {pd}\ncamera = NodePath("../../FollowCamera")\n')
s.nodes.append('[node name="FollowCamera" type="Camera3D" parent="." node_paths=PackedStringArray("target")]\n'+f'current = true\nfar = 750.0\nscript = {cc}\ntarget = NodePath("../Player")\n')
s.nodes.append('[node name="Race" type="Node" parent="." node_paths=PackedStringArray("road")]\n'+f'script = {rc}\nroad = NodePath("../Road")\n')
s.n('HUD',None,inst=hd)
s.nodes.append('[node name="RaceCamera" type="Camera3D" parent="." node_paths=PackedStringArray("road", "race", "player", "behind_player")]\n'+f'far = 750.0\nscript = {s.e("Script","res://levels/race_camera.gd")}\nroad = NodePath("../Road")\nrace = NodePath("../Race")\nplayer = NodePath("../Player")\nbehind_player = NodePath("../FollowCamera")\n')
s.nodes.append('[node name="RocketStart" type="Node" parent="." node_paths=PackedStringArray("race", "player")]\n'+f'script = {s.e("Script","res://levels/rocket_start.gd")}\nrace = NodePath("../Race")\nplayer = NodePath("../Player")\n')
s.nodes.append('[node name="RaceText" type="CanvasLayer" parent="." node_paths=PackedStringArray("race", "camera", "player")]\n'+f'script = {s.e("Script","res://levels/race_text.gd")}\nrace = NodePath("../Race")\ncamera = NodePath("../RaceCamera")\nplayer = NodePath("../Player")\n')
lil=s.e('FontFile','res://menu/fonts/lilita_one.woff2'); th=s.e('Theme','res://menu/theme.tres')
def box_(n,typ,x0,y0,x1,y1,ax,ay,bx=None,by=None,parent='RaceText',inst=None,**k): s.n(n,typ,parent,inst=inst,anchor_left=ax,anchor_right=ax if bx is None else bx,anchor_top=ay,anchor_bottom=ay if by is None else by,offset_left=float(x0),offset_top=float(y0),offset_right=float(x1),offset_bottom=float(y1),**k)
def rl(n,x0,y0,x1,y1,ax,ay,size,al=1,parent='RaceText',font=lil,col='Color(1, 1, 1, 1)'): box_(n,'Label',x0,y0,x1,y1,ax,ay,parent=parent,theme=th,horizontal_alignment=al,vertical_alignment=1,mouse_filter=2,**{'theme_override_fonts/font':font,'theme_override_font_sizes/font_size':size,'theme_override_constants/outline_size':14,'theme_override_colors/font_color':col,'theme_override_colors/font_outline_color':'Color(0.04, 0.045, 0.06, 0.85)'})
box_('BarTop','ColorRect',0,0,0,0,0.0,0.0,1.0,0.0,color='Color(0, 0, 0, 1)',mouse_filter=2); box_('BarBottom','ColorRect',0,0,0,0,0.0,1.0,1.0,1.0,color='Color(0, 0, 0, 1)',mouse_filter=2)
gold='Color(1, 0.82, 0.2, 1)'
rl('Place',26,14,300,94,0.0,0.0,72,0); rl('Lap',-300,16,300,56,0.5,0.0,28); rl('Big',-500,-180,500,-50,0.5,0.5,92); rl('StartsIn',-500,60,500,110,0.5,0.0,32); rl('Watching',-500,-66,500,-10,0.5,1.0,30)
box_('Title','Control',0,0,0,0,0.0,1.0,mouse_filter=2); rl('Name',48,-220,900,-130,0.0,0.0,84,0,'RaceText/Title',col=gold); rl('Laps',52,-134,900,-94,0.0,0.0,32,0,'RaceText/Title')
box_('Standings',None,24,102,214,120,0.0,0.0,inst=s.e('PackedScene','res://levels/leaderboard.tscn'),visible='false')
box_('Results','Control',0,0,0,0,0.0,0.0,1.0,1.0,mouse_filter=2,visible='false'); rl('Heading',44,-268,734,-198,0.0,0.5,60,0,'RaceText/Results',col=gold); s.nodes[-1]+='text = "Results"\n'
box_('Board',None,40,-186,730,170,0.0,0.5,parent='RaceText/Results',inst=s.e('PackedScene','res://levels/results_board.tscn')); rl('Awards',46,186,730,262,0.0,0.5,24,0,'RaceText/Results')
box_('Map','Control',-256,-224,-22,-22,1.0,1.0,mouse_filter=2,visible='false',script=s.e('Script','res://levels/track_map.gd')); s.nodes[-1]=s.nodes[-1].replace(']\n',' node_paths=PackedStringArray("race", "player")]\n',1).rstrip()+'\nrace = NodePath("../../Race")\nplayer = NodePath("../../Player")\n'; box_('Dots','Control',0,0,0,0,0.0,0.0,1.0,1.0,parent='RaceText/Map',mouse_filter=2)
s.nodes.append('[node name="RaceSounds" type="Node" parent="." node_paths=PackedStringArray("race", "player")]\n'+f'script = {s.e("Script","res://levels/race_sounds.gd")}\nrace = NodePath("../Race")\nplayer = NodePath("../Player")\n')
for n,f in(('Beep','beep'),('Go','go'),('Lap','lap'),('Finish','finish')): sound(s,n,f,'RaceSounds',-6,flat=True)
s.save('levels/lab_track.tscn')

# superglue, the big red button and the jetpack
s=Scene(); s.n('Glue','Node3D',None); wh=s.mat((.95,.95,.93),0,.4); gn=s.mat((.35,.9,.3),0,.3); s.cyl('Tube',.13,.16,.42,(0,-.02,0),wh); s.cyl('Band',.147,.153,.16,(0,-.04,0),gn); s.cyl('Neck',.05,.12,.1,(0,.24,0),wh); s.cyl('Nozzle',.015,.04,.18,(0,.36,0),s.mat((.9,.15,.1),0,.4)); s.cyl('Foot',.17,.17,.03,(0,-.24,0),s.mat((.2,.2,.22))); sph(s,'Drip',.035,(0,.45,0),gn); s.save('items/glue.tscn')
s=Scene(); s.n('Malfunction','Node3D',None); s.box('Box',(.46,.22,.46),(0,-.08,0),s.mat((.98,.78,.1),0,.5)); s.box('Trim',(.48,.05,.48),(0,-.17,0),s.mat((.07,.07,.08))); s.cyl('Collar',.17,.17,.05,(0,.05,0),s.mat((.3,.32,.35),.5,.4)); s.cyl('Button',.135,.14,.12,(0,.11,0),s.r('StandardMaterial3D',albedo_color='Color(0.95, 0.06, 0.05, 1)',roughness=.25,emission_enabled='true',emission='Color(0.6, 0.02, 0.01, 1)')); s.save('items/malfunction.tscn')
s=Scene(); s.n('Jetpack','Node3D',None); rd=s.mat((.88,.16,.1),.2,.35); sl=s.mat((.72,.75,.8),.6,.3); dk=s.mat((.1,.1,.12),0,.7)
for x in(-.13,.13): q='LR'[x>0]; s.cyl('Tank'+q,.11,.11,.42,(x,0,0),rd); sph(s,'Cap'+q,.11,(x,.21,0),sl); s.cyl('Nozzle'+q,.05,.095,.13,(x,-.27,0),dk); s.cyl('Ring'+q,.114,.114,.04,(x,.06,0),sl)
s.box('Plate',(.2,.3,.06),(0,0,-.05),dk); s.box('FinL',(.12,.16,.02),(-.27,-.12,0),sl,rx=0); s.box('FinR',(.12,.16,.02),(.27,-.12,0),sl); s.save('items/jetpack.tscn')
s=Scene(); s.n('GoldenWheel','Node3D',None); go=s.r('StandardMaterial3D',albedo_color='Color(1, 0.76, 0.18, 1)',metallic=.75,roughness=.22,emission_enabled='true',emission='Color(0.55, 0.32, 0.02, 1)'); s.n('Rim','MeshInstance3D',transform=T(0,0,0,rx=90),mesh=s.r('TorusMesh',material=go,inner_radius=.2,outer_radius=.29,rings=28,ring_segments=10)); s.cyl('Hub',.09,.09,.08,(0,0,0),go,rx=90); [s.n(f'Spoke{i}','MeshInstance3D',transform=T(.13*sin(a),.13*cos(a),0,rz=-a*180/pi),mesh=s.r('BoxMesh',material=go,size=V(.06,.24,.04))) for i,a in enumerate((pi/2,-pi/2,pi))]; [sph(s,f'Stud{i}',.03,(.245*sin(i*pi/4),.245*cos(i*pi/4),-.045),s.mat((.85,.1,.08),.1,.2)) for i in range(8)]; s.save('items/golden_wheel.tscn')
# strands between two karts: one metre long, stretched along z
s=Scene(); s.n('GlueRope','Node3D',None); go=s.r('StandardMaterial3D',albedo_color='Color(0.45, 0.95, 0.4, 1)',roughness=.12,emission_enabled='true',emission='Color(0.05, 0.25, 0.04, 1)')
for q,(x0,y0,x1,y1,w) in enumerate(((0,0,0,0,.12),(-.3,.1,.22,-.08,.06),(.3,.12,-.2,-.05,.06),(-.15,-.15,.3,.14,.05),(.12,-.16,-.32,.12,.05))):
    a=atan2(x1-x0,1)*180/pi; b=atan2(y1-y0,1)*180/pi
    s.n(f'Strand{q}','MeshInstance3D',transform=T((x0+x1)/2,(y0+y1)/2,0,rx=90+b,ry=a),cast_shadow=0,mesh=s.r('CylinderMesh',material=go,top_radius=w,bottom_radius=w,height=1.02,radial_segments=8,rings=1))
s.save('items/glue_rope.tscn')
# a chicken for the road, about knee high
s=Scene(); s.n('RoadChicken','Node3D',None); fe=s.mat((.97,.95,.9),0,.8); rd=s.mat((.9,.12,.1),0,.5); og=s.mat((1,.55,.1),0,.5); far={'visibility_range_end':95.0}
def cp(n,typ,at,m,parent='Body',rx=0,rz=0,**k): s.n(n,'MeshInstance3D',parent,transform=T(*at,rx=rx,rz=rz),mesh=s.r(typ,material=m,**k),**far)
s.n('Body','Node3D'); cp('Belly','SphereMesh',(0,.34,.02),fe,rx=0,radius=.19,height=.36,radial_segments=10,rings=6); s.nodes[-1]=s.nodes[-1].replace('Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1,','Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1.3,')
cp('Tail','CylinderMesh',(0,.48,.26),fe,rx=50,top_radius=.12,bottom_radius=.05,height=.2,radial_segments=6,rings=0)
s.n('Head','Node3D','Body',transform=T(0,.5,-.18)); cp('Neck','CylinderMesh',(0,.02,0),fe,'Body/Head',rx=-14,top_radius=.07,bottom_radius=.11,height=.22,radial_segments=8,rings=0); cp('Skull','SphereMesh',(0,.16,-.03),fe,'Body/Head',radius=.085,height=.17,radial_segments=8,rings=5); cp('Comb','BoxMesh',(0,.26,-.02),rd,'Body/Head',size=V(.025,.08,.12)); cp('Beak','CylinderMesh',(0,.15,-.14),og,'Body/Head',rx=-90,top_radius=.005,bottom_radius=.032,height=.09,radial_segments=6,rings=0); cp('Wattle','BoxMesh',(0,.08,-.11),rd,'Body/Head',size=V(.025,.06,.03))
for x in(-.17,.17): q='LR'[x>0]; s.n('Wing'+q,'Node3D','Body',transform=T(x,.4,.02)); cp('Feathers','SphereMesh',(0,-.04,.03),fe,'Body/Wing'+q,radius=.13,height=.2,radial_segments=8,rings=4); s.nodes[-1]=s.nodes[-1].replace('Transform3D(1,','Transform3D(0.3,')
for x in(-.07,.07): q='LR'[x>0]; s.n('Leg'+q,'Node3D',transform=T(x,.2,.02)); cp('Shin','CylinderMesh',(0,-.09,0),og,'Leg'+q,top_radius=.014,bottom_radius=.014,height=.2,radial_segments=5,rings=0); cp('Foot','BoxMesh',(0,-.185,-.03),og,'Leg'+q,size=V(.07,.015,.11))
s.save('levels/road_chicken.tscn')

# weapons for the break room, pointing forward
s=Scene(); s.n('Club','Node3D',None); st_=s.mat((.8,.82,.86),.7,.25); s.cyl('Shaft',.016,.02,.95,(0,0,-.42),st_,rx=90); s.cyl('Grip',.028,.034,.26,(0,0,.06),s.mat((.12,.12,.13),0,.8),rx=90); s.box('Head',(.07,.24,.11),(0,-.09,-.9),st_,rx=12); s.box('Face',(.075,.12,.03),(0,-.12,-.95),s.mat((.85,.12,.1),0,.4),rx=12); s.save('items/club.tscn')
s=Scene(); s.n('Lid','Node3D',None); tin=s.mat((.62,.66,.7),.7,.35); s.cyl('Plate',.42,.45,.05,(0,0,-.08),tin,rx=-90); s.cyl('Dome',.2,.38,.07,(0,0,-.13),tin,rx=-90); s.cyl('Knob',.05,.07,.06,(0,0,-.19),s.mat((.4,.43,.47),.7,.4),rx=-90); s.box('Dent',(.2,.03,.02),(.14,.15,-.12),s.mat((.42,.45,.5),.6,.5)); s.box('Strap',(.06,.3,.03),(0,0,0),s.mat((.3,.18,.1))); s.save('items/lid.tscn')
s=Scene(); s.n('Chicken','Node3D',None); ye=s.mat((1,.82,.2),0,.45); rd=s.mat((.9,.12,.1),0,.4); og=s.mat((1,.5,.08),0,.4); bk=s.mat((.02,.02,.02),0,.2)
sph(s,'Body',.12,(0,0,-.28),ye,(1,.9,1.6)); s.cyl('Neck',.05,.08,.34,(0,.02,-.58),ye,rx=-86); sph(s,'Head',.085,(0,.04,-.77),ye); s.box('Comb',(.02,.09,.11),(0,.13,-.77),rd); s.cyl('Beak',.01,.035,.1,(0,.02,-.88),og,rx=-90)
for x,q in((-.07,'L'),(.07,'R')): sph(s,'Eye'+q,.02,(x,.07,-.81),bk); s.cyl('Leg'+q,.018,.022,.34,(x*.7,0,.04),og,rx=90); s.box('Foot'+q,(.07,.02,.09),(x*.7,0,.22),og); sph(s,'Wing'+q,.07,(x*1.6,.01,-.26),ye,(.4,.8,1.6))
s.save('items/chicken.tscn')
def aimer(s,x,y,z,m,tip):
    # a square to look through, with a bead in the middle
    for n,sz,at in (('T',(.076,.01,.012),(0,.033)),('B',(.076,.01,.012),(0,-.033)),('L',(.01,.076,.012),(-.033,0)),('R',(.01,.076,.012),(.033,0))): s.box('Aim'+n,sz,(x+at[0],y+at[1],z),m)
    s.box('AimPost',(.008,.03,.008),(x,y-.016,z),tip)
s=Scene(); s.n('Blunderbuss','Node3D',None); wd=s.mat((.45,.24,.12)); br=s.mat((.85,.62,.2),.7,.3); s.box('Stock',(.08,.16,.34),(0,-.05,.28),wd,rx=14); s.box('Body',(.09,.11,.4),(0,0,-.02),wd); s.cyl('Barrel',.06,.05,.5,(0,.05,-.34),br,rx=-90); s.cyl('Horn',.19,.06,.2,(0,.05,-.66),br,rx=-90); s.cyl('Hole',.16,.16,.01,(0,.05,-.757),s.mat((.03,.03,.03)),rx=-90); s.box('Hammer',(.03,.13,.04),(0,.1,.08),br,rx=-25); sph(s,'NutA',.03,(.06,.09,-.1),s.mat((.6,.62,.68),.6,.3)); s.box('BeadPost',(.012,.05,.02),(0,.22,-.735),br); sph(s,'Bead',.014,(0,.248,-.735),s.mat((1,.42,.08),0,.5)); s.save('items/blunderbuss.tscn')
s=Scene(); s.n('Tennis','Node3D',None); gr=s.mat((.12,.42,.3),0,.45); wh=s.mat((.93,.93,.9),0,.5); ball=s.mat((.8,.95,.15),0,.8); s.box('Body',(.15,.17,.42),(0,0,.02),gr); s.cyl('Barrel',.09,.09,.36,(0,.02,-.34),wh,rx=90); s.cyl('Muzzle',.105,.105,.06,(0,.02,-.52),gr,rx=90); s.cyl('Hole',.08,.08,.01,(0,.02,-.555),s.mat((.03,.03,.03)),rx=90); s.cyl('Hopper',.17,.09,.2,(0,.19,.02),wh); s.box('Handle',(.06,.2,.08),(0,-.16,.1),gr,rx=12)
for i,(x,y,z) in enumerate(((-.07,.3,-.04),(.07,.3,-.03),(0,.31,.08),(0,.36,0))): sph(s,f'Ball{i}',.075,(x,y,z),ball)
s.box('AimArm',(.175,.02,.03),(-.1475,.05,-.1),gr); s.box('AimStalk',(.014,.1,.014),(-.23,.095,-.1),gr); aimer(s,-.23,.175,-.1,gr,s.mat((1,.42,.08),0,.5)); s.save('items/tennis.tscn')
# --- army things: three guns, a humvee and a tank
s=Scene(); s.n('Rifle','Node3D',None); gm=s.mat((.13,.14,.15),.3,.45); ol=s.mat((.34,.4,.2),0,.6); tip=s.mat((1,.42,.08),0,.5)
s.box('Body',(.07,.13,.4),(0,0,0),gm); s.box('Guard',(.085,.09,.3),(0,.01,-.33),ol); s.cyl('Barrel',.018,.018,.24,(0,.02,-.58),gm,rx=90); s.cyl('Tip',.032,.032,.07,(0,.02,-.71),tip,rx=90)
s.box('Stock',(.06,.14,.26),(0,-.03,.32),ol); s.box('Handle',(.05,.17,.07),(0,-.14,.1),gm,rx=14); 
# the magazine bends towards the barrel, in three pieces
at_=(-.045,-.112); mids=[]
for a_ in(7,20,33): step_=(-.085*cos(a_*pi/180),-.085*sin(a_*pi/180)); mids.append((at_[0]+step_[0]/2,at_[1]+step_[1]/2,a_)); at_=(at_[0]+step_[0],at_[1]+step_[1])
y0_,z0_,a0_=mids[0]; s.box('Magazine',(.05,.107,.1),(0,y0_,z0_),tip,rx=a0_)
for n_,(y_,z_,a_) in zip(('Bend','End'),mids[1:]): c_,d_=cos(a0_*pi/180),sin(a0_*pi/180); s.box(n_,(.05+.003*(1+(n_=='End')),.107,.1),(0,(y_-y0_)*c_+(z_-z0_)*d_,(z_-z0_)*c_-(y_-y0_)*d_),tip,rx=a_-a0_,parent='Magazine')
s.box('Rail',(.03,.03,.34),(0,.08,0),gm); s.box('Sight',(.02,.07,.03),(0,.09,-.44),gm); s.box('Bead',(.01,.026,.01),(0,.127,-.44),tip); s.box('RearL',(.012,.05,.02),(-.022,.115,.13),gm); s.box('RearR',(.012,.05,.02),(.022,.115,.13),gm); s.box('RearFoot',(.056,.012,.02),(0,.097,.13),gm); s.save('items/rifle.tscn')
s=Scene(); s.n('Bazooka','Node3D',None); ol=s.mat((.3,.36,.18),0,.6); dk=s.mat((.1,.1,.1),.2,.5); red=s.mat((.85,.2,.12),0,.5); yl=s.mat((.95,.75,.15),0,.6)
s.cyl('Tube',.1,.1,1.1,(0,.05,-.05),ol,rx=90); s.cyl('Front',.14,.12,.1,(0,.05,-.62),dk,rx=-90); s.cyl('Back',.16,.1,.16,(0,.05,.56),dk,rx=90); s.cyl('Band',.107,.107,.07,(0,.05,-.4),yl,rx=90)
s.cyl('Rocket',.07,.085,.16,(0,.05,-.68),red,rx=-90); s.cyl('Nose',.0,.07,.12,(0,.05,-.82),red,rx=-90); s.box('Handle',(.05,.18,.07),(0,-.13,.05),dk,rx=12); s.box('Grip',(.05,.14,.06),(0,-.1,-.28),dk); s.box('AimArm',(.13,.02,.03),(-.145,.07,-.2),dk); s.box('AimStalk',(.014,.09,.014),(-.2,.11,-.2),dk); aimer(s,-.2,.185,-.2,dk,s.mat((1,.42,.08),0,.5)); s.save('items/bazooka.tscn')
s=Scene(); s.n('Sniper','Node3D',None); wd=s.mat((.42,.25,.13)); gm=s.mat((.12,.13,.15),.4,.4); gl=s.mat((.25,.6,.85),.2,.15); tip=s.mat((1,.42,.08),0,.5)
s.box('Stock',(.065,.15,.4),(0,-.04,.3),wd,rx=8); s.box('Body',(.065,.09,.55),(0,0,-.08),wd); s.cyl('Barrel',.02,.026,.85,(0,.045,-.75),gm,rx=-90); s.cyl('Tip',.035,.035,.08,(0,.045,-1.2),tip,rx=90)
s.cyl('Scope',.042,.042,.32,(0,.14,-.05),gm,rx=90); s.cyl('ScopeFront',.06,.045,.08,(0,.14,-.24),gm,rx=-90); s.cyl('Lens',.05,.05,.01,(0,.14,-.283),gl,rx=90); s.cyl('Eyepiece',.03,.03,.01,(0,.14,.115),gl,rx=90); s.box('MountA',(.03,.06,.03),(0,.085,.04),gm); s.box('MountB',(.03,.06,.03),(0,.085,-.14),gm); s.cyl('Bolt',.014,.014,.1,(.07,.03,.06),gm,rz=90); s.box('Handle',(.05,.14,.07),(0,-.11,.12),wd,rx=20)
s.box('LegL',(.018,.24,.018),(-.05,-.08,-.62),gm,rx=20); s.box('LegR',(.018,.24,.018),(.05,-.08,-.62),gm,rx=20); s.save('items/sniper.tscn')
def label(s,name,words,at,ry=0,rx=0,size=40,c='1, 1, 1',parent='.',px=.004): s.n(name,'Label3D',parent,transform=T(*at,rx=rx,ry=ry),text='"%s"'%words,font=s.e('FontFile','res://menu/fonts/lilita_one.woff2'),font_size=size,pixel_size=px,modulate=f'Color({c}, 1)',outline_size=0,double_sided='false',visibility_range_end=40.0)
# humvee, for karts one and a half times as big
s=Scene(); s.n('Humvee','Node3D',None); g=s.mat((.36,.41,.22),0,.65); g2=s.mat((.27,.31,.16),0,.7); dk=s.mat((.1,.1,.1),.1,.6); st_=s.mat((.35,.36,.36),.6,.45); tan_=s.mat((.62,.52,.34)); lt=s.r('StandardMaterial3D',albedo_color='Color(1, 0.95, 0.75, 1)',emission_enabled='true',emission='Color(1, 0.9, 0.6, 1)',emission_energy_multiplier=1.2)
s.box('Tub',(1.55,.16,3.3),(0,0,0),g2); s.box('Hood',(1.5,.4,1.05),(0,.3,-1.2),g); s.box('HoodRidge',(.7,.06,.9),(0,.53,-1.2),g2); s.box('Grille',(1.2,.3,.05),(0,.3,-1.74),dk)
for i in range(7): s.box(f'Slat{i}',(.05,.28,.03),(-.42+i*.14,.3,-1.775),g)
for x,n in((-.62,'L'),(.62,'R')): s.cyl('Light'+n,.1,.1,.05,(x,.32,-1.76),lt,rx=90)
s.box('Bumper',(1.75,.16,.14),(0,.02,-1.82),st_); s.box('BumperBack',(1.75,.16,.12),(0,.02,1.72),st_)
for x,n in((-.95,'L'),(.95,'R')):
    for z,k_ in((-1.02,'F'),(1.02,'B')): s.box(f'Fender{n}{k_}',(.42,.08,1.05),(x,.32,z),g); s.box(f'FenderTip{n}{k_}',(.42,.08,.24),(x,.24,z+(-.58 if k_=='F' else .58)),g,rx=(-35 if k_=='F' else 35))
    s.box('Door'+n,(.09,.42,1.0),(x*.84,.26,.12),g); s.box('Sill'+n,(.13,.06,1.05),(x*.84,.49,.12),g2)
    s.box('ScreenPost'+n,(.07,.62,.07),(x*.76,.78,-.6),g2,rx=-14); s.box('Post'+n,(.08,1.62,.08),(x*.8,.93,.92),g2); s.box('PostFront'+n,(.08,.68,.08),(x*.8,1.4,-.46),g2,rx=0); s.box('RailSide'+n,(.08,.08,1.46),(x*.8,1.74,.23),g2)
s.box('ScreenTop',(1.5,.07,.07),(0,1.07,-.53),g2); s.box('RailFront',(1.6,.08,.08),(0,1.74,-.46),g2); s.box('RailBack',(1.6,.08,.08),(0,1.74,.92),g2); s.box('PlankL',(.3,.05,1.4),(-.52,1.74,.23),g); s.box('PlankR',(.3,.05,1.4),(.52,1.74,.23),g)
s.box('Seat',(.75,.16,.6),(0,.12,.34),tan_); s.box('SeatBack',(.75,.75,.12),(0,.5,.72),tan_,rx=8); s.box('Deck',(1.5,.32,.8),(0,.24,1.28),g)
s.cyl('Spare',.36,.36,.2,(0,.5,1.8),dk,rx=90); s.cyl('SpareHub',.15,.15,.22,(0,.5,1.8),st_,rx=90); s.cyl('Aerial',.012,.02,1.5,(-.7,1.2,1.6),dk)
label(s,'Boast','MY OTHER KART IS A TANK',(0,.03,1.79),ry=0,size=30,c='0.95, 0.9, 0.75'); label(s,'NumberL','07',(-.85,.27,.1),ry=-90,size=90,c='0.95, 0.9, 0.75'); label(s,'NumberR','07',(.85,.27,.1),ry=90,size=90,c='0.95, 0.9, 0.75')
s.n('Turret','Node3D',transform=T(0,1.8,.2)); s.n('Ring','MeshInstance3D','Turret',mesh=s.r('TorusMesh',material=dk,inner_radius=.32,outer_radius=.42,rings=24,ring_segments=8)); s.cyl('Stand',.05,.08,.24,(0,.1,-.2),st_,parent='Turret'); s.box('ShieldL',(.3,.42,.04),(-.25,.24,-.34),g,parent='Turret'); s.box('ShieldR',(.3,.42,.04),(.25,.24,-.34),g,parent='Turret')
s.n('Barrel','Node3D','Turret',transform=T(0,.24,-.15)); B='Turret/Barrel'; s.box('Block',(.13,.16,.5),(0,0,.05),dk,parent=B); s.cyl('Tube',.032,.032,.75,(0,.02,-.52),dk,rx=90,parent=B); s.cyl('Sleeve',.055,.055,.4,(0,.02,-.36),st_,rx=90,parent=B); s.cyl('End',.05,.05,.09,(0,.02,-.9),s.mat((1,.42,.08),0,.5),rx=90,parent=B); s.box('AmmoBox',(.16,.2,.24),(.16,-.02,.05),g2,parent=B); s.box('Handles',(.3,.04,.04),(0,0,.36),dk,parent=B); s.n('Muzzle','Marker3D',B,transform=T(0,.02,-1.0))
s.solid('Tub',(1.6,.2,3.4),(0,0,0)); s.solid('Hood',(1.6,.45,1.15),(0,.3,-1.2)); s.solid('Deck',(1.5,.6,.8),(0,.35,1.28)); s.solid('SeatBack',(.75,.75,.14),(0,.5,.72),8)
for x,n in((-.8,'Left'),(.8,'Right')): s.solid('Side'+n,(.12,.5,1.1),(x,.26,.12)); s.solid('Plank'+n,(.35,.08,1.5),(x*.65,1.74,.23))
steering(s,.6,-.22,62,.6,st_); s.save('karts/bodies/humvee.tscn')
def wrap(n,file,r1,r2,h,wide,at,par,c='Color(0.95, 0.93, 0.84, 1)',turn=0.0,both=False,scene=None):
    # words that follow something round and upright: a slightly bigger copy of it that only shows the letters
    from PIL import Image
    q_=scene or s; im=Image.open(file+'.png'); m=q_.r('ShaderMaterial',shader=q_.e('Shader','res://looks/wrapped_words.gdshader'),**{'shader_parameter/words':q_.e('Texture2D',f'res://{file}.png'),'shader_parameter/paint':c,'shader_parameter/radius':(r1+r2)/2,'shader_parameter/size':f'Vector2({wide}, {wide*im.height/im.width:.4f})','shader_parameter/turn':float(turn),'shader_parameter/is_on_both_sides':'true' if both else 'false'})
    q_.n(n,'MeshInstance3D',par,transform=at,cast_shadow=0,mesh=q_.r('CylinderMesh',material=m,top_radius=float(r1),bottom_radius=float(r2),height=float(h),radial_segments=28,rings=1,cap_top='false',cap_bottom='false'))
# tank, for karts almost twice as big. The driver sits in the turret, with the wheel on top.
s=Scene(); trd=s.e('Script','res://karts/bodies/tank.gd'); s.n('Tank','Node3D',None,script=trd); g=s.mat((.34,.39,.21),0,.65); g2=s.mat((.25,.29,.15),0,.7); dk=s.mat((.09,.09,.1),.2,.55); st_=s.mat((.4,.41,.4),.6,.45); tan_=s.mat((.62,.52,.34)); tsh=s.e('Shader','res://karts/bodies/treads.gdshader')
s.box('Hull',(1.9,.72,3.3),(0,-.27,0),g); s.box('Top',(2.5,.22,3.1),(0,.13,.1),g); s.box('Nose',(1.9,.12,.72),(0,-.09,-1.72),g,rx=-32); s.box('Chin',(1.9,.36,.62),(0,-.44,-1.72),g); s.box('Tow',(.5,.1,.1),(0,-.5,-2.05),g2); s.box('Engine',(1.5,.12,.8),(0,.28,1.2),g2)
for i in range(6): s.box(f'Vent{i}',(1.2,.03,.05),(0,.35,.9+i*.12),dk)
for x,n in((-1.22,'L'),(1.22,'R')):
    tm=s.r('ShaderMaterial',shader=tsh,resource_local_to_scene='true')
    s.box('Tread'+n,(.56,.8,3.0),(x,-.5,0),tm)
    for z,k_ in((-1.5,'F'),(1.5,'B')): s.cyl(f'Tread{n}{k_}',.4,.4,.56,(x,-.5,z),tm,rz=90)
    for i in range(5): s.cyl(f'Wheel{n}{i}',.27,.27,.6,(x,-.52,-1.2+i*.6),g2,rz=90); s.cyl(f'Cap{n}{i}',.09,.09,.64,(x,-.52,-1.2+i*.6),st_,rz=90)
    s.box('Guard'+n,(.6,.06,3.5),(x,-.04,0),g); s.cyl('Light'+n,.09,.09,.08,(x*.7,.12,-1.5),s.r('StandardMaterial3D',albedo_color='Color(1, 0.95, 0.75, 1)',emission_enabled='true',emission='Color(1, 0.9, 0.6, 1)'),rx=90)
    s.cyl('Exhaust'+n,.08,.08,.5,(x*.6,.3,1.6),dk,rx=70)
s.n('Turret','Node3D',transform=T(0,.24,.2)); s.cyl('Drum',.78,.96,.5,(0,.25,0),g,parent='Turret'); s.box('Cheeks',(1.3,.34,.6),(0,.22,-.62),g,parent='Turret'); s.box('Bustle',(1.1,.34,.6),(0,.27,.95),g,parent='Turret'); s.n('Hatch','MeshInstance3D','Turret',transform=T(0,.51,0),mesh=s.r('TorusMesh',material=dk,inner_radius=.42,outer_radius=.52,rings=24,ring_segments=8)); s.cyl('Lid',.44,.44,.06,(0,.86,.58),g2,rx=82,parent='Turret'); s.cyl('Aerial',.012,.02,1.7,(-.5,1.2,1.1),dk,parent='Turret'); s.box('Flag',(.02,.24,.4),(-.5,1.9,1.31),s.mat((1,.45,.05)),parent='Turret'); s.box('Roll',(.9,.2,.2),(0,.52,1.1),tan_,parent='Turret')
wrap('Number','karts/bodies/thirteen',.79,.97,.5,.44,T(0,.25,0),'Turret',turn=pi/2,both=True); label(s,'Boast','STUDENT DRIVER',(0,.13,1.67),ry=0,size=44,c='1, 0.85, 0.2')
s.n('Barrel','Node3D','Turret',transform=T(0,.24,-.8)); s.box('Mantlet',(.6,.4,.36),(0,0,-.1),g2,parent=B); s.cyl('Tube',.1,.12,1.8,(0,0,-1.1),g,rx=-90,parent=B); s.cyl('Sleeve',.15,.15,.3,(0,0,-1.2),g2,rx=90,parent=B); s.cyl('End',.17,.17,.26,(0,0,-2.05),dk,rx=90,parent=B); s.cyl('Hole',.1,.1,.01,(0,0,-2.185),s.mat((.01,.01,.01)),rx=90,parent=B); s.n('Muzzle','Marker3D',B,transform=T(0,0,-2.3))
s.solid('Hull',(3.0,1.0,3.7),(0,-.28,0)); s.solid('Turret',(1.6,.52,1.6),(0,.5,.2)); steering(s,.98,-.28,60,.5,st_); s.save('karts/bodies/tank.tscn')
s=Scene(); s.n('Cue','Node3D',None); s.cyl('Butt',.016,.022,.5,(0,0,-.05),s.mat((.12,.08,.07),0,.35),rx=-90); s.cyl('Shaft',.009,.016,1.0,(0,0,-.8),s.mat((.85,.65,.38),0,.4),rx=-90); s.cyl('Ferrule',.009,.009,.03,(0,0,-1.31),s.mat((.95,.95,.92)),rx=-90); s.cyl('Tip',.009,.009,.012,(0,0,-1.33),s.mat((.15,.4,.75),0,.9),rx=-90); s.cyl('Ring',.0225,.0225,.02,(0,0,.02),s.mat((.85,.62,.2),.6,.3),rx=-90); s.save('items/cue.tscn')
# things to throw
def loose(name,path,mass,fn,sh,at,knock='box'):
    global s
    s=Scene(); s.n(name,'RigidBody3D',None,script=s.e('Script','res://levels/loose_thing.gd'),collision_layer=32,collision_mask=63,mass=mass); s.nodes[-1]=s.nodes[-1].replace('type="RigidBody3D"]','type="RigidBody3D" groups=["props"]]'); fn(s); s.n('Shape','CollisionShape3D',transform=T(*at),shape=sh(s)); sound(s,'Knock',knock,db=-6,far=45); s.save(path)
def stool_look(s,parent='.'):
    ch=s.mat((.75,.77,.8),.7,.3); s.cyl('Seat',.24,.22,.1,(0,.75,0),s.mat((.72,.1,.1),0,.4),parent=parent); s.cyl('Ring',.245,.245,.03,(0,.71,0),ch,parent=parent); s.cyl('Pole',.035,.035,.68,(0,.36,0),ch,parent=parent); s.cyl('Foot',.05,.2,.05,(0,.025,0),ch,parent=parent); s.cyl('Rest',.14,.14,.02,(0,.28,0),ch,parent=parent)
loose('Stool','breakroom/stool.tscn',6.0,stool_look,lambda s:s.r('CylinderShape3D',height=.8,radius=.22),(0,.4,0))
def mug_look(s,parent='.'):
    gl=s.mat((.55,.58,.62),.4,.3); s.cyl('Cup',.075,.07,.17,(0,.085,0),gl,parent=parent); s.cyl('Oil',.064,.064,.01,(0,.168,0),s.mat((.03,.025,.02),.4,.05),parent=parent); s.box('HandleTop',(.06,.02,.025),(.1,.13,0),gl,parent=parent); s.box('HandleSide',(.02,.09,.025),(.125,.09,0),gl,parent=parent); s.box('HandleLow',(.06,.02,.025),(.1,.05,0),gl,parent=parent)
loose('Mug','breakroom/mug.tscn',1.0,mug_look,lambda s:s.r('CylinderShape3D',height=.17,radius=.08),(0,.085,0),'thud')
s=Scene(); s.n('HeldMug','Node3D',None); s.n('Look','Node3D',transform=T(0,-.09,0)); mug_look(s,'Look'); s.save('breakroom/held_mug.tscn')
def can_look(s): s.cyl('Can',.12,.12,.34,(0,.17,0),s.mat((.12,.2,.62),0,.4)); s.cyl('Band',.123,.123,.12,(0,.17,0),s.mat((.98,.78,.1),0,.4)); s.cyl('Lid',.11,.12,.02,(0,.35,0),s.mat((.75,.77,.8),.6,.3))
loose('OilCan','breakroom/oil_can.tscn',2.0,can_look,lambda s:s.r('CylinderShape3D',height=.35,radius=.12),(0,.175,0),'clang')
# the break room
s=Scene(); W,D,H=30,22,6.4; ic=lambda f:s.e('PackedScene',f); lil=s.e('FontFile','res://menu/fonts/lilita_one.woff2')
G=[s.e('Resource',f'res://karts/stats/{f}.tres') for f in('office_chair','bathtub','shopping_trolley')]; ks=s.e('Script','res://karts/kart_stats.gd')
s.n('BreakRoom','Node3D',None,script=s.e('Script','res://breakroom/break_room.gd'),garage=f'Array[{ks}]([{", ".join(G)}])')
s.n('Environment','WorldEnvironment',environment=s.r('Environment',background_mode=1,background_color='Color(0.05, 0.04, 0.04, 1)',ambient_light_source=2,ambient_light_color='Color(0.74, 0.68, 0.76, 1)',ambient_light_energy=0.32,tonemap_mode=2,tonemap_exposure=1.15,tonemap_white=5.0,glow_enabled='true',glow_intensity=0.85,glow_strength=1.05,glow_bloom=0.03,glow_hdr_threshold=1.0,adjustment_enabled='true',adjustment_contrast=1.04,adjustment_saturation=1.05))
s.n('Lamps','DirectionalLight3D',transform=T(0,5,0,rx=-72,ry=25),light_color='Color(1, 0.86, 0.66, 1)',light_energy=0.34,shadow_enabled='true',shadow_blur=1.5,shadow_normal_bias=3.0,shadow_bias=.06,directional_shadow_mode=0,directional_shadow_max_distance=34.0); fill(s,-150,.22,(1,.9,.85))
def glowm(c,e=1.6): return s.r('StandardMaterial3D',shading_mode=0,albedo_color='Color(%s, 1)'%', '.join(str(x*e) for x in c))
for i,(x,y,z,c,e,r) in enumerate(((-6,3.4,-8.2,(1,.66,.32),1.3,6),(6,3.4,-8.2,(1,.66,.32),1.3,6),(0,4.6,-9.3,(1,.25,.55),2.2,8),(-9,4.2,4,(1,.74,.45),.8,9),(8,4.2,4,(1,.74,.45),.8,9),(-13,2.4,8.4,(.3,.8,1),2.0,6))): s.n(f'Glow{i}','OmniLight3D',transform=T(x,y,z),light_color='Color(%s, 1)'%', '.join(map(str,c)),light_energy=float(e),omni_range=float(r))
s.n('Room','Node3D'); wall=s.mat((.36,.24,.17),0,.85); dado=s.mat((.2,.12,.08),0,.7); trimm=s.mat((.55,.36,.18),0,.6); tilem=s.r('ShaderMaterial',shader=s.e('Shader','res://breakroom/checkers.gdshader'),**{'shader_parameter/specks':s.e('Texture2D','res://levels/noise.png')})
def block(n,size,at,m,par='Room',ry=0,cast=True):
    s.n(n,'StaticBody3D',par,transform=T(*at,ry=ry)); s.n('Shape','CollisionShape3D',f'{par}/{n}',shape=s.r('BoxShape3D',size=V(*size))); s.n('Mesh','MeshInstance3D',f'{par}/{n}',mesh=s.r('BoxMesh',material=m,size=V(*size)),**({} if cast else {'cast_shadow':0}))
def look(n,size,at,m,par='Room',ry=0,rx=0): s.n(n,'MeshInstance3D',par,transform=T(*at,ry=ry,rx=rx),mesh=s.r('BoxMesh',material=m,size=V(*size)))
block('Floor',(W+2,1,D+2),(0,-.5,0),tilem); block('Ceiling',(W+2,1,D+2),(0,H+.5,0),s.mat((.16,.12,.1),0,.9),cast=False)
# PATIO: the south wall is two pieces with a doorway between them, instead of one
PX0,PX1,PH=9.5,12.5,2.8
for n,x,z,sx,sz in(('North',0,-D/2-.5,W+2,1),('South',(PX0-W/2-1)/2,D/2+.5,PX0+W/2+1,1),('SouthEast',(PX1+W/2+1)/2,D/2+.5,W/2+1-PX1,1),('West',-W/2-.5,0,1,D)): # PATIO
    block(n,(sx,H,sz),(x,H/2,z),wall,cast=False)
    ix=.52 if x<0 else -.52 if x>0 else 0; iz=.52 if z<0 else -.52 if z>0 else 0
    if sx>1: ix=0 # PATIO
    look(n+'Dado',(sx if sx>1 else .06,1.2,sz if sz>1 else .06),(x+ix,.6,z+iz),dado); look(n+'Rail',(sx if sx>1 else .12,.1,sz if sz>1 else .12),(x+ix,1.24,z+iz),trimm)
# PATIO: over the doorway, and its frame
block('PatioOver',(PX1-PX0,H-PH,1),((PX0+PX1)/2,(H+PH)/2,D/2+.5),wall,cast=False)
for q_ in(-1,1): look('PatioPost'+'LR'[q_>0],(.16,PH+.16,1.16),((PX0+PX1)/2+q_*(PX1-PX0)/2,(PH+.16)/2,D/2+.5),trimm)
look('PatioLintel',(PX1-PX0+.16,.17,1.16),((PX0+PX1)/2,PH+.08,D/2+.5),trimm)
# the east wall has an archway to the hall with the race doors, which is as long as it needs to be
RACES=(('LabTrack','CRASH LAB',(.3,.8,1)),('GolfTrack','MINI GOLF',(.35,.95,.4)),('WestTrack','BOOMTOWN',(1,.55,.15)),('ArmyTrack','CAMP CRUMPLE',(.7,.85,.2)),('MineTrack','CRUMPLE MINE',(1,.72,.2)),('SpaceTrack','NOWHERE ROCK',(.65,.45,1)),('HouseTrack','THE BIG HOUSE',(1,.45,.6)),('TreeTrack','THE TREEHOUSE',(.45,.85,.3)),('HighwayTrack','RUSH HOUR',(1,.45,.12)),('BayTrack','WHIPLASH BAY',(.15,.85,.75)),('MoonTrack','LUNAR IMPACT',(.75,.8,1)),('SoccerArena','THE DUMMY DOME',(1,.35,.25)),('IslandBattle','CRASH ISLAND',(1,.8,.35)),('SnowBattle','COLD SNAP',(.55,.85,1)),('CityBattle','WRECKINGHAM',(.95,.6,.5)),('HordeBattle','FORT SCRAP',(1,.5,.2)),('RollerRink','ROLLER RINK',(1,.3,.75)),('StuntBowl','THE STUNT BOWL',(.2,.85,.8)))
DW,DH=3.0,2.6; AW,AH=5.0,3.4; HX,HZ,HH,GAP=W/2+1,3.5,4.0,4.4; PER=(len(RACES)+1)//2; HL=PER*GAP+.4; HM=HX+HL/2
for sd,q_ in((-1,'N'),(1,'S')):
    l_=D/2-AW/2; m_=sd*(AW/2+l_/2)
    block('East'+q_,(1,H,l_),(W/2+.5,H/2,m_),wall,cast=False); look(f'East{q_}Dado',(.06,1.2,l_),(W/2-.02,.6,m_),dado); look(f'East{q_}Rail',(.12,.1,l_),(W/2-.02,1.24,m_),trimm)
    look('ArchPost'+q_,(1.16,AH+.16,.16),(W/2+.5,(AH+.16)/2,sd*AW/2),trimm)
block('ArchOver',(1,H-AH,AW),(W/2+.5,(H+AH)/2,0),wall,cast=False); look('ArchLintel',(1.16,.17,AW+.16),(W/2+.5,AH+.08,0),trimm)
tunm=lambda c: s.r('ShaderMaterial',shader=s.e('Shader','res://breakroom/tunnel.gdshader'),**{'shader_parameter/color':'Color(%s, %s, %s, 1)'%c}); tun=tunm((.2,.21,.24)); tunf=tunm((.3,.31,.34)); tuns=tunm((.98,.78,.1))
block('HallFloor',(HL,1,2*HZ+2),(HM,-.5,0),tilem); block('HallCeiling',(HL,.4,2*HZ+2),(HM,HH+.2,0),s.mat((.16,.12,.1),0,.9),cast=False); block('HallEnd',(1,HH,2*HZ+2),(HX+HL+.5,HH/2,0),wall,cast=False)
look('HallEndDado',(.06,1.2,2*HZ),(HX+HL-.02,.6,0),dado); look('HallEndRail',(.12,.1,2*HZ),(HX+HL-.02,1.24,0),trimm)
DOORS=[]
for sd,q_ in((-1,'N'),(1,'S')):
    here=[HX+.2+GAP*(i+.5) for i in range(PER)]; edges=[HX]+[q for x in here for q in(x-DW/2,x+DW/2)]+[HX+HL]; DOORS.append(here); fz=sd*HZ
    for i in range(PER+1):
        a_,b_=edges[2*i],edges[2*i+1]; m_,l_=(a_+b_)/2,b_-a_
        block(f'Hall{q_}{i}',(l_,HH,1),(m_,HH/2,fz+sd*.5),wall,cast=False); look(f'Hall{q_}{i}Dado',(l_,1.2,.06),(m_,.6,fz-sd*.02),dado); look(f'Hall{q_}{i}Rail',(l_,.1,.12),(m_,1.24,fz-sd*.02),trimm)
    for i,x in enumerate(here):
        block(f'Over{q_}{i}',(DW,HH-DH,1),(x,(HH+DH)/2,fz+sd*.5),wall,cast=False)
        if 2*i+(sd>0)>=len(RACES): block(f'Hall{q_}{i}Shut',(DW,DH,1),(x,DH/2,fz+sd*.5),wall,cast=False); continue
        block(f'TunnelFloor{q_}{i}',(DW,1,6),(x,-.5,fz+sd*4),tunf); block(f'TunnelTop{q_}{i}',(DW+.8,.4,6),(x,DH+.2,fz+sd*4),tun,cast=False)
        for w_ in(-1,1): block(f'TunnelSide{q_}{i}{"LR"[w_>0]}',(.4,DH,6),(x+w_*(DW/2+.2),DH/2,fz+sd*4),tun,cast=False)
        block(f'TunnelEnd{q_}{i}',(DW,DH,.4),(x,DH/2,fz+sd*7),tun,cast=False)
        for j in range(3): look(f'Stripe{q_}{i}{j}',(DW,.02,.5),(x,.012,fz+sd*(1.9+j*1.6)),tuns)
for i in range(PER): look(f'HallLamp{i}',(1.7,.07,.3),(HX+.2+GAP*(i+.5),HH-.04,0),glowm((1,.86,.62),1.7))
for i in range(2): s.n(f'HallGlow{i}','OmniLight3D',transform=T(HX+HL*(.25+.5*i),3.0,0),light_color='Color(1, 0.8, 0.55, 1)',light_energy=1.5,omni_range=8.5)
# a checkered band on the wall at the end
look('Flag',(.05,1.0,2*HZ),(HX+HL-.03,2.6,0),s.mat((.07,.07,.08),0,.8)); fw=s.mat((.92,.9,.86),0,.8)
for i in range(14): look(f'FlagBit{i}',(.05,.49,.5),(HX+HL-.05,2.35+.5*(i%2),-HZ+.25+i*.5),fw)
for i in range(5): look(f'Beam{i}',(.4,.5,D),(-12+i*6,H-.25,0),dado); s.nodes[-1]=s.nodes[-1].rstrip()+'\ncast_shadow = 0\n'
# bar
s.n('Bar','Node3D'); top=s.mat((.5,.28,.12),0,.25); front=s.mat((.28,.15,.09),0,.6); br=s.mat((.85,.62,.2),.7,.3)
block('Counter',(15,1.0,.7),(0,.5,-7.35),front,'Bar'); block('Top',(15.4,.1,1.0),(0,1.05,-7.3),top,'Bar'); look('FootRail',(15,.05,.05),(0,.22,-6.85),br,'Bar'); [look(f'FootArm{i}',(.04,.04,.2),(x_,.22,-6.93),br,'Bar') for i,x_ in enumerate((-7,-3.5,0,3.5,7))]; look('Strip',(15,.04,.02),(0,.93,-6.99),glowm((1,.35,.15)),'Bar')
for i in range(11): look(f'Panel{i}',(1.1,.6,.03),(-6.8+i*1.36,.5,-6.99),top,'Bar')
for r in range(3): look(f'Shelf{r}',(11,.06,.4),(0,1.7+r*.75,-10.75),top,'Bar'); look(f'ShelfGlow{r}',(11,.03,.02),(0,1.66+r*.75,-10.54),glowm((1,.6,.2)),'Bar')
bot=[s.mat(c,0,.25) for c in((.1,.09,.06),(.55,.3,.05),(.12,.4,.25),(.6,.1,.08),(.15,.25,.6),(.85,.65,.1))]; bm=[s.r('CylinderMesh',material=m_,top_radius=.075,bottom_radius=.085,height=.34,radial_segments=8,rings=1) for m_ in bot]; nm=[s.r('CylinderMesh',material=m_,top_radius=.03,bottom_radius=.045,height=.16,radial_segments=6,rings=1) for m_ in bot]
import random; rb=random.Random(4)
for r in range(3):
    for i in range(16):
        q=rb.randrange(6); x=-5.1+i*.68+rb.uniform(-.1,.1); y=1.73+r*.75; s.n(f'Bottle{r}_{i}','MeshInstance3D','Bar',transform=T(x,y+.17,-10.72),mesh=bm[q],cast_shadow=0); 
        if rb.random()<.6: s.n(f'Neck{r}_{i}','MeshInstance3D','Bar',transform=T(x,y+.42,-10.72),mesh=nm[q],cast_shadow=0)
for x,n in((-6.4,'Left'),(6.4,'Right')):
    s.n('Barrel'+n,'StaticBody3D','Bar',transform=T(x*1.02,.65,-10.1)); s.n('Shape','CollisionShape3D','Bar/Barrel'+n,shape=s.r('CylinderShape3D',height=1.3,radius=.5)); s.n('Mesh','MeshInstance3D','Bar/Barrel'+n,mesh=s.r('CylinderMesh',material=s.r('ShaderMaterial',shader=s.e('Shader','res://breakroom/barrel.gdshader'),**{'shader_parameter/label':s.e('Texture2D','res://breakroom/oil_label.png')}),top_radius=.5,bottom_radius=.5,height=1.3,radial_segments=24,rings=1))
for i,x in enumerate((-2.2,0,2.2)): s.n(f'Tap{i}','MeshInstance3D','Bar',transform=T(x,1.3,-7.45),mesh=s.r('CylinderMesh',material=br,top_radius=.04,bottom_radius=.05,height=.42,radial_segments=8,rings=1)); look(f'TapArm{i}',(.05,.05,.2),(x,1.46,-7.55),br,'Bar'); look(f'TapKnob{i}',(.07,.18,.07),(x,1.6,-7.45),bot[3+i%3],'Bar')
def words(n,par,at,text,size,col,ry=0,px=.01,out='Color(0.1, 0.02, 0.05, 1)',**k): s.n(n,'Label3D',par,transform=T(*at,ry=ry),text=f'"{text}"',font=lil,font_size=size,pixel_size=px,modulate='Color(%s, 1)'%', '.join(map(str,col)),outline_size=18,outline_modulate=out,**k)
look('SignBoard',(8.4,1.3,.1),(0,4.75,-10.9),s.mat((.08,.05,.07),0,.6),'Bar'); words('Sign','Bar',(0,4.75,-10.8),'THE BREAK ROOM',110,(1.6,.5,.85))
for sx in(-4.25,4.25): look(f'Neon{sx:+.0f}'.replace('+','R').replace('-','L'),(.07,1.3,.07),(sx,4.75,-10.82),glowm((.3,.8,1)),'Bar')
for y,n in((5.42,'Top'),(4.08,'Low')): look('Neon'+n,(8.5,.07,.07),(0,y,-10.82),glowm((.3,.8,1)),'Bar')
def sign(n,par,at,name,wide,ry=0,back=True):
    from PIL import Image
    im=Image.open(f'{sys.argv[1]}/breakroom/signs/{name}.png'); high=wide*im.height/im.width
    s.n(n,'Node3D',par,transform=T(*at,ry=ry)); s.n('Face','MeshInstance3D',f'{par}/{n}',transform=T(0,0,.045),cast_shadow=0,mesh=s.r('QuadMesh',material=s.r('StandardMaterial3D',transparency=2,alpha_scissor_threshold=.5,albedo_texture=s.e('Texture2D',f'res://breakroom/signs/{name}.png'),roughness=.55,texture_filter=5),size=f'Vector2({wide}, {high:.3f})'))
    if back: look('Back',(wide*.97,high*.96,.04),(0,0,.02),s.mat((.1,.08,.08),.2,.6),f'{par}/{n}')
sign('Special','Bar',(8.35,2.75,-11.0),'specials',2.1)
sign('Races','Bar',(12.3,4.72,-11.0),'races',3.7,back=False)
# bulbs around the arrow, lighting up after each other towards its point
chase=[s.r('SphereMesh',material=s.r('ShaderMaterial',shader=s.e('Shader','res://breakroom/bulb.gdshader'),**{'shader_parameter/turn':k/4}),radius=.045,height=.09,radial_segments=8,rings=4) for k in range(4)]
arrow=[(40,112),(630,112),(630,58),(848,210),(630,362),(630,308),(40,308)]; dots=[]
for (x,y),(x2,y2) in zip(arrow,arrow[1:]+arrow[:1]):
    n_=max(1,round(((x2-x)**2+(y2-y)**2)**.5/62)); dots+=[(x+(x2-x)*k/n_,y+(y2-y)*k/n_) for k in range(n_)]
for i,(x,y) in enumerate(dots): s.n(f'Dot{i}','MeshInstance3D','Bar/Races',transform=T((x-450)*3.7/900,(210-y)*3.7/900,.07),mesh=chase[int(x//62)%4],cast_shadow=0)
# regulars
dm=ic('res://dummies/dummy.tscn'); pb=s.e('Script','res://breakroom/patron_brain.gd'); s.n('PatronStools','Node3D'); s.n('Patrons','Node3D')
for i,(x,c) in enumerate(((-6,(.35,.45,.6)),(-4.2,(.7,.35,.2)),(-1.1,(.45,.55,.3)),(1.6,(.62,.58,.5)),(4.4,(.5,.3,.55)),(6.2,(.25,.5,.5)))):
    s.n(f'Stool{i}','Node3D','PatronStools',transform=T(x,0,-6.15)); stool_look(s,f'PatronStools/Stool{i}')
    s.n(f'Regular{i}',None,'Patrons',inst=dm,transform=T(x,.05,-6.15),paint='Color(%s, 1)'%', '.join(map(str,c))); s.nodes.append(f'[node name="Brain" type="Node" parent="Patrons/Regular{i}"]\nscript = {pb}\n')
PKX,PKZ=-6.2,5.4
for i,(k_,c) in enumerate(((1,(.75,.6,.2)),(4,(.3,.45,.4)),(6,(.65,.3,.3)))):
    a_=k_*pi/4; x_,z_=PKX+1.95*sin(a_),PKZ+1.95*cos(a_); s.n(f'Stool{6+i}','Node3D','PatronStools',transform=T(x_,.02,z_,ry=k_*45)); stool_look(s,f'PatronStools/Stool{6+i}')
    s.n(f'Regular{6+i}',None,'Patrons',inst=dm,transform=T(x_,.05,z_,ry=k_*45),paint='Color(%s, 1)'%', '.join(map(str,c))); s.nodes.append(f'[node name="Brain" type="Node" parent="Patrons/Regular{6+i}"]\nscript = {pb}\n')
s.n('Bartender',None,inst=ic('res://people/subject_zero.tscn'),transform=T(.6,.05,-8.6,ry=180))
# tables, stools, mugs and cans
s.n('Tables','Node3D'); s.n('Loose','Node3D'); st=ic('res://breakroom/stool.tscn'); mg=ic('res://breakroom/mug.tscn'); oc=ic('res://breakroom/oil_can.tscn'); q=0
for i,(x,z) in enumerate(((-1.5,1.2),)):
    n=f'Table{i}'; s.n(n,'StaticBody3D','Tables',transform=T(x,0,z)); s.n('Shape','CollisionShape3D','Tables/'+n,transform=T(0,.95,0),shape=s.r('CylinderShape3D',height=.1,radius=.8)); s.n('Leg','CollisionShape3D','Tables/'+n,transform=T(0,.45,0),shape=s.r('CylinderShape3D',height=.9,radius=.12))
    s.cyl('Top',.8,.8,.1,(0,.95,0),top,parent='Tables/'+n); s.cyl('Pole',.08,.08,.9,(0,.45,0),br,parent='Tables/'+n); s.cyl('Foot',.12,.42,.08,(0,.04,0),br,parent='Tables/'+n)
    for a in range(3): t_=a*2*pi/3+i; s.n(f'Stool{q}',None,'Loose',inst=st,transform=T(x+1.25*cos(t_),.02,z+1.25*sin(t_))); q+=1
    s.n(f'Mug{i}',None,'Loose',inst=mg,transform=T(x-.3,1.01,z+.2,ry=40*i)); s.n(f'MugB{i}',None,'Loose',inst=mg,transform=T(x+.35,1.01,z-.15,ry=150*i))
for i,x in enumerate((-2.6,-.2,3)): s.n(f'BarMug{i}',None,'Loose',inst=mg,transform=T(x,1.11,-7.15,ry=70*i))
for i,(x,z) in enumerate(((14.55,-10.4),(14.5,-9.75),(14.6,-9.1),(-8.3,-8.9))): s.n(f'OilCan{i}',None,'Loose',inst=oc,transform=T(x,.02,z))
cb=ic('res://levels/cardboard_box.tscn') if os.path.exists('levels/cardboard_box.tscn') else None
# poker table
s.n('Poker','Node3D',transform=T(PKX,0,PKZ),script=s.e('Script','res://poker/poker_table.gd'))
s.n('Table','StaticBody3D','Poker'); s.n('Shape','CollisionShape3D','Poker/Table',transform=T(0,.95,0),shape=s.r('CylinderShape3D',height=.1,radius=1.35)); s.n('Leg','CollisionShape3D','Poker/Table',transform=T(0,.45,0),shape=s.r('CylinderShape3D',height=.9,radius=.3))
s.cyl('Top',1.33,1.3,.1,(0,.94,0),front,parent='Poker/Table'); s.cyl('Felt',1.31,1.31,.02,(0,.99,0),s.mat((.1,.32,.2),0,.95),parent='Poker/Table'); s.n('Rail','MeshInstance3D','Poker/Table',transform=T(0,.99,0),mesh=s.r('TorusMesh',material=front,inner_radius=1.2,outer_radius=1.36,rings=40,ring_segments=8)); s.cyl('Pole',.2,.3,.9,(0,.45,0),front,parent='Poker/Table'); s.cyl('Foot',.5,.6,.08,(0,.04,0),br,parent='Poker/Table')
for i in range(8):
    if i not in(1,4,6): s.n(f'Stool{i}','Node3D','Poker',transform=T(1.95*sin(i*pi/4),0,1.95*cos(i*pi/4),ry=i*45)); stool_look(s,f'Poker/Stool{i}')
# pool tables
for PN,PZ in(('Pool',6.0),('Pool2',.4)):
    s.n(PN,'Node3D',transform=T(7.2,0,PZ),script=s.e('Script','res://breakroom/pool_table.gd'))
    felt=s.mat((.08,.4,.25),0,.95); 
    PL,PW=3.8,2.0; topm=lambda c,r: s.r('ShaderMaterial',shader=s.e('Shader','res://breakroom/table_top.gdshader'),**{'shader_parameter/color':'Color(%s, %s, %s, 1)'%c,'shader_parameter/roughness':r}); block('Table',(PL+.5,.3,PW+.5),(0,.725,0),topm((.26,.13,.06),.7),PN); look('Felt',(PL+.06,.02,PW+.06),(0,.87,0),topm((.08,.4,.25),.95),PN)
    for i,(sx,sz) in enumerate(((-1,-1),(1,-1),(-1,1),(1,1))): block(f'Leg{i}',(.28,.6,.28),(sx*(PL/2-.15),.3,sz*(PW/2-.1)),top,PN)
    for i,z_ in enumerate((-1,1)):
        for j,x_ in enumerate((-1,1)): block(f'Rim{i}{j}',(PL/2-.3,.13,.25),(x_*PL/4,.93,z_*(PW/2+.125)),top,PN); look(f'Cushion{i}{j}',(PL/2-.32,.08,.03),(x_*PL/4,.93,z_*(PW/2+.012)),felt,PN)
        block(f'End{i}',(.25,.13,PW-.3),(z_*(PL/2+.125),.93,0),top,PN); look(f'EndCushion{i}',(.03,.08,PW-.32),(z_*(PL/2+.012),.93,0),felt,PN)
    hole=s.mat((.03,.02,.02),0,.9); tube=s.r('CylinderMesh',material=s.r('ShaderMaterial',shader=s.e('Shader','res://breakroom/pocket.gdshader')),top_radius=.152,bottom_radius=.152,height=.33,radial_segments=20,rings=1,cap_top='false',cap_bottom='false')
    for i,(x_,z_,a_) in enumerate(((-1,-1,45),(0,-1.05,0),(1,-1,-45),(-1,1,135),(0,1.05,180),(1,1,-135))):
        s.cyl(f'Pocket{i}',.15,.15,.01,(x_*PL/2,.665,z_*PW/2),hole,parent=PN); s.n(f'Tube{i}','MeshInstance3D',PN,transform=T(x_*PL/2,.825,z_*PW/2,ry=a_),mesh=tube)
        s.n(f'PocketRim{i}','MeshInstance3D',PN,transform=T(x_*PL/2,.988,z_*PW/2),mesh=s.r('TorusMesh',material=br,inner_radius=.142,outer_radius=.172,rings=20,ring_segments=6))
    s.n('Board','Node3D',PN,transform=T(0,2.6,4.93,ry=180) if PN=='Pool' else T(0,3.0,-1.9)); look('Slate',(2.6,1.5,.05),(0,0,0),s.mat((.06,.09,.08),0,.9),PN+'/Board'); look('Frame',(2.76,.1,.08),(0,.78,0),top,PN+'/Board'); words('Title',PN+'/Board',(0,.52,.04),'BALLS SUNK',42,(1,.85,.3),px=.0065); words('Scores',PN+'/Board',(0,.28,.04),'',34,(.95,.95,.9),px=.006,vertical_alignment=0)
    if PN!='Pool': [look(f'Rope{q_}',(.03,H-3.7,.03),(q_*1.2,(H-3.7)/2+.75,0),s.mat((.05,.05,.05)),PN+'/Board') for q_ in(-1,1)]; look('Behind',(2.7,1.6,.03),(0,0,-.04),top,PN+'/Board')
# wardrobe
s.n('Wardrobe','Node3D',transform=T(-13.4,0,3.2,ry=90)); look('Mat',(1.7,.02,1.7),(0,.01,0),s.mat((.5,.1,.14),0,.95),'Wardrobe'); look('MatEdge',(1.9,.015,1.9),(0,.006,0),s.mat((.85,.62,.2),0,.8),'Wardrobe')
look('Mirror',(1.5,2.3,.04),(0,1.35,-1.5),s.mat((.62,.72,.8),.6,.12),'Wardrobe'); look('MirrorBack',(1.8,2.6,.05),(0,1.35,-1.54),br,'Wardrobe')
for i in range(6):
    for q_ in(-1,1): s.n(f'Bulb{i}{"LR"[q_>0]}','MeshInstance3D','Wardrobe',transform=T(q_*.83,.4+i*.38,-1.48),cast_shadow=0,mesh=s.r('SphereMesh',material=glowm((1,.9,.65),1.3),radius=.055,height=.11,radial_segments=8,rings=4))
sign('Sign','Wardrobe',(0,3.05,-1.56),'wardrobe',2.7,0,False)
for q_ in(-1,1):
    block('Rail'+'LR'[q_>0],(1.5,.05,.05),(q_*1.85,1.9,-1.2),br,'Wardrobe')
    for i in range(5): s.box(f'Cloth{"LR"[q_>0]}{i}',(.08,1.0+.12*(i%2),.42),(q_*(1.3+i*.27),1.38-.06*(i%2),-1.2),s.mat(((.85,.2,.2),(.2,.35,.62),(.95,.95,.92),(.1,.6,.6),(.98,.6,.1))[(i+(q_>0)*2)%5],0,.9),parent='Wardrobe')
    look('Post'+'LR'[q_>0],(.06,1.9,.06),(q_*2.6,.95,-1.2),br,'Wardrobe')
s.n('WardrobeLight','OmniLight3D','Wardrobe',transform=T(0,2.3,1.2),light_color='Color(1, 0.95, 0.85, 1)',light_energy=1.5,omni_range=4.0)
s.n('Camera','Camera3D','Wardrobe',transform=T(0,1.15,4.2),fov=36.0,h_offset=-0.72)
# armory: a workbench under a board full of guns. What the page is about hovers over the bench
s.n('Armory','Node3D',transform=T(12.3,0,-9.0)); look('Mat',(1.7,.02,1.7),(0,.01,0),s.mat((.3,.36,.16),0,.95),'Armory'); look('MatEdge',(1.9,.015,1.9),(0,.006,0),s.mat((.85,.62,.2),0,.8),'Armory')
steel=s.mat((.3,.32,.35),.5,.45); olive=s.mat((.33,.38,.18),0,.75); olive2=s.mat((.25,.29,.13),0,.75)
block('Bench',(3.3,.1,.8),(0,.95,-1.6),top,'Armory'); look('BenchFront',(3.2,.16,.04),(0,.83,-1.24),front,'Armory'); look('BenchShelf',(3.1,.06,.7),(0,.24,-1.62),front,'Armory'); look('BenchBack',(3.1,.9,.04),(0,.45,-1.96),front,'Armory')
s.n('BenchSolid','StaticBody3D','Armory',transform=T(0,.45,-1.6)); s.n('Shape','CollisionShape3D','Armory/BenchSolid',shape=s.r('BoxShape3D',size=V(3.2,.9,.7)))
for i,(x,z) in enumerate(((-1.55,-1.285),(1.55,-1.285),(-1.55,-1.93),(1.55,-1.93))): look(f'BenchLeg{i}',(.1,.9,.1),(x,.45,z),steel,'Armory')
for i,(x,w_,h_) in enumerate(((-1.02,.7,.34),(-.2,.62,.42),(.95,.8,.34))):
    look(f'Ammo{i}',(w_,h_,.5),(x,.27+h_/2,-1.6),olive,'Armory'); look(f'AmmoLid{i}',(w_+.04,.06,.54),(x,.27+h_,-1.6),olive2,'Armory'); look(f'AmmoStripe{i}',(w_*.5,.07,.01),(x,.27+h_*.45,-1.347),s.mat((.98,.78,.1),0,.7),'Armory')
look('Board',(3.3,1.6,.1),(0,1.85,-1.95),s.mat((.58,.43,.27),0,.9),'Armory'); look('BoardTop',(3.4,.08,.1),(0,2.68,-1.93),top,'Armory'); look('BoardLow',(3.4,.08,.1),(0,1.04,-1.93),top,'Armory')
for q_ in(-1,1): look('BoardSide'+'LR'[q_>0],(.08,1.6,.1),(q_*1.66,1.86,-1.93),top,'Armory')
def lying(n,f,x,y,z,k,z0,z1): # along the board, with the barrel to the left
    s.n(n,None,'Armory',inst=ic(f'res://items/{f}.tscn'),transform='Transform3D(0, 0, %g, 0, %g, 0, %g, 0, 0, %g, %g, %g)'%(k,k,-k,x-(z0+z1)/2*k,y,z))
for i,(f_,x,y,deep,z0,z1) in enumerate((('sniper',-.82,2.43,.12,-1.24,.51),('machine_gun',.72,2.45,.1,-.98,.57),('rifle',-1.02,2.06,.04,-.75,.45),('blunderbuss',.1,2.02,.19,-.76,.46),('tennis',1.16,1.92,.17,-.56,.23),('bazooka',-.82,1.62,.16,-.88,.64))):
    k=.75; lying('Gun'+''.join(w_.title() for w_ in f_.split('_')),f_,x,y,-1.9+deep*k,k,z0,z1)
    for q_ in(-1,1): look(f'Peg{i}{"LR"[q_>0]}',(.03,.03,.03+deep*k),(x+q_*(z1-z0)*k*.2,y,-1.9+deep*k/2),br,'Armory')
look('WorkMat',(1.3,.012,.56),(.45,1.006,-1.56),s.mat((.1,.3,.22),0,.95),'Armory')
for n_,f_,x,y,z,ry_ in(('Mine','mine',-.95,1.03,-1.62,25),('GrenadeA','grenade',-.52,1.1,-1.78,0),('GrenadeB','grenade',-.3,1.1,-1.68,70),('Sticks','dynamite',-1.38,1.09,-1.55,-20)): s.n(n_,None,'Armory',inst=ic(f'res://items/{f_}.tscn'),transform=T(x,y,z,ry=ry_))
look('Strip',(2.9,.05,.07),(0,2.76,-1.9),glowm((1,.86,.6),1.8),'Armory')
sign('Sign','Armory',(0,3.24,-2.0),'armory',2.5,0,False)
s.n('Light','OmniLight3D','Armory',transform=T(.3,2.5,-.5),light_color='Color(1, 0.9, 0.72, 1)',light_energy=1.3,omni_range=3.4)
s.n('Show','Marker3D','Armory',transform=T(.5,1.46,-1.42)); s.n('Camera','Camera3D','Armory',transform=T(.9,1.72,.62,ry=32,rx=-7),fov=50.0)
# jukebox
s.n('Jukebox','Node3D',script=s.e('Script','res://breakroom/jukebox.gd'),transform=T(-14,0,8.2,ry=90)); block('Case',(1.3,1.9,.8),(0,.95,0),s.mat((.55,.12,.14),0,.35),'Jukebox'); s.n('Arch','MeshInstance3D','Jukebox',transform=T(0,1.9,0,rx=90),mesh=s.r('CylinderMesh',material=s.mat((.55,.12,.14),0,.35),top_radius=.65,bottom_radius=.65,height=.8,radial_segments=20,rings=1)); s.n('Window','MeshInstance3D','Jukebox',transform=T(0,1.75,.38,rx=90),mesh=s.r('CylinderMesh',material=glowm((1,.75,.3),1.2),top_radius=.48,bottom_radius=.48,height=.08,radial_segments=20,rings=1))
for i,(x,c) in enumerate(((-.5,(.3,.8,1)),(-.25,(1,.3,.6)),(0,(1,.8,.2)),(.25,(1,.3,.6)),(.5,(.3,.8,1)))): look(f'Tube{i}',(.09,.75,.05),(x,.62,.42),glowm(c),'Jukebox')
sound(s,'Music',None,'Jukebox',db=-4,far=60,size=14); s.nodes[-1]=s.nodes[-1].rstrip()+'\nposition = Vector3(0, 1.4, 0.6)\n'
s.n('Mat','Node3D','Jukebox',transform=T(0,0,1.55)); look('Rug',(1.5,.02,1.3),(0,.01,0),s.mat((.12,.35,.4),0,.95),'Jukebox/Mat'); s.n('Camera','Camera3D','Jukebox/Mat',transform=T(-.9,1.75,2.5,ry=-14,rx=-6),fov=48.0,h_offset=-0.5)
look('Plate',(1.1,.2,.03),(0,1.12,.42),s.mat((.05,.05,.06),0,.4),'Jukebox'); words('Title','Jukebox',(0,1.12,.44),'',26,(1,.85,.35),px=.005)
# blackjack
s.n('Blackjack','Node3D',transform=T(-7.6,0,-1.6),script=s.e('Script','res://blackjack/blackjack_table.gd'))
s.cyl('Pole',.2,.3,.9,(0,.45,.25),front,parent='Blackjack'); s.cyl('Foot',.5,.6,.08,(0,.04,.25),br,parent='Blackjack')
for i in range(5): a_=(i-2)*33*pi/180; s.n(f'Stool{i}','Node3D','Blackjack',transform=T(1.95*sin(a_),0,1.95*cos(a_),ry=(i-2)*33)); stool_look(s,f'Blackjack/Stool{i}')
s.n('Dealer',None,inst=dm,transform=T(-7.6,.05,-2.5,ry=180),paint='Color(0.78, 0.72, 0.6, 1)'); s.nodes.append(f'[node name="Brain" type="Node" parent="Dealer"]\nscript = {s.e("Script","res://blackjack/dealer_brain.gd")}\n')
# slot machines
s.n('Slots','Node3D',script=s.e('Script','res://breakroom/slots.gd')); chrome=s.mat((.74,.76,.8),.75,.22); inside=s.mat((.03,.025,.03),0,.8)
for i,(x,z,ry,c) in enumerate(((-12.35,-10.62,0,(.72,.1,.14)),(-11.1,-10.62,0,(.12,.3,.62)),(-9.85,-10.62,0,(.5,.14,.5)),(-14.62,-9.0,90,(.1,.45,.3)),(-14.62,-7.75,90,(.85,.45,.08)),(-14.62,-6.5,90,(.12,.42,.52)))):
    cost=(30,40,50,20,15,10)[i]; paysm=s.r('StandardMaterial3D',shading_mode=0,albedo_texture=s.e('Texture2D',f'res://breakroom/slot_pays_{cost}.png'),texture_filter=5)
    g=f'Slots/Machine{i}'; s.n(f'Machine{i}','Node3D','Slots',transform=T(x,0,z,ry=ry)); m=s.mat(c,.15,.3)
    s.n('Solid','StaticBody3D',g,transform=T(0,.92,0)); s.n('Shape','CollisionShape3D',g+'/Solid',shape=s.r('BoxShape3D',size=V(.86,1.84,.66)))
    look('Base',(.86,.92,.62),(0,.46,0),m,g); look('Plinth',(.9,.1,.68),(0,.05,0),inside,g); look('Back',(.84,.62,.06),(0,1.23,-.275),inside,g); look('Floor',(.7,.02,.5),(0,.93,0),inside,g)
    for q_ in(-1,1): look('Side'+'LR'[q_>0],(.1,.62,.62),(q_*.38,1.23,0),m,g); look('Trim'+'LR'[q_>0],(.03,.5,.03),(q_*.335,1.2,.31),chrome,g)
    look('Low',(.7,.12,.1),(0,.98,.26),m,g); look('High',(.7,.14,.1),(0,1.43,.26),m,g); look('TrimLow',(.7,.03,.03),(0,1.035,.31),chrome,g); look('TrimHigh',(.7,.03,.03),(0,1.365,.31),chrome,g)
    for q_ in(-1,1): look('Mark'+'LR'[q_>0],(.05,.03,.02),(q_*.325,1.2,.33),glowm((1,.2,.12)),g)
    look('Top',(.92,.36,.66),(0,1.68,0),m,g); look('Screen',(.76,.24,.02),(0,1.68,.335),inside,g); words('Display',g,(0,1.68,.35),f'{cost} COINS',44,(1.5,.95,.35),px=.0034,out='Color(0, 0, 0, 0)')
    look('Tray',(.56,.05,.2),(0,.66,.38),chrome,g); look('TrayLip',(.56,.1,.03),(0,.7,.48),chrome,g); look('Mouth',(.4,.1,.02),(0,.77,.315),inside,g)
    s.n('Pays','MeshInstance3D',g,transform=T(0,.36,.316),mesh=s.r('QuadMesh',material=paysm,size='Vector2(0.5, 0.516)'),cast_shadow=0)
    s.n('Lamp','MeshInstance3D',g,transform=T(0,1.92,0),mesh=s.r('SphereMesh',material=glowm((1,.75,.25),1.5),radius=.1,height=.2,radial_segments=12,rings=6),cast_shadow=0)
    look('Hub',(.08,.16,.16),(.47,1.05,.05),chrome,g); s.n('Lever','Node3D',g,transform=T(.53,1.05,.05)); s.n('Rod','MeshInstance3D',g+'/Lever',transform=T(0,.24,0),mesh=s.r('CylinderMesh',material=chrome,top_radius=.018,bottom_radius=.022,height=.48,radial_segments=8,rings=1)); s.n('Knob','MeshInstance3D',g+'/Lever',transform=T(0,.5,0),mesh=s.r('SphereMesh',material=s.mat((.85,.08,.08),0,.25),radius=.06,height=.12,radial_segments=12,rings=6))
    s.n('Mat','Node3D',g,transform=T(0,0,1.0)); look('Rug',(.9,.02,.8),(0,.01,0),s.mat((.3,.08,.2),0,.95),g+'/Mat'); s.n('Camera','Camera3D',g+'/Mat',transform=T(.82,1.72,.42,ry=29,rx=-17),fov=52.0)
s.n('SlotGlow','OmniLight3D',transform=T(-12.6,2.5,-8.6),light_color='Color(1, 0.55, 0.75, 1)',light_energy=1.6,omni_range=5.5)
look('SlotSignBoard',(3.0,.9,.1),(-14.92,3.3,-7.75),s.mat((.08,.05,.07),0,.6),'Room',ry=90); words('SlotSign','Room',(-14.85,3.3,-7.75),'SLOTS',120,(1.7,.95,.3),ry=90,px=.006)
for y_,n_ in((.42,'Top'),(-.42,'Low')): look('SlotNeon'+n_,(3.0,.05,.05),(-14.85,3.3+y_,-7.75),glowm((1,.3,.55)),'Room',ry=90)
# race doors
s.n('Doors','Node3D'); shut=s.mat((.55,.58,.62),.5,.4); hz=s.mat((.98,.78,.1),0,.5)
for k_,(n,t1,lc) in enumerate(RACES):
    sd=k_%2; P_='Doors/'+n; s.n(n,'Node3D','Doors',transform=T(DOORS[sd][k_//2],.1,(-1,1)[sd]*(HZ-.9),ry=180*sd)); s.n('Shutter','Node3D',P_); t2={'SoccerArena':'Soccer','IslandBattle':'Battle','SnowBattle':'Battle','CityBattle':'Battle','HordeBattle':'Defense','RollerRink':'Points','StuntBowl':'Stunts'}.get(n,'Race')
    for i in range(9): look(f'Slat{i}',(2.98,.26,.06),(0,.13+i*.285,-1.06),shut,P_+'/Shutter')
    s.n('Block','StaticBody3D',P_,transform=T(0,1.2,-1.0)); s.n('Shape','CollisionShape3D',P_+'/Block',shape=s.r('BoxShape3D',size=V(3.0,2.6,.2)))
    look('Light',(2.9,.08,.05),(0,2.62,-.8),glowm((.4,1,.5)),P_); look('ShutLight',(2.9,.08,.05),(0,2.62,-.8),glowm((1,.2,.15)),P_); s.nodes[-1]=s.nodes[-1].rstrip()+'\nvisible = false\n'
    for x,q_ in((-1.6,'L'),(1.6,'R')): look('Post'+q_,(.3,2.8,.3),(x,1.3,-.75),hz,P_)
    look('Lintel',(3.5,.8,.3),(0,3.1,-.75),s.mat((.09,.07,.08),0,.5),P_); lit=glowm(lc,1.3); [look(f'Lit{q_}',z_,a_,lit,P_) for q_,z_,a_ in(('T',(3.54,.06,.06),(0,3.49,-.6)),('B',(3.54,.06,.06),(0,2.71,-.6)),('L',(.06,.72,.06),(-1.74,3.1,-.6)),('R',(.06,.72,.06),(1.74,3.1,-.6)))]; words('Name',P_,(0,3.2,-.58),t1,50 if t1=='THE DUMMY DOME' else 54 if len(t1)>12 else 58 if len(t1)>10 else 70,(1,.85,.2),px=.0075); words('What',P_,(0,2.88,-.58),t2,30,(1,1,1),px=.0075)
    look('Mat',(2.6,.02,1.5),(0,-.085,0),s.mat((.12,.12,.13),0,.95),P_)
s.n('Incidents','Node3D',transform=T(-14.93,3.4,-2,ry=90)); sign('Board','Incidents',(0,0,0),'incidents',4.2)
words('Count','Incidents',(1.25,-.235,.06),'0',110,(1.9,.3,.2),px=.0085,out='Color(1, 1, 1, 0)')
# posters
for n,x,y,z,ry,name,w_ in(('NotCrashing',-9.5,2.9,-11,0,'not_crashing',2.9),('Employee',-5,2.95,11,180,'employee',1.75),('NoFighting',1.6,3.0,11,180,'no_fighting',2.7)): sign(n,'Room',(x,y,z),name,w_,ry)
# dart board
s.n('Darts','Node3D',transform=T(-12.3,2.55,10.93,ry=180))
for i,(r,c) in enumerate(((.5,(.06,.06,.06)),(.42,(.9,.85,.7)),(.3,(.1,.4,.2)),(.18,(.9,.85,.7)),(.07,(.8,.1,.1)))): s.cyl(f'Ring{i}',r,r,.04+i*.012,(0,0,0),s.mat(c,0,.8),rx=90,parent='Darts')
# lamps over the tables
for i,(x,z) in enumerate(((-7.6,-.9),(-1.5,1.2),(7.2,.4),(-6,5.6),(7.2,6.0),(-4,-7.2),(4,-7.2))): s.cyl(f'Cord{i}',.012,.012,2.2,(x,H-1.1,z),s.mat((.05,.05,.05)),parent='Room'); s.cyl(f'Shade{i}',.09,.34,.26,(x,H-2.25,z),s.mat((.65,.13,.1),.1,.4),parent='Room'); s.n(f'Bulb{i}','MeshInstance3D','Room',transform=T(x,H-2.36,z),cast_shadow=0,mesh=s.r('SphereMesh',material=glowm((1,.85,.55),2.4),radius=.12,height=.24,radial_segments=10,rings=5)); s.n(f'Pool{i}','SpotLight3D','Room',transform=T(x,H-2.3,z,rx=-90),light_color='Color(1, 0.78, 0.48, 1)',light_energy=9.0,light_specular=.3,spot_range=6.5,spot_angle=40.0,spot_attenuation=.7,spot_angle_attenuation=.9); s.n(f'Shaft{i}','MeshInstance3D','Room',transform=T(x,H-3.7,z),cast_shadow=0,groups='["fancy"]',mesh=s.r('CylinderMesh',material=s.r('ShaderMaterial',shader=s.e('Shader','res://levels/light_shaft.gdshader')),top_radius=.3,bottom_radius=2.0,height=2.7,radial_segments=28,rings=1,cap_top='false',cap_bottom='false'))
s.n('Dust','CPUParticles3D','Room',groups='["fancy"]',transform=T(0,2.2,0),amount=60,lifetime=12.0,preprocess=12.0,local_coords='true',mesh=s.r('QuadMesh',material=s.r('StandardMaterial3D',shading_mode=0,transparency=1,blend_mode=1,billboard_mode=1,albedo_color='Color(1, 0.85, 0.6, 0.35)'),size='Vector2(0.025, 0.025)'),emission_shape=3,emission_box_extents=V(13,1.8,9),direction=V(1,.2,.3),spread=180.0,gravity=V(0,0,0),initial_velocity_min=.05,initial_velocity_max=.16)
# strings of lights along the walls
bulbm=[s.r('SphereMesh',material=glowm(c),radius=.06,height=.12,radial_segments=8,rings=4) for c in((1,.3,.3),(1,.8,.2),(.3,.9,.5),(.3,.7,1))]
for i in range(28): x=-14+i*28/27; s.n(f'Fairy{i}','MeshInstance3D','Room',transform=T(x,4.6-.35*abs(sin(i*pi/7)),10.85),mesh=bulbm[i%4],cast_shadow=0)
# trash cans and the weapon rack
s.n('Junk','Node3D'); tin=s.mat((.5,.54,.58),.6,.4)
for i,(x,z) in enumerate(((13.9,10.5),(-14.2,-4.6))): s.n(f'Trash{i}','StaticBody3D','Junk',transform=T(x,.5,z)); s.n('Shape','CollisionShape3D',f'Junk/Trash{i}',shape=s.r('CylinderShape3D',height=1.0,radius=.4)); s.n('Mesh','MeshInstance3D',f'Junk/Trash{i}',mesh=s.r('CylinderMesh',material=tin,top_radius=.42,bottom_radius=.36,height=1.0,radial_segments=16,rings=1))
block('Rack',(3.2,1.1,.5),(-1.5,.55,10.6),front,'Junk'); sign('RackSign','Junk',(-1.5,2.0,11.0),'lost_found',2.5,180,False)
ws=s.e('Script','res://items/weapon_spot.gd'); s.n('Weapons','Node3D')
for i,(k_,x,y,z) in enumerate(((15,-2.6,.1,9.6),(17,-1.5,.1,9.6),(18,-.4,.1,9.6),(16,12.6,.1,9.4),(16,-12.6,.1,-4.3),(19,10.4,.1,-6.2),(19,-10.5,.1,1.8),(15,3.4,.1,4.2),(18,-11.8,.1,6.0),(21,-8.7,.1,-9.7))): s.n(f'Spot{i}','Marker3D','Weapons',transform=T(x,y,z),script=ws,kind=k_)
# the cue rack on the wall by the pool table
CX=4.3; look('CueShelf',(1.5,.06,.2),(CX,.42,10.83),top,'Junk'); look('CueRail',(1.5,.09,.09),(CX,1.5,10.89),top,'Junk'); look('CueRailEdge',(1.5,.03,.02),(CX,1.56,10.84),trimm,'Junk')
for x in(-.72,.72): look(f'CueSide{"LR"[x>0]}',(.07,1.25,.1),(CX+x,1.0,10.89),top,'Junk')
sign('CueSign','Junk',(CX,2.25,11.0),'cues',1.4,180,False)
for i in range(4): s.n(f'CueSpot{i}','Marker3D','Weapons',transform=T(CX-.45+i*.3,.66,10.81),script=ws,kind=20,is_rack='true')
# over the archway, and ads on either side of it
look('RacesBoard',(.12,1.0,4.2),(W/2-.08,4.35,0),s.mat((.08,.05,.07),0,.6)); words('RacesSign','Room',(W/2-.16,4.35,0),'RACES',150,(1,.85,.2),ry=-90,px=.0068)
for y_,n_ in((.47,'Top'),(-.47,'Low')): look('RacesNeon'+n_,(.05,.05,4.2),(W/2-.16,4.35+y_,0),glowm((1,.45,.15)))
for z_,f_ in((-6.7,'dentissimo'),(6.7,'ohmy')):
    look('AdFrame'+f_.title(),(.08,2.3,4.4),(W/2-.04,2.75,z_),trimm); s.n('Ad'+f_.title(),'MeshInstance3D','Room',transform=T(W/2-.09,2.75,z_,ry=-90),cast_shadow=0,mesh=s.r('QuadMesh',material=s.r('StandardMaterial3D',albedo_texture=s.e('Texture2D',f'res://ads/{f_}.png'),roughness=.7),size='Vector2(4.2, 2.1)'))
# an ad on the south wall
look('AdFrame',(3.3,1.74,.08),(-9.5,2.6,D/2-.04),trimm); s.n('Ad','MeshInstance3D',transform=T(-9.5,2.6,D/2-.09,ry=180),cast_shadow=0,mesh=s.r('QuadMesh',material=s.r('StandardMaterial3D',albedo_texture=s.e('Texture2D','res://ads/brickwell.png'),roughness=.7),size='Vector2(3.12, 1.56)'))
# PATIO: everything outside, made by gen_patio.py, the golfers and the clubs by the first tee
s.n('Patio',None,inst=ic('res://patio/patio.tscn')); s.n('Golfers','Node3D')
for i,(x,z,ry) in enumerate(((13.2,23.0,90),(12.6,33.6,90),(-5.0,40.2,0))): s.n(f'Golfer{i}',None,'Golfers',inst=ic(f'res://patio/golfer_{i}.tscn'),transform=T(x,.05,z,ry=ry)); s.nodes.append(f'[node name="Brain" type="Node" parent="Golfers/Golfer{i}"]\nscript = {s.e("Script","res://patio/golfer_brain.gd")}\n')
for i in range(5): s.n(f'ClubSpot{i}','Marker3D','Weapons',transform=T(14.7+i*.32,.42,19.36),script=ws,kind=15,is_rack='true',is_endless='true',seconds=1.5)
s.n('Entrance','Marker3D',transform=T(1.2,.1,6.4))
s.n('Player',None,inst=dm,transform=T(1.2,.1,6.4)); pd=s.e('Script','res://dummies/player_input.gd'); cc=s.e('Script','res://levels/follow_camera.gd')
s.nodes.append('[node name="PlayerInput" type="Node" parent="Player" node_paths=PackedStringArray("camera")]\n'+f'script = {pd}\ncamera = NodePath("../../FollowCamera")\n')
s.nodes.append('[node name="FollowCamera" type="Camera3D" parent="." node_paths=PackedStringArray("target")]\n'+f'current = true\nfar = 170.0\nscript = {cc}\ntarget = NodePath("../Player")\n')
s.n('HUD',None,inst=ic('res://levels/hud.tscn')); s.save('breakroom/break_room.tscn')
