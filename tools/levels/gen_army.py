# Generates army/army_track.tscn. Run from the repo: python3 ../gen_army.py "$PWD"
import os,sys,random,bisect
from math import *
here=os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0,here)
G_=open(here+'/gen.py').read(); exec(G_[G_.index('import os,sys'):G_.index('def steering')])
import armyshape as ts
s=Scene(); sc=s.e('Script','res://army/army_track.gd'); rs=s.e('Script','res://levels/track_road.gd'); rc=s.e('Script','res://levels/race.gd'); pd=s.e('Script','res://dummies/player_input.gd'); cc=s.e('Script','res://levels/follow_camera.gd'); dm=s.e('PackedScene','res://dummies/dummy.tscn'); hd=s.e('PackedScene','res://levels/hud.tscn')
bp=s.e('PackedScene','res://levels/boost_pad.tscn'); ks=s.e('Script','res://karts/kart_stats.gd'); lil0=s.e('FontFile','res://menu/fonts/lilita_one.woff2')
G=[s.e('Resource',f'res://karts/stats/{f}.tres') for f in('office_chair','bathtub','shopping_trolley')]
s.n('ArmyTrack','Node3D',None,script=sc,garage=f'Array[{ks}]([{", ".join(G)}])')
specks=s.e('Texture2D','res://levels/noise.png')
def shader(name,**k): return s.r('ShaderMaterial',shader=s.e('Shader',f'res://{name}.gdshader'),**{'shader_parameter/specks':specks},**{'shader_parameter/'+a:b for a,b in k.items()})
def col(c): return 'Color(%s, 1)'%', '.join(map(str,c))
def glow(c): return s.r('StandardMaterial3D',shading_mode=0,albedo_color=col(c))
sky=s.r('Sky',sky_material=shader('army/sky'),radiance_size=1,process_mode=1)
env=s.r('Environment',background_mode=2,sky=sky,ambient_light_source=2,ambient_light_color='Color(0.78, 0.83, 0.88, 1)',ambient_light_energy=0.6,tonemap_mode=2,tonemap_exposure=1.05,tonemap_white=4.0,glow_enabled='true',glow_intensity=0.5,glow_strength=1.0,glow_bloom=0.02,glow_hdr_threshold=1.05,adjustment_enabled='true',adjustment_contrast=1.06,adjustment_saturation=1.08,fog_enabled='true',fog_light_color='Color(0.7, 0.75, 0.74, 1)',fog_density=0.001,fog_sky_affect=0.0)
s.n('Environment','WorldEnvironment',environment=env)
s.n('Sun','DirectionalLight3D',transform=T(0,20,0,rx=-48,ry=38),light_color='Color(1, 0.95, 0.84, 1)',light_energy=1.3,shadow_enabled='true',directional_shadow_mode=1,directional_shadow_max_distance=90.0); fill(s,-140,.25,(.7,.8,1))
def planks(c,l=3.0): return shader('golf/timber',wood=col(c),plank_length=l)
wood=planks((.62,.42,.25)); beam=planks((.36,.2,.1),5.0); pale=planks((.74,.6,.42)); redwood=planks((.55,.15,.09),4.0)
rock=shader('west/rock'); dark=glow((.02,.015,.015)); lamp=glow((1.5,1.05,.5)); tntred=s.mat((.72,.1,.06),0,.7)
_bm={}; _bs={}
def box_mesh(size,m):
    if (size,m) not in _bm: _bm[size,m]=s.r('BoxMesh',material=m,size=V(*size))
    return _bm[size,m]
def box_shape(size):
    if size not in _bs: _bs[size]=s.r('BoxShape3D',size=V(*size))
    return _bs[size]
def block(n,size,at,m,ry=0,rx=0,parent='.',mesh=True,solid=True,**k):
    s.n(n,'StaticBody3D' if solid else 'Node3D',parent,transform=T(*at,ry=ry,rx=rx)); q=n if parent=='.' else parent+'/'+n
    if mesh: s.n('Mesh','MeshInstance3D',q,mesh=box_mesh(size,m),**k)
    if solid: s.n('Shape','CollisionShape3D',q,shape=box_shape(size))
def look(n,mesh,tr,parent,**k): s.n(n,'MeshInstance3D',parent,transform=tr,mesh=mesh,**k)
def plate(n,size,at,m,parent,ry=0,rx=0,rz=0,**k): look(n,box_mesh(size,m),T(*at,ry=ry,rx=rx,rz=rz),parent,**k)
def ballm(r,m,seg=16): return s.r('SphereMesh',material=m,radius=float(r),height=float(r*2),radial_segments=seg,rings=seg//2)
def cylm(r1,r2,h,m,seg=14,**k): return s.r('CylinderMesh',material=m,top_radius=float(r1),bottom_radius=float(r2),height=float(h),radial_segments=seg,rings=1,**k)
def text(n,t,tr,size,par,c='Color(1, 1, 1, 1)',px=.02,out=0,**k): s.n(n,'Label3D',par,transform=tr,text=f'"{t}"',font=lil0,font_size=size,pixel_size=px,modulate=c,outline_size=out,double_sided='false',**k)
def many(n,mesh,places,parent='.',**k): # places: (x,y,z,scale,ry[,rx,rz])
    buf=[]
    for q in places:
        x,y,z,k_,ry=q[:5]; m=[float(v) for v in T(0,0,0,ry=ry,rx=q[5] if len(q)>5 else 0,rz=q[6] if len(q)>6 else 0)[12:-1].split(',')]
        buf+=[m[0]*k_,m[1]*k_,m[2]*k_,x,m[3]*k_,m[4]*k_,m[5]*k_,y,m[6]*k_,m[7]*k_,m[8]*k_,z]
    s.n(n,'MultiMeshInstance3D',parent,multimesh=s.r('MultiMesh',transform_format=1,instance_count=len(places),mesh=mesh,buffer='PackedFloat32Array(%s)'%', '.join(f'{v:.4g}' for v in buf)),**k)
def refs(nodetext,*names): s.nodes[-1]=s.nodes[-1].replace(']\n',' node_paths=PackedStringArray(%s)]\n'%', '.join(f'"{q}"' for q in names),1).rstrip()+'\n'+nodetext+'\n'

X0,X1,Z0,Z1=-258,246,-216,224; GY=-.4
s.nodes=[q.replace('directional_shadow_max_distance','directional_shadow_max_distance') for q in s.nodes]
block('Floor',(660,1,620),(0,GY-.5,0),shader('army/ground'))
conc=s.mat((.5,.5,.46),0,.9); conc2=s.mat((.4,.4,.37),0,.9); green=s.mat((.33,.38,.2),0,.7); green2=s.mat((.24,.28,.15),0,.75); dkm=s.mat((.1,.1,.1),.1,.6); steel=s.mat((.42,.44,.45),.6,.45); tan_=s.mat((.6,.51,.34),0,.95); orange=s.mat((1,.42,.08),0,.5); white=s.mat((.92,.92,.88),0,.6); red=s.mat((.8,.14,.08),0,.6); yellow=s.mat((.95,.75,.12),0,.6)
hz=s.r('ShaderMaterial',shader=s.e('Shader','res://levels/hazard.gdshader')); cream='Color(0.96, 0.94, 0.82, 1)'
# the wall round it, with wire on top
s.n('Wall','Node3D')
for n_,at,size in(('North',(0,29,Z0),(X1-X0,60,1)),('South',(0,29,Z1),(X1-X0,60,1)),('West',(X0,29,0),(1,60,Z1-Z0)),('East',(X1,29,0),(1,60,Z1-Z0))):
    at=((X0+X1)/2 if n_ in('North','South') else at[0],at[1],(Z0+Z1)/2 if n_ in('West','East') else at[2]); block('Edge'+n_,size,at,None,mesh=False,parent='Wall'); plate('Wall'+n_,(size[0]+.2,5.2,size[2]+.2),(at[0],2.0,at[2]),conc,'Wall'); plate('Foot'+n_,(size[0]+.5,.8,size[2]+.5),(at[0],0,at[2]),conc2,'Wall')
coil=s.r('TorusMesh',material=steel,inner_radius=.42,outer_radius=.46,rings=10,ring_segments=3); cp=[]
for z in(Z0,Z1): cp+=[(X0+k*1.5,5.0,z,1,(k%2)*24-12,0,90) for k in range(int((X1-X0)/1.5))]
for x in(X0,X1): cp+=[(x,5.0,Z0+k*1.5,1,90+(k%2)*24-12,0,90) for k in range(int((Z1-Z0)/1.5))]
many('Wire',coil,cp,'Wall',cast_shadow=0)
rnd=random.Random(11)
# trees and hills nobody can get to
s.n('Beyond','Node3D'); hillm=s.mat((.22,.3,.13),0,1); hill2=s.mat((.27,.34,.18),0,1)
for i in range(22):
    a=i/22*2*pi; r_=rnd.uniform(50,95); far=0
    # clear of the road, however big it is
    hx,hz_=-6+cos(a)*(330+rnd.uniform(0,40)),4+sin(a)*(300+rnd.uniform(0,40))
    while min(hypot(p_[0]-hx-cos(a)*far,p_[2]-hz_-sin(a)*far) for p_ in ts.sample(8))<r_+22: far+=5
    look(f'Hill{i}',ballm(1,(hillm,hill2)[i%2],20),'Transform3D(%g, 0, 0, 0, %g, 0, 0, 0, %g, %g, -4, %g)'%(r_,rnd.uniform(22,48),r_,hx+cos(a)*far,hz_+sin(a)*far),'Beyond',cast_shadow=0)
pine=[cylm(0,1.9,4.2,s.mat((.16,.28,.14),0,1),7),cylm(0,1.5,3.6,s.mat((.2,.33,.16),0,1),7),cylm(.28,.36,2,s.mat((.3,.2,.12),0,1),6)]; tr_=[]
for i in range(330):
    sd=rnd.randrange(4); t=rnd.random(); o=rnd.uniform(3,34); x,z=((X0+(X1-X0)*t,Z0-o),(X0+(X1-X0)*t,Z1+o),(X0-o,Z0+(Z1-Z0)*t),(X1+o,Z0+(Z1-Z0)*t))[sd]; tr_.append((x,z,rnd.uniform(.9,2.1)))
def trees(n_,L,parent,**k): many(n_+'Low',pine[0],[(x,GY+3.4*k_,z,k_,0) for x,z,k_ in L],parent,**k); many(n_+'High',pine[1],[(x,GY+5.6*k_,z,k_,0) for x,z,k_ in L],parent,**k); many(n_+'Trunk',pine[2],[(x,GY+.8*k_,z,k_,0) for x,z,k_ in L],parent,**k)
trees('Pines',tr_,'Beyond',cast_shadow=0)
# the road
H=ts.handles(); P=ts.P; n=len(P); pts=[]
for i in list(range(n))+[0]: pts+=[*H[i][0],*H[i][1],*P[i]]
cv=s.r('Curve3D',bake_interval=1.0,_data='{\n"points": PackedVector3Array(%s),\n"tilts": PackedFloat32Array(%s)\n}'%(', '.join(f'{x:.5g}' for x in pts),', '.join(['0']*(n+1))),point_count=n+1)
S=ts.sample(); acc=[0]
for i in range(1,len(S)+1): acc.append(acc[-1]+dist(S[i-1],S[i%len(S)]))
LEN=acc[-1]
def on(d,side,up=0):
    d%=LEN; i=min(bisect.bisect_right(acc,d)-1,len(S)-1); a,b=S[i],S[(i+1)%len(S)]; f=(d-acc[i])/(acc[i+1]-acc[i]); p=[a[k]+(b[k]-a[k])*f for k in range(3)]
    dx,dz=b[0]-a[0],b[2]-a[2]; h=hypot(dx,dz); return (p[0]-dz/h*side,p[1]+up,p[2]+dx/h*side),atan2(-dx,-dz)*180/pi
def slope(d,l=4): return atan2(on(d+l/2,0)[0][1]-on(d-l/2,0)[0][1],l)*180/pi
def bend(d): return (on(d+15,0)[1]-on(d-15,0)[1]+180)%360-180
def at_x(x,a,b): return min(range(a,b),key=lambda d:abs(on(d,0)[0][0]-x))
JF=float(at_x(-141,1100,1240)); JT=float(at_x(-127.5,1150,1260))
print('length',LEN,'jump',JF,JT,on(JF,0)[0],on(JT,0)[0])
OPEN=((1300,1335),(1455,1495),(1590,1625),(1715,1745),(1830,1860)); LEFT=((62,152),(225,265),(330,365),(480,520),(650,694),(790,836),(1950,1990))
v2=lambda L:'Array[Vector2]([%s])'%', '.join(f'Vector2({a}, {b})' for a,b in L)
s.n('Road','Path3D',curve=cv,script=rs,road_material=shader('army/asphalt'),kerb_material=s.r('ShaderMaterial',shader=s.e('Shader','res://levels/kerb.gdshader')),sidewalk_material=conc2,bank_material=shader('army/ground'),wall_material=conc,underside_material=conc2,led_material=glow((1.3,.55,.1)),jump_from=JF,jump_to=JT,ramp_height=1.4,openings=v2(OPEN),left_openings=v2(LEFT))
rcf=s.e('Script','res://west/road_cliff.gd'); low=lambda d:on(d,0)[0][1]>1.4
earth=shader('west/rock',dark=col((.2,.17,.11)),light=col((.36,.32,.2)))
up0=next(d for d in range(840,1100) if low(d)); dn1=next(d for d in range(1300,1200,-1) if low(d))
s.n('Climbs','Node3D')
for i,(a,b) in enumerate(((up0,JF-.3),(JT+.3,dn1))): s.n(f'Climb{i}','StaticBody3D','Climbs',script=rcf,**{'from':float(a),'to':float(b)},number=i+5,rough=1.2,material=earth); refs('road = NodePath("../../Road")','road')
# the net under the jump, with camouflage on it
(nx,ny,nz),nr=on((JF+JT)/2,0); NW,NL=25,JT-JF-.6
s.n('BounceNet','Area3D',transform=T(nx,3.2,nz,ry=nr),collision_layer=0,collision_mask=14,script=s.e('Script','res://levels/bounce_net.gd')); refs('road = NodePath("../Road")','road')
s.n('Shape','CollisionShape3D','BounceNet',transform=T(0,.35,0),shape=box_shape((NW,1.9,round(NL,1)))); s.n('Net','MeshInstance3D','BounceNet',mesh=s.r('PlaneMesh',size=f'Vector2({NW}, {NL:.1f})',subdivide_width=14,subdivide_depth=14),material_override=s.r('ShaderMaterial',shader=s.e('Shader','res://levels/net.gdshader')),cast_shadow=0)
for q,sz,at in(('Left',(.35,.35,NL),(-NW/2,0,0)),('Right',(.35,.35,NL),(NW/2,0,0)),('Near',(NW,.35,.35),(0,0,NL/2)),('Far',(NW,.35,.35),(0,0,-NL/2))): s.n('Frame'+q,'MeshInstance3D','BounceNet',transform=T(*at),mesh=box_mesh(sz,green2))
sound(s,'Sound','boing','BounceNet',far=60,size=10)
# --- buildings
s.n('Base','Node3D'); glass=s.mat((.28,.38,.42),.3,.2); nh=0
def shell_of(r_,l_,m): return cylm(r_,r_,l_,m,24,cap_top='false',cap_bottom='false')
def hut(x,z,ry,name='',sub='',c=green,l_=15,r_=5.2):
    global nh
    g=f'Hut{nh}'; nh+=1; s.n(g,'Node3D','Base',transform=T(x,GY,z,ry=ry)); g='Base/'+g # its front faces its own +z
    block('Solid',(r_*2-.6,r_*.86,l_),(0,r_*.43,0),None,parent=g,mesh=False); look('Roof',cylm(r_,r_,l_,c,24),T(0,0,0,rx=90),g); many('Ribs',s.r('TorusMesh',material=green2,inner_radius=r_-.05,outer_radius=r_+.13,rings=24,ring_segments=4),[(0,0,-l_/2+.3+k*2.4,1,0,90) for k in range(int(l_/2.4)+1)],g)
    plate('Door',(2.0,2.8,.12),(0,1.4,l_/2+.03),green2,g); [plate(f'Pane{k}',(1.3,1.0,.12),(k*3.0,2.0,l_/2+.03),glass,g) for k in(-1,1)]; plate('Lamp',(.5,.2,.4),(0,3.2,l_/2+.15),lamp,g)
    if name: plate('Board',(5.6,1.0,.14),(0,3.9,l_/2+.06),white,g); text('Name',name,T(0,4.02 if sub else 3.9,l_/2+.15),64,g,'Color(0.12, 0.15, 0.08, 1)',px=min(.0105,5.2/(len(name)*36))); sub and text('Sub',sub,T(0,3.6,l_/2+.15),30,g,'Color(0.3, 0.3, 0.2, 1)',px=.0095)
for i,(nm,sb) in enumerate((('BARRACKS A',''),('BARRACKS B',''),('MESS HALL','It is'),('LAUNDRY',''),('SICK BAY',''),('HQ',''),('LOST LIMBS','Please take only your own'),('BAND ROOM',''),('SUPPLY',''))): hut(-148+i*31,207,180,nm,sb,(green,green2,green)[i%3])
# the motor pool: a long roof on posts, open to the road
s.n('Shed','Node3D','Base',transform=T(76,GY,112)); g='Base/Shed'
block('Back',(66,5.4,.5),(0,2.7,-8),conc,parent=g); block('Roof',(68,.4,18),(0,5.9,0),green,parent=g,rx=4)
for k in range(5): block(f'Post{k}',(.5,5.8,.5),(-32+k*16,2.9,8),steel,parent=g)
for k,sx in enumerate((-1,1)): block(f'End{k}',(.5,5.4,16),(sx*33,2.7,0),conc,parent=g)
plate('Slab',(68,.06,40),(0,.03,12),conc2,g); plate('Sign',(26,2.4,.3),(0,7.4,8.6),green2,g); text('Name','MOTOR POOL',T(0,7.35,8.8),165,g,cream,px=.0125)
many('Lines',box_mesh((.2,.02,7),yellow),[(-28+k*8,.075,9,1,0) for k in range(8)],g)
s.n('MotorPool','Node3D'); pks=s.e('Script','res://army/parking_spot.gd'); hv,tk=s.e('Resource','res://karts/stats/humvee.tres'),s.e('Resource','res://karts/stats/tank.tres'); npk=0
def park(kind,x,z,ry):
    global npk
    s.n(f'Spot{npk}','Marker3D','MotorPool',transform=T(x,GY+1.0,z,ry=ry),script=pks,stats=hv if kind=='h' else tk); npk+=1
for i,k_ in enumerate('hthhth'): park(k_,48+i*8+(8 if i>2 else 0),119,180)
# the cargo plane, nose towards -x, for driving through
PX,PZ=30,-152; s.n('Plane','Node3D','Base',transform=T(PX,GY,PZ,ry=90)); g='Base/Plane'; hull=s.mat((.44,.48,.42),.2,.55); hull2=s.mat((.34,.38,.32),.2,.6)
look('Skin',cylm(5,5,46,hull,28,cap_top='false',cap_bottom='false'),T(0,4.7,0,rx=90),g); [look(f'Hoop{k}',s.r('TorusMesh',material=hull2,inner_radius=4.85,outer_radius=5.15,rings=28,ring_segments=6),T(0,4.7,z,rx=90),g) for k,z in enumerate((-23,23))]
[look('End'+e_,s.e('ArrayMesh','res://army/plane_end.res'),T(0,4.7,z_,ry=r_),g,material_override=hull2) for e_,z_,r_ in(('Front',-23.03,180),('Back',23.03,0))]
block('Deck',(8.0,.4,46),(0,1.2,0),steel,parent=g); inn=s.mat((.3,.33,.3),0,.8)
for q_,sx in(('L',-1),('R',1)): block('Side'+q_,(.3,5.6,46),(sx*3.95,4.2,0),inn,parent=g); plate('Bench'+q_,(.7,.12,40),(sx*3.4,2.1,0),red,g); many('Lamps'+q_,box_mesh((.12,.12,1.2),lamp),[(sx*3.75,5.9,-18+k*6,1,0) for k in range(7)],g)
block('Ceiling',(7.8,.3,46),(0,7.2,0),inn,parent=g)
def ramp_(n_,z0,z1): # from the ground at z0 up to the deck at z1
    l_=hypot(z1-z0,1.4); a=atan2(1.4,abs(z1-z0))*180/pi*(1 if z0>z1 else -1); block(n_,(7.8,.3,l_),(0,.7-.13,(z0+z1)/2),hz,parent=g,rx=a)
ramp_('RampBack',32.5,22.8); ramp_('RampFront',-32.5,-22.8)
look('Visor',s.r('SphereMesh',material=hull,radius=5.0,height=6.4,is_hemisphere='true',radial_segments=24,rings=8),T(0,9.4,-24.5,rx=-20),g); plate('Fin',(.7,10,7),(0,14,19),hull,g,rx=-14); plate('Tailplane',(22,.5,4.4),(0,18.4,21),hull,g); block('Wing',(66,.8,8),(0,9.9,-3),hull,parent=g)
for k,x in enumerate((-24,-13,13,24)):
    look(f'Engine{k}',cylm(1.25,1.0,5,hull2,16),T(x,8.9,-7.2,rx=-90),g); s.n(f'Prop{k}','Node3D',g,transform=T(x,8.9,-9.9),script=s.e('Script','res://army/spinner.gd'),axis=V(0,0,1),speed=1.6); look('Cone',ballm(.5,red,10),T(0,0,0),f'{g}/Prop{k}'); [plate(f'Blade{b}',(.42,5.4,.1),(0,0,-.1),dkm,f'{g}/Prop{k}',rz=b*60) for b in range(3)]
for k,(x,z) in enumerate(((-4.2,3),(4.2,3),(-4.2,-1),(4.2,-1))): look(f'Wheel{k}',cylm(.95,.95,.8,dkm,14),T(x,.95,z,rz=90),g)
def paint(n,file,mesh,rad,wide,at,par,along=0,up=0):
    from PIL import Image
    im=Image.open(f'army/words/{file}.png'); m=s.r('ShaderMaterial',shader=s.e('Shader','res://army/painted_words.gdshader'),**{'shader_parameter/words':s.e('Texture2D',f'res://army/words/{file}.png'),'shader_parameter/radius':float(rad),'shader_parameter/size':f'Vector2({wide}, {wide*im.height/im.width:.3f})','shader_parameter/middle':f'Vector2({along}, {up})'})
    look(n,mesh(m),at,par); s.nodes[-1]=s.nodes[-1].rstrip()+'\ncast_shadow = 0\n'
for n_,f_,w_,u_ in(('Name','crumple_air',12.5,1.0),('Sub','we_land',11.0,-.55)): paint(n_,f_,lambda m:cylm(5.03,5.03,14,m,28,cap_top='false',cap_bottom='false'),5.03,w_,T(0,4.7,6,rx=90),g,0,u_)
def inplane(x,z,y): return (PX+z,GY+y,PZ-x)
# airfield: a slab, windsock, tower with a radar, helicopter
s.n('Airfield','Node3D','Base'); g='Base/Airfield'; plate('Apron',(150,.06,34),(30,GY+.03,-152),conc2,g); many('Dashes',box_mesh((6,.02,.5),white),[(-34+k*14,GY+.075,-137,1,0) for k in range(10)],g)
block('Tower',(6,13,6),(126,GY+6.5,-140),conc,parent=g); plate('Cab',(8.4,3.4,8.4),(126,GY+14.6,-140),glass,g); plate('CabTop',(9.4,.5,9.4),(126,GY+16.5,-140),green2,g); plate('CabFloor',(9.4,.4,9.4),(126,GY+12.9,-140),green2,g)
s.n('Radar','Node3D',g,transform=T(126,GY+17,-140),script=s.e('Script','res://army/spinner.gd'),speed=.18); plate('Mast',(.4,2.4,.4),(0,1.0,0),steel,g+'/Radar'); look('Dish',s.r('SphereMesh',material=white,radius=2.6,height=1.7,is_hemisphere='true',radial_segments=18,rings=6),T(0,2.6,-.5,rx=100),g+'/Radar'); look('Horn',cylm(.05,.2,1.5,orange,8),T(0,2.6,-1.9,rx=-90),g+'/Radar')
text('TowerName','CONTROL',T(126,GY+9.6,-136.95),120,g,'Color(0.15, 0.2, 0.1, 1)',px=.0125); text('TowerSub','(NONE)',T(126,GY+8.2,-136.95),70,g,'Color(0.15, 0.2, 0.1, 1)',px=.0125)
s.n('Helicopter','Node3D',script=s.e('Script','res://army/helicopter.gd')); h_='Helicopter'
look('Cabin','%s'%s.r('CapsuleMesh',material=green,radius=1.7,height=6.4,radial_segments=16,rings=6),T(0,0,0,rx=90),h_); look('Glass',ballm(1.55,glass,14),T(0,.25,-1.95),h_); plate('Boom',(.6,.7,6.5),(0,.5,5.4),green,h_); plate('Fin',(.2,2.0,1.2),(0,1.5,8.4),green2,h_); plate('Hub',(.6,1.0,.6),(0,1.95,0),dkm,h_)
s.n('Rotor','Node3D',h_,transform=T(0,2.5,0),script=s.e('Script','res://army/spinner.gd'),speed=3.1); [plate(f'Blade{b}',(13,.08,.5),(0,0,0),dkm,h_+'/Rotor',ry=b*90) for b in range(2)]; s.n('Tail','Node3D',h_,transform=T(.3,1.6,8.5),script=s.e('Script','res://army/spinner.gd'),axis=V(1,0,0),speed=4.0); [plate(f'Blade{b}',(.06,2.4,.25),(0,0,0),dkm,h_+'/Tail',rx=b*90) for b in range(2)]
for q_,sx in(('L',-1),('R',1)): plate('Skid'+q_,(.14,.14,5),(sx*1.4,-2.1,-.2),dkm,h_); [plate(f'Leg{q_}{k}',(.1,1.0,.1),(sx*1.2,-1.6,z),dkm,h_,rz=sx*18) for k,z in enumerate((-1.6,1.4))]
paint('Name','taxi',lambda m:s.r('CylinderMesh',material=m,top_radius=1.715,bottom_radius=1.715,height=3.0,radial_segments=16,rings=1,cap_top='false',cap_bottom='false'),1.715,2.5,T(0,0,.35,rx=90),h_,0,.1); sound(s,'Chop','chug',h_,-6,150,14); s.nodes[-1]=s.nodes[-1].rstrip()+'\nautoplay = true\npitch_scale = 2.2\n'
# --- the battlefield
s.n('Field','Node3D'); nf=0; used=[(76,118,46),(126,-140,9),(PX,PZ,40),(PX-30,PZ,16),(PX+30,PZ,16)]
sbag=s.r('CapsuleMesh',material=tan_,radius=.24,height=.95,radial_segments=8,rings=2); bags=[]
def bagwall(x,z,ry,w=6,rows=4,bend_=0): # a curved row of sandbags with something solid in it
    global nf
    m_=max(1,round(w/3)); 
    for j in range(m_):
        t=(j+.5)/m_-.5; a=ry*pi/180; off=bend_*(1-4*t*t); X=x+cos(a)*t*w+sin(a)*off; Z=z-sin(a)*t*w+cos(a)*off; block(f'Bags{nf}',(w/m_+.3,rows*.36,.8),(X,GY+rows*.18,Z),None,ry+(-t*bend_*70/w if bend_ else 0),parent='Field',mesh=False); nf+=1
        for r_ in range(rows):
            k_=round(w/m_/.85)
            for q in range(k_):
                u=((q+.5+(r_%2)*.4)/k_-.5)*w/m_; b_=ry; bags.append((X+cos(a)*u,GY+.2+r_*.36,Z-sin(a)*u,1,b_+rnd.uniform(-6,6),0,90))
cont=[s.mat(c,.1,.7) for c in((.55,.2,.12),(.2,.33,.42),(.36,.41,.22),(.72,.58,.2),(.5,.5,.48))]
def container(x,z,ry,lvl=0,c=None,words=''):
    global nf
    c=c if c is not None else rnd.choice(cont); g=f'Box{nf}'; nf+=1; s.n(g,'StaticBody3D','Field',transform=T(x,GY+1.35+lvl*2.7,z,ry=ry)); g='Field/'+g; s.n('Shape','CollisionShape3D',g,shape=box_shape((6.4,2.7,2.7))); s.n('Mesh','MeshInstance3D',g,mesh=box_mesh((6.4,2.7,2.7),c)); many('Ribs',box_mesh((.14,2.5,2.84),c),[(-2.9+k*.72,0,0,1,0) for k in range(9)],g)
    if words: text('Words',words,T(0,.2,1.44),70,g,cream,px=.011)
def hedgehog(x,z):
    global nf
    g=f'Hedgehog{nf}'; nf+=1; s.n(g,'StaticBody3D','Field',transform=T(x,GY+.75,z,ry=rnd.uniform(0,90))); g='Field/'+g; s.n('Shape','CollisionShape3D',g,shape=box_shape((1.3,1.5,1.3))); [plate(f'Beam{k}',(.24,3.0,.24),(0,0,0),s.mat((.38,.2,.13),.4,.7),g,rx=a,rz=b) for k,(a,b) in enumerate(((45,0),(-45,45),(20,-60)))]
def crater(x,z,r_=3.0):
    global nf
    look(f'Crater{nf}',s.r('TorusMesh',material=s.mat((.3,.23,.15),0,1),inner_radius=r_*.55,outer_radius=r_,rings=16,ring_segments=6),'Transform3D(1, 0, 0, 0, 0.35, 0, 0, 0, 1, %g, %g, %g)'%(x,GY,z),'Field'); look(f'Scorch{nf}',cylm(r_*.75,r_*.75,.04,s.mat((.13,.11,.09),0,1),16),T(x,GY+.05,z),'Field'); nf+=1
def tower(x,z,ry): # a deck five metres up, with a plank to walk up
    global nf
    g=f'Tower{nf}'; nf+=1; s.n(g,'Node3D','Field',transform=T(x,GY,z,ry=ry)); g='Field/'+g
    block('Deck',(5,.3,5),(0,5,0),wood,parent=g); [block(f'Leg{k}',(.35,5,.35),(sx*2.2,2.5,sz*2.2),beam,parent=g) for k,(sx,sz) in enumerate(((-1,-1),(1,-1),(-1,1),(1,1)))]; [plate(f'Brace{k}',(.15,6.4,.15),(0,2.5,sz*2.25),beam,g,rz=42*(1 if k else -1)) for k,sz in enumerate((-1,1))]
    block('RailN',(5,1,.2),(0,5.6,-2.4),wood,parent=g); block('RailE',(.2,1,5),(2.4,5.6,0),wood,parent=g); block('RailW',(.2,1,5),(-2.4,5.6,0),wood,parent=g); [plate(f'Pole{k}',(.18,3,.18),(sx*2.3,6.6,sz*2.3),beam,g) for k,(sx,sz) in enumerate(((-1,-1),(1,-1),(-1,1),(1,1)))]; plate('Roof',(6,.2,6),(0,8.2,0),green,g,rx=6)
    l_=hypot(9,5.1); block('Plank',(1.7,.2,l_),(0,2.5,2.4+4.5),wood,parent=g,rx=atan2(5.1,9)*180/pi)
    return x,GY+5.4,z
def target(x,z,ry,words=''):
    global nf
    g=f'Target{nf}'; nf+=1; s.n(g,'StaticBody3D','Field',transform=T(x,GY,z,ry=ry)); g='Field/'+g; s.n('Shape','CollisionShape3D',g,transform=T(0,1,0),shape=box_shape((.9,2,.2))); pw=s.mat((.72,.56,.36),0,.9)
    plate('Body',(.8,1.1,.08),(0,.95,0),pw,g); look('Head',cylm(.3,.3,.08,pw,16),T(0,1.8,0,rx=90),g); look('Ring',cylm(.3,.3,.02,red,16),T(0,1.0,.05,rx=90),g); look('Ring2',cylm(.2,.2,.02,white,16),T(0,1.0,.06,rx=90),g); look('Ring3',cylm(.1,.1,.02,red,16),T(0,1.0,.07,rx=90),g); plate('EyeL',(.08,.08,.02),(-.1,1.85,.05),dkm,g); plate('EyeR',(.08,.08,.02),(.1,1.85,.05),dkm,g); plate('Leg',(.1,.6,.1),(0,.25,-.05),beam,g)
    if words: text('Words',words,T(0,2.45,.05),50,g,'Color(0.1, 0.1, 0.1, 1)',px=.007,out=8,outline_modulate='Color(1, 1, 1, 0.8)')
flat=[(a[0],a[2],a[1]) for a in S[::4]]
def free(x,z,r_): return X0+6+r_<x<X1-6-r_ and Z0+6+r_<z<Z1-24-r_ and all(hypot(x-a,z-b)>r_+14.5+max(0,y_)*.35 for a,b,y_ in flat) and all(hypot(x-a,z-b)>r_+q_ for a,b,q_ in used)
# hand made: the big field in the south east, with a tower at each end
perches=[]
for x,z,ry in((178,92,90),(18,92,-90),(60,-96,0),(-150,-92,200),(-170,122,150)):
    assert free(x,z,4),(x,z); perches.append(tower(x,z,ry)); used.append((x,z,11))
for x,z,ry,w,b in((120,84,0,9,1.2),(96,70,30,7,1),(140,66,-40,7,1),(118,104,180,9,1.2),(150,96,90,6,.8),(-60,-60,20,8,1),(-96,-88,-15,9,1.2),(-120,-60,100,7,1),(20,-104,0,8,1),(-20,-88,60,7,1),(110,-94,-30,8,1),(-190,108,0,8,1),(30,-14,90,8,1),(56,0,0,9,1.2),(76,-22,-60,7,1)):
    if free(x,z,3): bagwall(x,z,ry,w,4,b); used.append((x,z,6))
    else: print('no room for bags',x,z)
sj=('','THIS SIDE DOWN','','NOT SNACKS','','','LEFT BOOTS','')
for i,(x,z,ry) in enumerate(((158,70,10),(166,112,80),(100,98,60),(36,86,15),(-40,-100,70),(-140,-120,20),(-100,-120,95),(-70,-88,40),(80,-104,5),(150,-96,60),(-150,126,30),(-176,98,100),(64,-30,20),(40,4,80))):
    if free(x,z,4): container(x,z,ry,0,None,sj[i%8]); used.append((x,z,5.5)); i%3==0 and container(x+.4,z+.3,ry+12,1)
    else: print('no room for box',x,z)
for i,(x,z,w_) in enumerate(((128,-104,'ME'),(134,-104,''),(140,-104,'YOU'),(-80,-108,'THEM'),(-74,-108,''),(-86,-108,'US'),(132,92,''),(108,88,'CHAD'),(130,78,''),(-160,108,'BOSS'),(44,-10,''),(66,-8,'MIME'))):
    if free(x,z,1): target(x,z,rnd.uniform(-25,25),w_); used.append((x,z,1.6))
def place(r_,far=200):
    for _ in range(6000):
        x,z=rnd.uniform(X0+8,X1-8),rnd.uniform(Z0+8,Z1-28)
        if free(x,z,r_) and min(hypot(x-a,z-b) for a,b,_y in flat)<far: used.append((x,z,r_)); return x,z
    raise SystemExit('no room '+str(r_))
# a street of containers to sneak about in, tents, and what is left of a tank
for i,(x,z,ry,l_) in enumerate(((132,106,90,0),(132,113,90,0),(140,118,0,0),(147.5,118,0,1),(124,118,0,0),(154,112,90,0),(154,105,90,1),(147,99,0,0),(139,99,0,0),(143,108,40,0),(-128,-84,0,0),(-120.5,-84,0,1),(-113,-78,90,0),(-134,-78,90,0),(-134,-70,90,1),(-116,-70,60,0),(46,-110,0,0),(53.5,-110,0,1),(61,-104,90,0),(39,-104,90,0))):
    if free(x,z,1) or i<10: container(x,z,ry,0,None,sj[i%8] if i%2 else ''); used.append((x,z,3.4)); l_ and container(x,z+.2,ry+7,1)
used.append((142,108,18))
canvas=s.mat((.36,.4,.24),0,1)
def tent(x,z,ry):
    global nf
    g=f'Tent{nf}'; nf+=1; s.n(g,'StaticBody3D','Field',transform=T(x,GY,z,ry=ry)); g='Field/'+g; s.n('Shape','CollisionShape3D',g,shape=s.r('ConvexPolygonShape3D',points='PackedVector3Array(-3, 0, -4, 3, 0, -4, 0, 3.6, -4, -3, 0, 4, 3, 0, 4, 0, 3.6, 4)')); s.n('Mesh','MeshInstance3D',g,transform=T(0,1.8,0),mesh=s.r('PrismMesh',material=canvas,size=V(6,3.6,8))); plate('Flap',(1.7,2.0,.05),(0,1.0,4.01),dkm,g); plate('Pole',(.12,4.1,.12),(0,2.0,4.1),beam,g); plate('Mark',(.9,.9,.05),(0,2.6,4.03),white,g); plate('MarkA',(.45,.45,.06),(-.22,2.82,4.04),dkm,g); plate('MarkB',(.45,.45,.06),(.22,2.38,4.04),dkm,g)
for x,z,ry in((-8,-92,20),(4,-108,-10),(-30,-108,15),(-196,96,100),(-178,130,20),(-150,102,-60),(20,108,30),(16,124,60),(8,68,-20),(28,66,10),(-160,-100,60),(-150,-68,10)):
    if free(x,z,3.5): tent(x,z,ry); used.append((x,z,6))
def wreck(x,z,ry):
    global nf
    g=f'Wreck{nf}'; nf+=1; rust=s.mat((.32,.19,.12),.3,.8); s.n(g,'StaticBody3D','Field',transform=T(x,GY,z,ry=ry)); g='Field/'+g; s.n('Shape','CollisionShape3D',g,transform=T(0,.7,0),shape=box_shape((3,1.4,4))); plate('Hull',(2.0,.8,3.6),(0,.75,0),rust,g,rx=4); plate('TreadL',(.55,.8,3.9),(-1.25,.45,0),dkm,g); plate('TreadR',(.55,.8,3.9),(1.25,.35,.2),dkm,g,rz=9); look('Turret',cylm(.8,1.0,.6,rust,14),T(1.9,.5,1.8,rx=70,rz=20),g); look('Gun',cylm(.12,.12,2.4,rust,10),T(2.6,.7,.2,rx=62,ry=-20),g); block('Tree',(.1,.1,.1),(0,1,0),None,parent=g,mesh=False,solid=False); look('Flower',ballm(.16,yellow,8),T(.2,1.5,-.6),g); plate('Stalk',(.04,.5,.04),(.2,1.25,-.6),green,g)
for x,z,ry in((92,86,40),(-110,-104,120),(60,-20,200),(-206,118,75)):
    if free(x,z,3): wreck(x,z,ry); used.append((x,z,5))
for i in range(26): crater(*place(3.2),rnd.uniform(1.8,3.1))
for i in range(34): hedgehog(*place(1.4))
for i in range(26): x,z=place(3); bagwall(x,z,rnd.uniform(0,180),rnd.choice((4,5,6)),3)
inner=[(*place(2.2),rnd.uniform(.8,1.35)) for i in range(54)]; trees('Inner',inner,'Field'); s.n('Trunks','StaticBody3D','Field'); [s.n(f'Tree{i}','CollisionShape3D','Field/Trunks',transform=T(x,GY+2,z),shape=s.r('CylinderShape3D',height=4.0,radius=round(.42*k_,2))) for i,(x,z,k_) in enumerate(inner)]
many('Sandbags',sbag,bags,'Field')
park('t',-88,-134+4,200) if False else None
for k_,x,z,ry in(('h',96,-122,250),('t',-60,-120,20),('h',-160,-60,120),('t',140,110,60),('h',-190,128,90)):
    if not free(x,z,2.4): x,z=place(3)
    used.append((x,z,5)); park(k_,x,z,ry)
print('vehicles',npk)
# mortars that are to blame for it
s.n('Barrage','Node3D',script=s.e('Script','res://army/barrage.gd'),zones=v2(((165,235),(1310,1380),(560,625),(1610,1680),(1880,1945))),ring=s.r('ShaderMaterial',shader=s.e('Shader','res://army/warning.gdshader'))); refs('road = NodePath("../Road")','road')
for i in range(4):
    x,z=(-112+i*5,-104+(i%2)*2); g=f'Mortar{i}'; s.n(g,'Node3D','Field',transform=T(x,GY,z,ry=-60)); g='Field/'+g; look('Tube',cylm(.22,.26,2.2,green2,12),T(0,1.0,-.3,rx=-30),g); look('Plate',cylm(.7,.8,.12,dkm,14),T(0,.08,.3),g); plate('LegL',(.08,1.5,.08),(-.35,.7,-.8),dkm,g,rx=18,rz=-18); plate('LegR',(.08,1.5,.08),(.35,.7,-.8),dkm,g,rx=18,rz=18)
# --- things to pick up and drive over
s.n('ItemCrates','Node3D'); ic=s.e('PackedScene','res://items/item_crate.tscn'); q=0
for d in(190,420,590,905,1075,1275,1425,1560,1780,1915,2030):
    for sd in(-5.4,-1.8,1.8,5.4): (x,y,z),_r=on(d,sd); s.n(f'Crate{q}',None,'ItemCrates',inst=ic,transform=T(x,y,z)); q+=1
for z_ in(-9,-13):
    for x_ in(-2,2): s.n(f'Crate{q}',None,'ItemCrates',inst=ic,transform=T(*inplane(x_,z_,1.4))); q+=1
RAMPS=((380,-3),(1360,3),(1530,-3.2),(1650,0),(1765,3.2))
s.n('Bumps','Node3D'); rmp=s.e('PackedScene','res://levels/ramp.tscn')
for i,(d,sd) in enumerate(RAMPS):
    (x,y,z),r=on(d,sd); s.n(f'Ramp{i}',None,'Bumps',inst=rmp,transform=Tt(x,y,z,slope(d+3,6),r))
    for x_ in(-1.2,1.2): (a,b,c),_=on(d+15,sd+x_,2.3); s.n(f'Crate{q}',None,'ItemCrates',inst=ic,transform=T(a,b,c)); q+=1
s.n('BoostPads','Node3D')
for i,(d,sd) in enumerate(((50,3.4),(300,-3),(470,3),(640,3.4),(720,-3),(760,3),(880,0),(JF-46,-3.6),(JF-46,3.6),(1290,0),(1420,-3.2),(1580,3.2),(1700,-3),(1870,3.2),(2010,-3.2),(2070,3.2))): (x,y,z),r=on(d,sd,.01); s.n(f'Pad{i}',None,'BoostPads',inst=bp,transform=Tt(x,y,z,slope(d),r))
s.n('PlanePad',None,'BoostPads',inst=bp,transform=T(*inplane(0,4,1.42),ry=90))
s.n('Props','Node3D'); fb=s.e('PackedScene','res://army/fuel_barrel.tscn'); bx_=s.e('PackedScene','res://levels/cone.tscn'); k=0
def prop(at,what=fb):
    global k; s.n(f'Prop{k}',None,'Props',inst=what,transform=T(*at)); k+=1
for d,sg in((255,1),(440,-1),(540,1),(1040,-1),(1400,1),(1690,-1),(1810,1),(2000,1)): [prop(on(d+i*3.2,sg*(5.2-(i%2)*1.1),.02)[0]) for i in range(3)]
for x,z in((160,74),(98,102),(38,90),(-44,-104),(-104,-116),(76,-108),(148,-100),(-148,122),(62,-26)): [prop((x+a,GY+.02,z+b)) for a,b in((-3.6,-3.4),(-2.6,-3.9))]
for d in(340,348,356,1470,1478,1486): prop(on(d,rnd.uniform(-6,6),.02)[0],bx_)
# guns, everywhere
RI,BZ,SN,BB,JP=23,24,25,18,21; ws=s.e('Script','res://items/weapon_spot.gd'); s.n('Weapons','Node3D')
W=[(RI,(x,GY+.5,125)) for x in(44,60,92,112)]+[(BZ,(76,GY+.5,125)),(SN,perches[0]),(SN,perches[1]),(BZ,perches[2]),(SN,perches[3]),(SN,perches[4])]
W+=[(kd,(x,GY+.5,z)) for kd,x,z in((RI,120,87),(BZ,118,101),(RI,142,69),(RI,-60,-56),(RI,-94,-84),(BZ,-118,-60),(RI,20,-100),(RI,108,-90),(BZ,30,-10),(RI,58,4),(RI,-188,112),(JP,166,108))]
W+=[(BZ,inplane(0,-4,1.8)),(RI,on(1475,0,.5)[0]),(RI,on(505,-8.6,.6)[0]),(RI,on(1605,0,.5)[0]),(BZ,on(1845,-8.6,.6)[0])]
for i,(kd,at) in enumerate(W): s.n(f'Spot{i}','Marker3D','Weapons',transform=T(*at),script=ws,kind=kd,seconds=15.0)
print('weapons',len(W),'props',k,'crates',q)
# signs over the road
s.n('Gantries','Node3D')
for i,(g,d,t1,t2) in enumerate((('Start',0,'CAMP CRUMPLE','BE ALL THAT IS LEFT OF YOU'),('Range',300,'LIVE FIRE',''),('Runway',612,'RUNWAY',''),('Hill',850,'PAPERCUT HILL',''),('Jump',JF-62,'BRIDGE OUT','ORDERS ARE ORDERS'),('Course',1262,'OBSTACLE COURSE',''),('Duck',1545,'DUCK','NOT THE BIRD'),('Home',1960,'AT EASE',''))):
    (x,y,z),r=on(d,0); s.n(g,'Node3D','Gantries',transform=T(x,y,z,ry=r)); g='Gantries/'+g
    for q_,sx in(('L',-10.9),('R',10.9)): plate('Post'+q_,(.8,9,.8),(sx,4,0),steel,g); look('Lamp'+q_,ballm(.4,lamp,10),T(sx,8.9,0),g)
    plate('Beam',(22.6,2.9,.5),(0,7.1,0),green2,g); plate('Edge',(23.2,.3,.7),(0,8.6,0),hz,g); plate('Edge2',(23.2,.3,.7),(0,5.6,0),hz,g); text('Title',t1,T(0,7.62 if t2 else 7.1,.33),88,g,cream,out=18); t2 and text('What',t2,T(0,6.35,.33),44,g,cream,out=12)
s.n('Arrows','Node3D'); ab=0; d=60; clear=[*OPEN,*LEFT]
while d<LEN-30:
    b=bend(d)
    if abs(b)>30 and all(abs(bend(d+e))<=abs(b)+.01 for e in range(-24,25,3)):
        for e in(-14,0,14):
            if any(a-4<d+e<c+4 for a,c in(OPEN if b>0 else clear)): continue
            side=(1 if b>0 else -1)*10.25; (x,y,z),r=on(d+e,side,2.0); q_=f'Board{ab}'; ab+=1
            s.n(q_,'Node3D','Arrows',transform=T(x,y,z,ry=r+(1 if b>0 else -1)*-38)); plate('Back',(3.4,1.4,.14),(0,0,0),green2,'Arrows/'+q_); text('Text','<<<' if b>0 else '>>>',T(0,.05,.1),110,'Arrows/'+q_,cream)
        d+=40
    d+=3
s.n('Posters','Node3D')
for i,(d,sd,t1,t2,c) in enumerate(((120,17,'WE WANT YOU','AND YOUR INSURANCE',red),(205,16,'LOOSE LIMBS','SINK SHIPS',green2),(500,17,'DENTS ARE','JUST MEDALS',cont[1]),(1330,-16,'IF YOU CAN READ THIS','DUCK',yellow),(1735,16,'SALUTE','WITH THE ARM YOU HAVE',cont[1]))):
    (x,y,z),r=on(d,sd); y=GY; g=f'Poster{i}'; s.n(g,'Node3D','Posters',transform=T(x,y,z,ry=r+(-34 if sd>0 else 34))); g='Posters/'+g; [plate(f'Leg{k_}',(.35,5,.35),(sx*3.4,2.5,-.2),beam,g) for k_,sx in enumerate((-1,1))]; plate('Board',(9,4.2,.25),(0,5.2,0),c,g); plate('Rim',(9.4,.25,.4),(0,7.4,0),white,g); plate('Rim2',(9.4,.25,.4),(0,3.0,0),white,g); text('Title',t1,T(0,6.05,.15),130,g,cream,px=min(.0125,8.2/(len(t1)*74)),out=10); text('Sub',t2,T(0,4.5,.15),80,g,cream,px=min(.0125,8.2/(len(t2)*46)),out=8)
# a flag for the parade ground
block('FlagPole',(.3,15,.3),(-30,GY+7.5,197),steel,parent='Base'); plate('Flag',(5,3,.08),(-27.4,GY+13.3,197),orange,'Base'); [plate(f'FlagSq{k_}',(1.25,1.25,.1),(-27.4+(k_%2-.5)*1.25,GY+13.3+(k_//2-.5)*1.25,197),(dkm if k_ in(0,3) else white),'Base') for k_ in range(4)]
# soldiers, each at a crossing
s.nodes.append('[node name="Crowd" type="Node3D" parent="." node_paths=PackedStringArray("road", "race")]\n'+f'script = {s.e("Script","res://people/crowd.gd")}\nroad = NodePath("../Road")\nrace = NodePath("../Race")\n')
WK=[s.e('PackedScene',f'res://people/{q_}.tscn') for q_ in('recruit','inspector','subject_zero','sergeant')]; q=0; coats=((.85,.7,.5),(.6,.42,.3),(.92,.8,.62),(.45,.32,.24),(.8,.6,.45),(.7,.5,.36))
def person(kind,d,sd,c_=None):
    global q
    (x,y,z),r=on(d,sd,.16); s.n(f'Person{q}',None,'Crowd',inst=WK[kind],transform=T(x,y,z,ry=r+(90 if sd>0 else -90)),**({'paint':col(c_)} if c_ else {})); q+=1
stripes=[]
for ci,(d,many_) in enumerate(((34,5),(175,3),(280,3),(410,2),(575,3),(675,3),(845,2),(960,2),(1345,3),(1440,2),(1575,3),(1755,2),(1890,3),(2015,3),(2085,4))):
    for i in range(8): (x,y,z),r=on(d,-6.3+i*1.8,.012); stripes.append((x,y,z,1,r,slope(d,3)))
    for i in range(many_): person(3 if i==1 and ci%2==0 else 0,d+(i-(many_-1)/2)*1.6,8.7*(-1)**i,coats[(ci*3+i)%6])
for d,sd in((100,8.7),(1230,-8.7)): person(1,d,sd)
person(2,90,6); many('Boards',box_mesh((.9,.02,3.6),white),stripes,cast_shadow=0)
tail=G_[G_.index("s.n('Karts','Node3D')"):G_.index("s.save('levels/lab_track.tscn')")]; exec(tail)
s.nodes=[q_.replace('camera = NodePath("../RaceCamera")','track_name = "Camp Crumple"\ncamera = NodePath("../RaceCamera")') for q_ in s.nodes]
s.save('army/army_track.tscn')
# a barrel of fuel
s=Scene(); s.n('FuelBarrel','RigidBody3D',None,script=s.e('Script','res://army/fuel_barrel.gd'),collision_layer=32,collision_mask=63,mass=7.0); s.nodes[-1]=s.nodes[-1].replace('type="RigidBody3D"]','type="RigidBody3D" groups=["props"]]')
o=s.mat((.8,.14,.08),.1,.5); h=s.mat((.6,.1,.06),.2,.5); s.cyl('Body',.38,.38,1.0,(0,.5,0),s.r('ShaderMaterial',shader=s.e('Shader','res://breakroom/barrel.gdshader'),**{'shader_parameter/label':s.e('Texture2D','res://army/words/boom.png'),'shader_parameter/paint':'Color(0.8, 0.14, 0.08, 1)','shader_parameter/letters':'Color(1, 0.95, 0.8, 1)','shader_parameter/radius':.38,'shader_parameter/label_size':'Vector2(0.62, 0.235)'})); [s.cyl(f'Hoop{i}',.405,.405,.05,(0,y_,0),h) for i,y_ in enumerate((.04,.35,.65,.96))]; s.cyl('Lid',.34,.34,.02,(0,1.0,0),h)
s.n('Shape','CollisionShape3D',transform=T(0,.5,0),shape=s.r('CylinderShape3D',height=1.0,radius=.38)); sound(s,'Knock','grab',far=40); s.save('army/fuel_barrel.tscn')
