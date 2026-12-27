# Generates highway/highway_track.tscn. Run from the repo: python3 ../gen_highway.py "$PWD"
import os,sys,random,bisect
from math import *
here=os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0,here)
G_=open(here+'/gen.py').read(); exec(G_[G_.index('import os,sys'):G_.index('def steering')])
import highwayshape as ts
s=Scene(); sc=s.e('Script','res://highway/highway_track.gd'); rs=s.e('Script','res://levels/track_road.gd'); rc=s.e('Script','res://levels/race.gd'); pd=s.e('Script','res://dummies/player_input.gd'); cc=s.e('Script','res://levels/follow_camera.gd'); dm=s.e('PackedScene','res://dummies/dummy.tscn'); hd=s.e('PackedScene','res://levels/hud.tscn')
bp=s.e('PackedScene','res://levels/boost_pad.tscn'); ks=s.e('Script','res://karts/kart_stats.gd'); lil0=s.e('FontFile','res://menu/fonts/lilita_one.woff2')
G=[s.e('Resource',f'res://karts/stats/{f}.tres') for f in('office_chair','bathtub','shopping_trolley')]
s.n('HighwayTrack','Node3D',None,script=sc,garage=f'Array[{ks}]([{", ".join(G)}])')
specks=s.e('Texture2D','res://levels/noise.png'); shaders={}
def shader(name,**k):
    if name not in shaders: shaders[name]=s.e('Shader',f'res://{name}.gdshader')
    if name in('highway/sky','highway/road','highway/ground'): k['specks']=specks
    return s.r('ShaderMaterial',shader=shaders[name],**{'shader_parameter/'+a:b for a,b in k.items()})
def col(c): return 'Color(%s, 1)'%', '.join(map(str,c))
def glow(c): return s.r('StandardMaterial3D',shading_mode=0,albedo_color=col(c))
sky=s.r('Sky',sky_material=shader('highway/sky'),radiance_size=1,process_mode=1)
env=s.r('Environment',background_mode=2,sky=sky,ambient_light_source=2,ambient_light_color='Color(0.6, 0.58, 0.86, 1)',ambient_light_energy=0.78,tonemap_mode=2,tonemap_exposure=1.1,tonemap_white=4.0,glow_enabled='true',glow_intensity=0.7,glow_strength=1.0,glow_bloom=0.03,glow_hdr_threshold=1.0,adjustment_enabled='true',adjustment_contrast=1.05,adjustment_saturation=1.12,fog_enabled='true',fog_light_color='Color(0.42, 0.3, 0.5, 1)',fog_density=0.0013,fog_sky_affect=0.0)
s.n('Environment','WorldEnvironment',environment=env)
s.n('Lights','DirectionalLight3D',transform=T(0,20,0,rx=-27,ry=118),light_color='Color(1, 0.66, 0.44, 1)',light_energy=1.5,shadow_enabled='true',shadow_blur=1.2,shadow_normal_bias=3.0,shadow_bias=.06,directional_shadow_mode=1,directional_shadow_max_distance=90.0); fill(s,-70,.4,(.5,.56,1.0))
# paint
conc=s.mat((.36,.35,.36),0,.9); concd=s.mat((.2,.2,.22),0,.9); steel=s.mat((.42,.43,.46),.4,.5); dark=s.mat((.09,.09,.105),.1,.7); white=s.mat((.86,.85,.8),0,.6); red=s.mat((.62,.07,.05),0,.6); yellow=s.mat((.92,.62,.06),0,.6); green=s.mat((.02,.24,.14),0,.6); blue=s.mat((.06,.2,.42),0,.6); brick=s.mat((.42,.2,.15),0,.9); cream_=s.mat((.72,.66,.54),0,.9); hazard=shader('levels/hazard',stripe_length=2.0); teal=s.mat((.1,.42,.42),0,.6)
window=glow((1.35,1.0,.6)); lampw=glow((1.9,1.35,.75)); redl=glow((1.8,.16,.1)); pink=glow((1.8,.35,.9)); cyan=glow((.3,1.3,1.7)); amber=glow((1.7,.85,.12)); greenl=glow((.25,1.6,.5))
_bm={}; _bs={}; _c={}
def box_mesh(size,m):
    if (size,m) not in _bm: _bm[size,m]=s.r('BoxMesh',material=m,size=V(*size))
    return _bm[size,m]
def box_shape(size):
    if size not in _bs: _bs[size]=s.r('BoxShape3D',size=V(*size))
    return _bs[size]
def block(n,size,at,m,ry=0,rx=0,rz=0,parent='.',mesh=True,solid=True,**k):
    s.n(n,'StaticBody3D' if solid else 'Node3D',parent,transform=T(*at,ry=ry,rx=rx,rz=rz)); q=n if parent=='.' else parent+'/'+n
    if mesh: s.n('Mesh','MeshInstance3D',q,mesh=box_mesh(size,m),**k)
    if solid: s.n('Shape','CollisionShape3D',q,shape=box_shape(size))
def look(n,mesh,tr,parent,**k): s.n(n,'MeshInstance3D',parent,transform=tr,mesh=mesh,**k)
def plate(n,size,at,m,parent,ry=0,rx=0,rz=0,**k): look(n,box_mesh(size,m),T(*at,ry=ry,rx=rx,rz=rz),parent,**k)
def ballm(r,m,seg=16):
    if (r,m,seg) not in _c: _c[r,m,seg]=s.r('SphereMesh',material=m,radius=float(r),height=float(r*2),radial_segments=seg,rings=seg//2)
    return _c[r,m,seg]
def cylm(r1,r2,h,m,seg=14,**k):
    q=(r1,r2,h,m,seg,str(k))
    if q not in _c: _c[q]=s.r('CylinderMesh',material=m,top_radius=float(r1),bottom_radius=float(r2),height=float(h),radial_segments=seg,rings=1,**k)
    return _c[q]
def text(n,t,tr,size,par,c='Color(1, 1, 1, 1)',px=.02,out=0,**k): s.n(n,'Label3D',par,transform=tr,text=f'"{t}"',font=lil0,font_size=size,pixel_size=px,modulate=c,outline_size=out,double_sided='false',**k)
def many(n,mesh,places,parent='.',**k): # places: (x,y,z,scale,ry[,rx,rz])
    buf=[]
    for q in places:
        x,y,z,k_,ry=q[:5]; m=[float(v) for v in T(0,0,0,ry=ry,rx=q[5] if len(q)>5 else 0,rz=q[6] if len(q)>6 else 0)[12:-1].split(',')]; k_=k_ if isinstance(k_,tuple) else (k_,)*3
        buf+=[m[0]*k_[0],m[1]*k_[1],m[2]*k_[2],x,m[3]*k_[0],m[4]*k_[1],m[5]*k_[2],y,m[6]*k_[0],m[7]*k_[1],m[8]*k_[2],z]
    s.n(n,'MultiMeshInstance3D',parent,multimesh=s.r('MultiMesh',transform_format=1,instance_count=len(places),mesh=mesh,buffer='PackedFloat32Array(%s)'%', '.join(f'{v:.4g}' for v in buf)),**k)
def refs(nodetext,*names): s.nodes[-1]=s.nodes[-1].replace(']\n',' node_paths=PackedStringArray(%s)]\n'%', '.join(f'"{q}"' for q in names),1).rstrip()+'\n'+nodetext+'\n'
def group(n,at=(0,0,0),ry=0,parent='.',rx=0): s.n(n,'Node3D',parent,transform=T(*at,ry=ry,rx=rx)); return n if parent=='.' else parent+'/'+n
rnd=random.Random(12); GY=-.4; X0,X1,Z0,Z1=-306,306,-256,256; cream='Color(1, 0.94, 0.82, 1)'
# the ground, and walls nobody sees that nothing gets through
look('Grass',s.r('PlaneMesh',material=shader('highway/ground'),size='Vector2(1600, 1600)'),T(0,GY,0),'.',cast_shadow=0)
block('Floor',(X1-X0,2,Z1-Z0),(0,GY-1,0),None,mesh=False)
s.n('Edges','Node3D')
for n_,at,size in(('North',(0,29,Z0),(X1-X0,60,2)),('South',(0,29,Z1),(X1-X0,60,2)),('West',(X0,29,0),(2,60,Z1-Z0)),('East',(X1,29,0),(2,60,Z1-Z0))): block(n_,size,at,None,mesh=False,parent='Edges')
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
HWY,EDGE,WALL=10.0,12.5,13.0
under=min(range(1330,1430),key=lambda d:abs(on(d,0)[0][0]-on(1821,0)[0][0])); over=min(range(1790,1850),key=lambda d:abs(on(d,0)[0][2]-on(under,0)[0][2]))
JF,JT=over-11.5,over+11.0; TOLL=800.0
# where the wall is open: a gas station and a truck stop inside two of the corners
GAS=(176.0,276.0); STOP=(588.0,684.0)
print('length',LEN,'under',under,'over',over,'gap',JF,JT)
road=shader('highway/road'); shoulder=shader('highway/road',is_shoulder='true')
s.n('Road','Path3D',curve=cv,script=rs,half_width=HWY,sidewalk_width=EDGE-HWY,kerb_height=.06,wall_height=1.1,road_material=road,kerb_material=shoulder,sidewalk_material=shoulder,bank_material=shader('highway/ground'),wall_material=conc,underside_material=concd,led_material=glow((1.5,.7,.12)),jump_from=JF,jump_to=JT,ramp_height=2.7,left_openings='Array[Vector2]([%s])'%', '.join(f'Vector2({d-13:g}, {d+13:g})' for d in GAS+STOP))
def opened(d,sd): return sd<0 and any(abs(d-q_)<14.5 for q_ in GAS+STOP)
# everyone else
s.n('Traffic','Node3D',script=s.e('Script','res://highway/highway_traffic.gd'),words=s.e('Texture2D','res://highway/trailers.png')); refs('road = NodePath("../Road")','road')
# street lamps
posts=[];arms=[];heads=[];hoods=[]; i=0; s.n('Lamps','Node3D')
while (i+.5)*32<LEN-8:
    d=(i+.5)*32; sd=-1 if i%2==0 else 1; i+=1
    if opened(d,sd) or JF-20<d<JT+6 or abs(d-under)<16 or abs(d-TOLL)<14: continue
    p,r=on(d,sd*(WALL+.35)); y0=min(GY,p[1]-1.0) if p[1]<3 else p[1]-1.2; h=p[1]+9-y0; posts.append((p[0],y0+h/2,p[2],(1,h/10,1),0)); q_,_=on(d,sd*(WALL-1.3)); arms.append((q_[0],p[1]+8.95,q_[2],1,r)); q_,_=on(d,sd*(WALL-3.1)); hoods.append((q_[0],p[1]+8.98,q_[2],1,r)); heads.append((q_[0],p[1]+8.84,q_[2],1,r))
many('Posts',cylm(.09,.17,10,steel,8),posts,'Lamps',cast_shadow=0); many('Arms',box_mesh((3.5,.12,.12),steel),arms,'Lamps',cast_shadow=0); many('Hoods',box_mesh((1.3,.16,.46),dark),hoods,'Lamps',cast_shadow=0); many('Heads',box_mesh((1.15,.14,.34),lampw),heads,'Lamps',cast_shadow=0)
# signs over the road
s.n('Gantries','Node3D')
def gantry(g,d,boards):
    p,r=on(d,0); s.n(g,'Node3D','Gantries',transform=T(*p,ry=r)); g='Gantries/'+g
    for q_,sx in(('L',-13.6),('R',13.6)): y0=GY-p[1]-.2; h=9.2-y0; plate('Post'+q_,(.55,h,.55),(sx,y0+h/2,0),steel,g)
    for j,y in enumerate((8.0,9.0)): plate(f'Beam{j}',(27.6,.26,.26),(0,y,0),steel,g)
    many('Struts',box_mesh((.12,1.0,.12),steel),[(-12.6+j*2.8,8.5,0,1,0) for j in range(10)],g,cast_shadow=0)
    for j,(x,w,h,m,t_,size,c) in enumerate(boards):
        plate(f'Board{j}',(w,h,.18),(x,8.4,.3),m,g); plate(f'Rim{j}',(w+.24,h+.24,.12),(x,8.4,.25),white,g); text(f'Words{j}',t_,T(x,8.4,.42),size,g,c,px=.0125)
gantry('Start',0,((0,15,2.7,green,'RUSH HOUR',150,cream),))
gantry('Toll',TOLL-120,((-3.4,10,2.5,green,'TOLL PLAZA',110,cream),(6.6,5.2,2.5,yellow,'PAY HERE',72,'Color(0.08, 0.07, 0.06, 1)')))
gantry('Under',1262,((0,12,2.5,green,'DOWNTOWN',120,cream),))
gantry('Bridge',JF-96,((0,14,2.7,yellow,'BRIDGE OUT',150,'Color(0.08, 0.07, 0.06, 1)'),))
gantry('City',430,((-4,9,2.5,green,'AIRPORT',110,cream),(6,6.4,2.5,blue,'FOOD',100,cream)))
# red signs for whoever is coming the wrong way, which is us
s.n('WrongWay','Node3D')
for i,(d,sd) in enumerate(((62,-1),(62,1),(332,1),(505,-1),(905,1),(905,-1),(1160,1),(1486,1),(1935,1),(1935,-1))):
    p,r=on(d,sd*(WALL+.25),0); g=f'Sign{i}'; s.n(g,'Node3D','WrongWay',transform=T(*p,ry=r)); g='WrongWay/'+g; plate('Post',(.16,4.6,.16),(0,1.8,0),steel,g); plate('Rim',(3.5,2.1,.08),(0,3.7,.1),white,g); plate('Board',(3.3,1.9,.08),(0,3.7,.13),red,g); text('Words','WRONG\\nWAY',T(0,3.7,.19),70,g,cream,px=.0115)
# arrows in the sharpest bends
s.n('Arrows','Node3D'); ab=0; d=60
while d<LEN-30:
    b=bend(d)
    if abs(b)>26 and all(abs(bend(d+e))<=abs(b)+.01 for e in range(-24,25,3)):
        for e in(-16,0,16):
            side=(1 if b>0 else -1)*(WALL-.2); p,r=on(d+e,side,2.1)
            if opened(d+e,side): continue
            q_=f'Board{ab}'; ab+=1; s.n(q_,'Node3D','Arrows',transform=T(*p,ry=r+(1 if b>0 else -1)*-38)); q_='Arrows/'+q_; plate('Back',(3.4,1.4,.14),(0,0,0),dark,q_); text('Text','<<<' if b>0 else '>>>',T(0,.05,.1),110,q_,'Color(1.3, 0.9, 0.15, 1)'); [plate(f'Leg{j}',(.14,1.6,.12),(x_,-1.2,-.05),steel,q_) for j,x_ in enumerate((-1.2,1.2))]
        d+=40
    d+=3
# the toll plaza. Its arms run across the lanes, between booths on the lines
p,r=on(TOLL,0); g='Toll'; s.n(g,'Node3D',transform=T(*p,ry=r),script=s.e('Script','res://highway/toll_gates.gd'),along=TOLL,sides='PackedFloat32Array(-8, -4, 0, 4, 8)'); refs('road = NodePath("../Road")','road')
bump=s.r('PhysicsMaterial',friction=.1)
for i,x in enumerate((-6,-2,2,6)):
    b=f'Booth{i}'; s.n(b,'StaticBody3D',g,transform=T(x,0,0),physics_material_override=bump); q_=f'{g}/{b}'
    s.n('Shape','CollisionShape3D',q_,transform=T(0,1.5,0),shape=box_shape((.9,3.0,2.6))); s.n('Nose','CollisionShape3D',q_,transform=T(0,.45,0),shape=s.r('ConvexPolygonShape3D',points='PackedVector3Array(-0.45, -0.5, 4.2, 0.45, -0.5, 4.2, -0.45, -0.5, -4.2, 0.45, -0.5, -4.2, -0.45, 0.35, 1.6, 0.45, 0.35, 1.6, -0.45, 0.35, -1.6, 0.45, 0.35, -1.6, 0, -0.5, 5.2, 0, -0.5, -5.2)'))
    plate('Body',(.9,1.25,2.6),(0,.62,0),teal if i%2 else red,q_); plate('Glass',(.84,.95,2.5),(0,1.72,0),window,q_); [plate(f'Post{j}',(.12,1.0,.12),(a*.4,1.72,c*1.24),white,q_) for j,(a,c) in enumerate(((-1,-1),(1,-1),(-1,1),(1,1)))]; plate('Roof',(1.15,.22,3.0),(0,2.3,0),white,q_); plate('Light',(.5,.5,.1),(0,2.75,1.2),greenl if i==3 else redl,q_); plate('LightBack',(.6,.6,.1),(0,2.75,1.13),dark,q_); plate('LightLeg',(.1,.3,.1),(0,2.45,1.13),dark,q_)
    for j,e in enumerate((-1,1)): plate(f'Cushion{j}',(.86,.8,2.0),(0,.4,e*2.4),hazard,q_); look(f'Tip{j}',cylm(.43,.43,.8,yellow,12),T(0,.4,e*3.4),q_)
s.n('Canopy','Node3D',g); q_=g+'/Canopy'; plate('Top',(29,.9,9),(0,9.4,0),white,q_); plate('Band',(29.2,.4,9.2),(0,9.4,0),teal,q_); [plate(f'Leg{j}',(.7,12,.7),(sx*13.8,3.6,z),conc,q_) for j,(sx,z) in enumerate(((-1,-3),(-1,3),(1,-3),(1,3)))]; text('Name','EXACT CHANGE ONLY',T(0,9.42,4.65),64,q_,cream,px=.0125)
for i,x in enumerate((-8,-4,0,4,8)): plate(f'Tube{i}',(.3,.12,7),(x,8.9,0),lampw,q_,cast_shadow=0)
s.n('Arms','Node3D',g)
for i,x in enumerate((-8,-4,0,4,8)):
    q_=f'Arm{i}'; s.n(q_,'Node3D',g+'/Arms',transform=T(x-1.5,1.05,.4)); q_=f'{g}/Arms/{q_}'; look('Hinge',cylm(.13,.13,.24,dark,10),T(0,0,0,rx=90),q_)
    for j in range(5): plate(f'Bit{j}',(.58,.13,.07),(.32+j*.56,0,0),white if j%2 else red,q_)
    sound(s,'Snap','clang',q_,-6,60,7)
plate('EndPost',(.24,1.1,.3),(-9.62,.5,.4),dark,g)
NUIS=[(TOLL,x) for x in(-6,-2,2,6)]
s.n('Obstacles','Node3D',script=s.e('Script','res://highway/obstacles.gd'),spots='PackedVector3Array(%s)'%', '.join(f'{d:g}, {x:g}, 0.45' for d,x in NUIS)); refs('road = NodePath("../Road")','road')
# parked cars and trucks
pk=s.e('Script','res://highway/parked_vehicle.gd'); words=s.e('Texture2D','res://highway/trailers.png'); npk=0
def parked(kind,at,ry,c,row=0):
    global npk
    s.n(f'Parked{npk}','StaticBody3D','Parked',transform=T(*at,ry=ry),script=pk,kind=kind,paint=col(c),words_row=row,words=words); npk+=1
s.n('Parked','Node3D')
def inside(a,b,out=EDGE):
    (x0,y0,z0),_=on(a,-out); (x1,y1,z1),_=on(b,-out); L=hypot(x1-x0,z1-z0); yaw=atan2(-(x1-x0),-(z1-z0)); m=((x0+x1)/2,GY,(z0+z1)/2)
    # x to the right of the way through and z back along it, from the middle
    return m,yaw,L,lambda x,z,y=0:(m[0]+x*cos(yaw)+z*sin(yaw),m[1]+y,m[2]-x*sin(yaw)+z*cos(yaw))
asphalt=shader('highway/road',is_shoulder='true',lamps_apart=1000000.0)
# the gas station: straight through between the pumps
m,yaw,L,at=inside(*GAS); ry=degrees(yaw); print('gas station',m,'length',L)
g=group('GasStation',m,ry); plate('Yard',(30,.06,L-10),(-3,.03,0),conc,g); plate('Lane',(9,.03,L+4),(0,.055,0),asphalt,g,cast_shadow=0)
plate('Canopy',(21,1.0,17),(0,6.6,0),white,g); plate('CanopyBand',(21.2,.45,17.2),(0,6.6,0),red,g); text('Name','GAS',T(0,6.62,8.64),84,g,cream,px=.011); text('Name2','GAS',T(0,6.62,-8.64,ry=180),84,g,cream,px=.011)
for i,(x,z) in enumerate(((-3,-4),(3,-4),(-3,4),(3,4))): plate(f'Tube{i}',(1.6,.12,5),(x*1.4,6.06,z),lampw,g,cast_shadow=0)
for i,(x,z) in enumerate(((-6,-4),(-6,4),(6,-4),(6,4))):
    block(f'Post{i}',(.5,6.2,.5),(x,3.1,z),steel,parent=g); block(f'Island{i}',(1.2,.24,4.2),(x,.12,z),white,parent=g); block(f'Pump{i}',(.75,1.75,1.1),(x,1.1,z+1.25),red if i%2 else blue,parent=g); q_=f'{g}/Pump{i}'; [plate(f'Face{e}',(.04,.5,.8),(e*.39,.45,0),window,q_) for e in(-1,1)]; plate('Hat',(.85,.12,1.2),(0,.92,0),white,q_); [plate(f'Hose{e}',(.1,.9,.1),(e*.42,-.25,.4),dark,q_) for e in(-1,1)]
block('Shop',(9,4.4,20),(-15.5,2.2,0),cream_,parent=g); q_=g+'/Shop'; plate('Glass',(.2,2.3,15),(4.5,-.4,0),window,q_); [plate(f'Bar{j}',(.26,2.4,.16),(4.52,-.4,-7.5+j*2.5),dark,q_) for j in range(7)]; plate('Band',(9.3,.8,20.3),(0,1.7,0),red,q_); text('Name','SNACKS',T(4.72,1.7,0,ry=90),66,q_,cream,px=.0105); plate('Ice',(1.1,1.7,2.0),(5.1,-1.35,8.4),white,q_); text('IceName','ICE',T(5.67,-1.1,8.4,ry=90),50,q_,'Color(0.1, 0.35, 0.75, 1)',px=.011)
p=at(9.5,-15.5); g2=group('PriceSign',p,ry); block('Leg',(.6,9,.6),(0,4.5,0),steel,parent=g2); plate('Board',(4.4,4.6,.5),(0,8.6,0),dark,g2); [text(f'Price{e}','GAS\\n9.99',T(0,8.6,.27*e,ry=0 if e>0 else 180),104,g2,'Color(1.5, 0.85, 0.2, 1)',px=.0125) for e in(-1,1)]
parked(1,at(-7.4,4),ry,(.1,.4,.4)); parked(2,at(7.4,-4.4),ry+180,(.75,.7,.62)); parked(0,at(-9,-14),ry+70,(.5,.1,.08))
# the truck stop: parked trailers with a way between them, and a diner
m2,yaw2,L2,at2=inside(*STOP); ry2=degrees(yaw2); print('truck stop',m2,'length',L2)
g=group('TruckStop',m2,ry2); plate('Yard',(38,.06,L2-10),(-7,.03,0),conc,g); plate('Lane',(9,.03,L2+4),(0,.055,0),asphalt,g,cast_shadow=0)
parked(5,at2(-7.2,1),ry2+180,(.75,.72,.66),0); parked(5,at2(7.0,9),ry2,(.08,.2,.42),4); parked(6,at2(7.0,-10),ry2,(.55,.1,.07)); parked(5,at2(-11.4,3),ry2+180,(.5,.14,.08),1)
block('Diner',(8,4,21),(-20.5,2.3,-2),steel,parent=g); q_=g+'/Diner'; plate('Base',(8.4,1.0,21.4),(0,-1.75,0),red,q_); plate('Glass',(.2,1.5,18),(4.0,.25,0),window,q_); [plate(f'Bar{j}',(.26,1.6,.2),(4.02,.25,-9+j*3),steel,q_) for j in range(7)]; plate('Neon',(8.3,.14,21.3),(0,1.5,0),pink,q_); plate('Neon2',(8.3,.14,21.3),(0,1.9,0),cyan,q_); plate('Sign',(.4,2.2,9),(3.4,3.1,0),dark,q_); text('Name','DINER',T(3.63,3.1,0,ry=90),150,q_,'Color(1.7, 0.4, 0.95, 1)',px=.0115)
# the city, in the middle of the ring and all around it
flat=[(a[0],a[2]) for a in S[::3]]
def free(x,z,r_): return all(hypot(x-a,z-b)>r_+17 for a,b in flat) and hypot(x-m[0],z-m[2])>r_+30 and hypot(x-m2[0],z-m2[2])>r_+34
city=shader('highway/city'); towers=[]; roofs=[]; masts=[]; beacons=[]; s.n('City','StaticBody3D'); used=[]
def tower(x,z,w,d_,h,solid):
    towers.append((x,GY+h/2,z,(w,h,d_),0)); roofs.append((x+rnd.uniform(-.2,.2)*w,GY+h+1.2,z+rnd.uniform(-.2,.2)*d_,(w*rnd.uniform(.3,.5),2.4,d_*rnd.uniform(.3,.5)),0))
    if h>60: masts.append((x,GY+h+8,z,1,0)); beacons.append((x,GY+h+14.4,z,1,0))
    if solid: s.n(f'Shape{len(towers)}','CollisionShape3D','City',transform=T(x,GY+h/2,z),shape=box_shape((w,h,d_)))
for ix in range(9):
    for iz in range(9):
        x,z=-60+ix*33+rnd.uniform(-3,3),-150+iz*36+rnd.uniform(-3,3); w,d_=rnd.uniform(15,23),rnd.uniform(15,24)
        if free(x,z,hypot(w,d_)/2): k_=max(0,1-hypot(x-90,z-20)/170); tower(x,z,w,d_,rnd.uniform(10,22)+k_*rnd.uniform(18,75),True)
inner=len(towers)
for ring,(rad,step_) in enumerate(((395,7.5),(500,6),(600,5))):
    a=rnd.uniform(0,5)
    while a<360:
        t=radians(a); x,z=rad*1.12*cos(t)+rnd.uniform(-22,22),rad*sin(t)+rnd.uniform(-22,22); k_=.55+.45*sin(t*2+1.1+ring)
        if abs(x)>332 or abs(z)>286: tower(x,z,rnd.uniform(22,40),rnd.uniform(22,40),rnd.uniform(16,40)+k_*rnd.uniform(20,95+ring*30),False)
        a+=step_*rnd.uniform(.7,1.4)
unit=s.r('BoxMesh',material=city,size=V(1,1,1)); print('towers',inner,len(towers))
many('Near',unit,towers[:inner],'City'); many('Far',unit,towers[inner:],'City',cast_shadow=0); many('Roofs',box_mesh((1,1,1),concd),roofs,'City',cast_shadow=0); many('Masts',cylm(.12,.4,16,steel,6),masts,'City',cast_shadow=0); many('Beacons',ballm(.8,redl,8),beacons,'City',cast_shadow=0)
# trees along the outside, and wherever the city left room
bark=s.mat((.2,.13,.09),0,.95); leaf=s.mat((.075,.16,.07),0,.95); leaf2=s.mat((.12,.18,.06),0,.95); trunks=[];tops=[[],[]]; s.n('Trees','StaticBody3D')
taken=[(t_[0],t_[2],max(t_[3][0],t_[3][2])*.75) for t_ in towers[:inner]]
for i in range(1500):
    if len(trunks)>=150: break
    d=rnd.uniform(0,LEN); sd=rnd.choice((-1,1,1)); p,_=on(d,sd*rnd.uniform(20,40)); x,z=p[0],p[2]
    if abs(x)>X1-3 or abs(z)>Z1-3 or not free(x,z,1.5) or any(hypot(x-a,z-b)<c+2 for a,b,c in taken): continue
    taken.append((x,z,4)); k_=rnd.uniform(.8,1.4); trunks.append((x,GY+1.6*k_,z,k_,0)); j=i%2
    for a,b,c,e in((0,4.6,0,1.0),(1.1,3.9,.5,.72),(-1.0,4.1,-.7,.68)): tops[j].append((x+a*k_,GY+b*k_,z+c*k_,k_*e,rnd.uniform(0,90)))
    s.n(f'Trunk{i}','CollisionShape3D','Trees',transform=T(x,GY+2*k_,z),shape=s.r('CylinderShape3D',height=round(4*k_,2),radius=round(.4*k_,2)))
many('Trunks',cylm(.24,.36,3.4,bark,7),trunks,'Trees'); many('Leaves0',s.r('SphereMesh',material=leaf,radius=2.1,height=3.9,radial_segments=9,rings=5),tops[0],'Trees'); many('Leaves1',s.r('SphereMesh',material=leaf2,radius=2.1,height=3.9,radial_segments=9,rings=5),tops[1],'Trees')
# where the bridge used to be: bent rods, and stripes on the last pillars
s.n('BrokenBridge','Node3D')
for i,(d,e) in enumerate(((JF,1),(JT,-1))):
    lift=2.7 if e>0 else 0; p,r=on(d,0,lift); g=f'BrokenBridge/End{i}'; s.n(f'End{i}','Node3D','BrokenBridge',transform=T(*p,ry=r))
    many('Rods',cylm(.035,.035,1.9,s.mat((.35,.18,.1),.2,.8),5),[(-11.4+j*1.27+rnd.uniform(-.2,.2),-.28,-e*.7,1,rnd.uniform(-25,25),90+rnd.uniform(-26,14)*e,0) for j in range(19)],g,cast_shadow=0)
    h=p[1]-GY-lift-.9
    for q_,sx in(('L',-9),('R',9)): (x_,_y,z_),_=on(d-e*4.0,sx); block(f'Pier{i}{q_}',(2.2,h,2.2),(x_,GY+h/2,z_),conc,ry=r,parent='BrokenBridge')
# crates, pads and things to knock over
s.n('ItemCrates','Node3D'); ic=s.e('PackedScene','res://items/item_crate.tscn'); q=0
for d in(150,372,545,740,1010,1215,1440,1640,1880,2040):
    for sd in(-6,-2,2,6): p,_r=on(d,sd); s.n(f'Crate{q}',None,'ItemCrates',inst=ic,transform=T(*p)); q+=1
for f_ in(at,at2):
    for x in(-2,2): p=f_(x,-12); s.n(f'Crate{q}',None,'ItemCrates',inst=ic,transform=T(*p)); q+=1
s.n('BoostPads','Node3D')
for i,(d,sd) in enumerate(((104,-2),(104,2),(310,6),(395,-6),(470,2),(560,-2),(660,6),(725,-4),(725,4),(860,0),(930,-6),(1100,4),(1180,-4),(1300,2),(1390,-2),(1530,4),(1590,-4),(1700,2),(JF-27,-4),(JF-27,0),(JF-27,4),(1910,-4),(1985,4),(2085,0))): p,r=on(d,sd,.01); s.n(f'Pad{i}',None,'BoostPads',inst=bp,transform=Tt(*p,slope(d),r))
for i,(f_,r_) in enumerate(((at,ry),(at2,ry2))): s.n(f'YardPad{i}',None,'BoostPads',inst=bp,transform=T(*f_(0,16,.08),ry=r_))
s.n('Props','Node3D'); cone=s.e('PackedScene','res://levels/cone.tscn'); boxp=s.e('PackedScene','res://levels/cardboard_box.tscn'); k=0
def prop(w_,p,ry_=0):
    global k; s.n(f'Prop{k}',None,'Props',inst=w_,transform=T(*p,ry=ry_)); k+=1
for d,sd,m_ in((236,1,5),(420,1,5),(500,-1,5),(1060,1,6),(1240,1,5),(1500,1,6),(1960,1,5)):
    for i in range(m_): prop(cone,on(d+i*2.6,sd*11.2,.1)[0])
for d in(TOLL-24,TOLL+20):
    for x in(-6,-2,2,6): prop(cone,on(d,x,.03)[0])
for x,z in((-4.7,12),(4.6,13.2),(4.9,-13)): prop(boxp,at(x,z,.1),rnd.uniform(0,90))
for x,z in((-4.4,16),(-4.6,17.4),(4.4,-19),(3.8,20)): prop(boxp,at2(x,z,.1),rnd.uniform(0,90))
ws=s.e('Script','res://items/weapon_spot.gd'); s.n('Weapons','Node3D')
for q_,(k_,p) in enumerate(((21,at(-8.6,9,.5)),(19,at2(-4.2,-16,.5)),(18,on(520,11.2,.5)[0]),(19,on(1130,11.2,.5)[0]),(15,on(1745,-11.2,.5)[0]),(18,on(1935,-11.2,.5)[0]))): s.n(f'Spot{q_}','Marker3D','Weapons',transform=T(*p),script=ws,kind=k_,seconds=25.0)
# people who are only trying to get across
s.nodes.append('[node name="Crowd" type="Node3D" parent="." node_paths=PackedStringArray("road", "race")]\n'+f'script = {s.e("Script","res://people/crowd.gd")}\nroad = NodePath("../Road")\nrace = NodePath("../Race")\n')
WK=[s.e('PackedScene',f'res://people/{q_}.tscn') for q_ in('bystander','inspector','subject_zero')]; q=0; coats=((.85,.7,.5),(.55,.62,.7),(.8,.42,.3),(.62,.66,.45),(.9,.82,.66),(.6,.42,.5),(.75,.75,.72),(.45,.55,.5))
def person(kind,d,sd,c_=None):
    global q
    p,r=on(d,sd,.1); s.n(f'Person{q}',None,'Crowd',inst=WK[kind],transform=T(*p,ry=r+(90 if sd>0 else -90)),**({'paint':col(c_)} if c_ else {})); q+=1
stripe=box_mesh((1.1,.02,3.6),white); stripes=[]
for ci,(d,many_) in enumerate(((44,3),(352,3),(486,2),(1000,3),(1206,2),(1420,2),(1655,2),(2030,3))):
    for i in range(9): p,r=on(d,-8.8+i*2.2,.012); stripes.append((*p,1,r,slope(d,3)))
    for i in range(many_): person(0,d+(i-(many_-1)/2)*1.6,11.2*(-1)**i,coats[(ci*3+i)%8])
for d,sd in((TOLL+14,11.2),(240,-11.2),(1250,11.2)): person(1,d,sd)
person(2,1190,6); many('Boards',stripe,stripes,cast_shadow=0)
tail=G_[G_.index("s.n('Karts','Node3D')"):G_.index("s.save('levels/lab_track.tscn')")]; exec(tail)
s.nodes=[q_.replace('camera = NodePath("../RaceCamera")','track_name = "Rush Hour"\ncamera = NodePath("../RaceCamera")') for q_ in s.nodes]
s.n('Ads','Node3D')
for i,(d,sd,f) in enumerate(((318,-1,'brickwell'),(1130,1,'ohmy'),(1560,1,'dentissimo'))):
    p,r=on(d,sd*22); s.n(f'Ad{i}',None,'Ads',inst=s.e('PackedScene',f'res://ads/billboard_{f}.tscn'),transform=T(p[0],max(GY-.1,p[1]-2) if p[1]<3 else p[1]-2,p[2],ry=r-sd*14))
s.save('highway/highway_track.tscn')
if os.environ.get('BENDS'):
    for d_ in range(0,int(LEN),20): print(d_,'%+.0f'%bend(d_),'%.2f'%tan(slope(d_)*pi/180),'y%.1f'%on(d_,0)[0][1],end=' | ')
