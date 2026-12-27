# Generates west/west_track.tscn. Run from the repo: python3 ../gen_west.py "$PWD"
import os,sys,random,bisect
from math import *
here=os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0,here)
G_=open(here+'/gen.py').read(); exec(G_[G_.index('import os,sys'):G_.index('def steering')])
import westshape as ts
RAIL=ts.RAIL
s=Scene(); sc=s.e('Script','res://west/west_track.gd'); rs=s.e('Script','res://levels/track_road.gd'); rc=s.e('Script','res://levels/race.gd'); pd=s.e('Script','res://dummies/player_input.gd'); cc=s.e('Script','res://levels/follow_camera.gd'); dm=s.e('PackedScene','res://dummies/dummy.tscn'); hd=s.e('PackedScene','res://levels/hud.tscn')
bp=s.e('PackedScene','res://levels/boost_pad.tscn'); ks=s.e('Script','res://karts/kart_stats.gd'); lil0=s.e('FontFile','res://menu/fonts/lilita_one.woff2')
G=[s.e('Resource',f'res://karts/stats/{f}.tres') for f in('office_chair','bathtub','shopping_trolley')]
s.n('WestTrack','Node3D',None,script=sc,garage=f'Array[{ks}]([{", ".join(G)}])')
specks=s.e('Texture2D','res://levels/noise.png')
def shader(name,**k): return s.r('ShaderMaterial',shader=s.e('Shader',f'res://{name}.gdshader'),**{'shader_parameter/specks':specks},**{'shader_parameter/'+a:b for a,b in k.items()})
def col(c): return 'Color(%s, 1)'%', '.join(map(str,c))
def glow(c): return s.r('StandardMaterial3D',shading_mode=0,albedo_color=col(c))
sky=s.r('Sky',sky_material=shader('west/sky'),radiance_size=1,process_mode=1)
env=s.r('Environment',background_mode=2,sky=sky,ambient_light_source=2,ambient_light_color='Color(0.86, 0.72, 0.78, 1)',ambient_light_energy=0.6,tonemap_mode=2,tonemap_exposure=1.08,tonemap_white=4.0,glow_enabled='true',glow_intensity=0.6,glow_strength=1.0,glow_bloom=0.02,glow_hdr_threshold=1.05,adjustment_enabled='true',adjustment_contrast=1.06,adjustment_saturation=1.1,fog_enabled='true',fog_light_color='Color(0.96, 0.62, 0.42, 1)',fog_density=0.0015,fog_sky_affect=0.0)
s.n('Environment','WorldEnvironment',environment=env)
s.n('Lights','DirectionalLight3D',transform=T(0,20,0,rx=-30,ry=62),light_color='Color(1, 0.82, 0.6, 1)',light_energy=1.5,shadow_enabled='true',shadow_blur=1.3,shadow_normal_bias=3.0,shadow_bias=.06,directional_shadow_mode=1,directional_shadow_max_distance=90.0); fill(s,-120,.3,(.75,.7,1))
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
X0,X1,Z0,Z1=-308,308,-272,272; W,D=X1-X0,Z1-Z0; GY=-.4
block('Floor',(W,1,D),(0,GY-.5,0),shader('west/desert'))
# cliffs all round, and walls inside them that nothing gets through
rp=s.e('Script','res://west/rock_pile.gd')
def pile(n,pts,top,rough=2.0,lean=0.0,num=1,par='Cliffs',bottom=-.6): s.n(n,'StaticBody3D',par,script=rp,outline='PackedVector2Array(%s)'%', '.join(f'{v:g}' for p in pts for v in p),bottom=bottom,top=float(top),rough=float(rough),lean=float(lean),number=num,material=rock)
s.n('Cliffs','Node3D')
for i,(n,at,size) in enumerate((('North',(0,29,Z0),(W,60,2)),('South',(0,29,Z1),(W,60,2)),('West',(X0,29,0),(2,60,D)),('East',(X1,29,0),(2,60,D)))): block('Edge'+n,size,at,None,mesh=False)
rnd=random.Random(7)
def ridge(n,a,b,inward,num):
    m_=max(abs(b[0]-a[0]),abs(b[1]-a[1])); parts=round(m_/62); 
    for i in range(parts):
        t0,t1=i/parts-.004,(i+1)/parts+.004; f=lambda t:(a[0]+(b[0]-a[0])*t,a[1]+(b[1]-a[1])*t); p,q=f(t0),f(t1); w_=rnd.uniform(11,16)
        pile(f'{n}{i}',[p,q,(q[0]+inward[0]*w_,q[1]+inward[1]*w_),(p[0]+inward[0]*w_,p[1]+inward[1]*w_)],rnd.uniform(24,42),5,2.0,num+i)
ridge('N',(X0,Z0),(X1,Z0),(0,1),100); ridge('S',(X0,Z1),(X1,Z1),(0,-1),120); ridge('W',(X0,Z0),(X0,Z1),(1,0),140); ridge('E',(X1,Z0),(X1,Z1),(-1,0),160)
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
JF,JT=800.0,870.0; SA,SB=100,236
RX=[min(range(a,b),key=lambda d:abs(on(d,0)[0][2]-RAIL)) for a,b in((280,350),(2060,2150))]
print('length',LEN,'crossings',RX,[on(d,0) for d in RX],'lips',on(JF,0),on(JT,0))
s.n('Road','Path3D',curve=cv,script=rs,road_material=shader('west/dirt'),kerb_material=planks((.4,.25,.14),4.0),sidewalk_material=shader('golf/timber',wood=col((.58,.4,.25)),plank_length=2.0),bank_material=shader('west/desert'),wall_material=planks((.5,.31,.18),4.0),underside_material=beam,led_material=glow((1.35,.95,.45)),jump_from=JF,jump_to=JT,ramp_height=0.0,openings='Array[Vector2]([%s])'%', '.join(f'Vector2({d-4.5}, {d+4.5})' for d in RX),left_openings=f'Array[Vector2]([Vector2({SA-9}, {SA+9}), Vector2({SB-9}, {SB+9})])')
rcf=s.e('Script','res://west/road_cliff.gd')
low=lambda d:on(d,0)[0][1]>1.4
up0=next(d for d in range(360,600) if low(d)); dn1=next(d for d in range(1500,1200,-1) if low(d))
s.n('Climbs','Node3D')
for i,(a,b) in enumerate(((up0,JF-.3),(JT+.3,dn1))): s.n(f'Climb{i}','StaticBody3D','Climbs',script=rcf,**{'from':float(a),'to':float(b)},number=i+5,material=rock); refs('road = NodePath("../../Road")','road')
(lx,ly,lz),_=on(JF,0); (fx,fy,fz),_=on(JT,0)
pile('MesaNear',[(lx+.4,-262),(lx+.4,-206),(lx+22,-200),(140,-206),(152,-214),(154,-250),(140,-264)],21.3,2.4,-3.0,21)
pile('MesaFar',[(fx-.4,-262),(fx-.4,-207),(fx-26,-201),(-70,-206),(-84,-214),(-88,-262)],21.3,2.4,-3.0,22)
pile('Spire0',[(96,-264),(100,-244),(128,-243),(134,-264)],46,3,5,23); pile('Spire1',[(-20,-264),(-24,-245),(-60,-243),(-66,-264)],52,3,6,24); pile('Spire2',[(-24,-190),(-34,-178),(-20,-168),(-8,-176),(-10,-188)],33,2,3,25)
# the river
RCX,RCZ,RL,RW=(lx+fx)/2,-222.0,96.0,lx-fx+6
s.n('River','Area3D',transform=T(RCX,.1,RCZ),collision_layer=0,collision_mask=14,script=s.e('Script','res://levels/bounce_net.gd'),is_wet='true'); refs('road = NodePath("../Road")','road')
s.n('Shape','CollisionShape3D','River',transform=T(0,.2,0),shape=box_shape((RW,1.6,RL)))
s.n('Net','MeshInstance3D','River',mesh=s.r('PlaneMesh',material=shader('west/river'),size=f'Vector2({RW+2:g}, {RL+2:g})',subdivide_width=30,subdivide_depth=36),cast_shadow=0); sound(s,'Sound','splash','River',far=140,size=24)
rock_mesh=[ballm(1,rock,m_) for m_ in(7,8,9)]; rocks=[[],[],[]]; s.n('Stones','StaticBody3D'); nr=0
def stone(x,z,sz,solid=True,y=GY):
    global nr
    rocks[nr%3].append((x,y+sz*.15,z,sz,rnd.uniform(0,360),rnd.uniform(-20,20),rnd.uniform(-20,20))); nr+=1
    if solid: s.n(f'Stone{nr}','CollisionShape3D','Stones',transform=T(x,y+sz*.15,z),shape=s.r('SphereShape3D',radius=round(sz*.93,2)))
for i in range(26):
    t=i/25; x=RCX-RW/2+RW*t; stone(x,RCZ+RL/2+rnd.uniform(-1,2),rnd.uniform(1.8,3.6))
for i in range(12): stone(lx+rnd.uniform(0,3),-206+i*2.7,rnd.uniform(1.6,3)); stone(fx-rnd.uniform(0,3),-206+i*2.7,rnd.uniform(1.6,3))
# the bridge
fire=s.r('StandardMaterial3D',shading_mode=0,albedo_color='Color(1.7, 0.62, 0.12, 1)')
s.n('Bridge','Node3D',script=s.e('Script','res://west/giant_bridge.gd'),wood=wood,old_wood=beam,red=tntred,fire=fire); refs('road = NodePath("../Road")\nsign_title = NodePath("../Gantries/Bridge/Title")','road','sign_title')
puff(s,'Spark','Bridge',(1,.85,.3),40,.5,.22,2,6,60,(0,-9,0)); puff(s,'Smoke','Bridge',(.36,.3,.27),60,3.2,5.5,3,14,70,(0,1.5,0),one_shot='true',explosiveness=.9,emission_shape=3,emission_box_extents=V(9,3,34)); s.nodes[-1]=s.nodes[-1].rstrip()+'\nposition = Vector3(0, 0, -35)\n'
sound(s,'Hiss','fuse','Bridge',2,300,60); sound(s,'Kaboom','kaboom','Bridge',8,900,220); s.nodes[-1]=s.nodes[-1].rstrip()+'\nposition = Vector3(0, 0, -35)\n'
s.n('Word','Label3D','Bridge',visible='false',text='"KABOOM!"',font=lil0,font_size=260,pixel_size=.055,modulate='Color(1, 0.8, 0.15, 1)',outline_modulate='Color(0.35, 0.05, 0.02, 1)',outline_size=50,billboard=1,no_depth_test='true')
# the railway
s.n('Railway','Node3D'); iron=s.mat((.3,.27,.26),.6,.45); block('Bed',(582,.8,4.6),(0,-.02,RAIL),shader('west/desert'),parent='Railway'); many('Sleepers',box_mesh((.5,.16,3.4),beam),[(-289+i*1.5,.44,RAIL,1,0) for i in range(386)],'Railway')
for i,z in enumerate((-.85,.85)): plate(f'Rail{i}',(582,.16,.14),(0,.55,RAIL+z),iron,'Railway',cast_shadow=0)
for i,sx in enumerate((-1,1)):
    g=f'Tunnel{i}'; s.n(g,'Node3D','Railway',transform=T(sx*291,.4,RAIL,ry=-90*sx)); g='Railway/'+g; plate('Dark',(5.6,6.6,.3),(0,3.3,.2),dark,g); plate('Fill',(16,14,14),(0,6.6,-7.2),rock,g)
    for q,x in(('L',-3.3),('R',3.3)): plate('Post'+q,(1,7.4,1.4),(x,3.6,.5),beam,g)
    plate('Lintel',(8.6,1.1,1.6),(0,7.3,.5),beam,g); text('Name','BOOMTOWN RAILWAY',T(0,7.35,1.35),40,g,'Color(1, 0.9, 0.7, 1)',out=10)
yel=s.mat((.95,.75,.1),0,.6); blk=s.mat((.05,.05,.06),0,.5); wht=s.mat((.93,.92,.88),0,.7); redon=glow((3,.25,.15)); redoff=s.mat((.25,.03,.02),0,.4)
for i,d in enumerate(RX):
    (x,y,z),r=on(d,0); g=f'Crossing{i}'; s.n(g,'Node3D','Railway',transform=T(x,y,RAIL)); g='Railway/'+g; sound(s,'Bell','bell',g,0,90,12)
    for j,(e,sd) in enumerate(((-7,9.3),(-7,-9.3),(7,9.3),(7,-9.3))):
        (a,b,c),r_=on(d+e,sd); q=f'Post{j}'; s.n(q,'Node3D',g,transform=T(a-x,b-y,c-RAIL,ry=r_)); q=g+'/'+q; look('Pole',cylm(.1,.1,4.4,wht,8),T(0,2.2,0),q); fz_=.16
        plate('CrossA',(2.4,.34,.07),(0,4.0,fz_),wht,q,rz=40); plate('CrossB',(2.4,.34,.07),(0,4.0,fz_+.06),wht,q,rz=-40); plate('Bar',(1.5,.12,.12),(0,2.9,.05),blk,q)
        for m_,xx in enumerate((-.55,.55)): look(f'Lamp{m_}',cylm(.3,.3,.12,redoff,14),T(xx,2.9,.16,rx=90),q); look(f'On{m_}',cylm(.31,.31,.14,redon,14),T(xx,2.9,.17,rx=90),q,visible='false')
# the train, its front at x = 0 and the rest behind
s.n('Train','Node3D',transform=T(0,.6,RAIL),script=s.e('Script','res://west/train.gd'),reach=291.0); refs('crossings = [NodePath("../Railway/Crossing0"), NodePath("../Railway/Crossing1")]','crossings')
s.n('Cars','Node3D','Train'); sound(s,'Whistle','whistle_stop','Train',4,320,50); sound(s,'Chug','chug','Train',2,130,16); s.nodes[-1]=s.nodes[-1].rstrip()+'\nautoplay = true\n'
puff(s,'Smoke','Train',(.8,.76,.72),46,2.4,2.0,3,6,12,(0,1.2,0)); s.nodes[-1]=s.nodes[-1].replace('emitting = false','emitting = true').rstrip()+'\nposition = Vector3(-3.1, 5.2, 0)\n'
boiler=s.mat((.12,.13,.15),.4,.4); brass=s.mat((.85,.62,.2),.8,.3); wheelr=s.mat((.6,.08,.06),.2,.5); wh1=cylm(.85,.85,.2,wheelr,16); wh2=cylm(.45,.45,.2,wheelr,12)
g='Train/Cars/Engine'; s.n('Engine','Node3D','Train/Cars',transform=T(-6,0,0))
look('Boiler',cylm(1.15,1.15,7,boiler,20),T(1.2,2.3,0,rz=90),g); look('Face',cylm(1.0,1.0,.12,brass,20),T(4.75,2.3,0,rz=90),g); look('Stack',cylm(.75,.35,1.7,boiler,14),T(2.9,4.1,0),g); look('Dome',ballm(.55,brass),T(.8,3.4,0),g); look('Dome2',ballm(.45,brass),T(-.8,3.4,0),g); look('Lamp',cylm(.4,.4,.5,glow((2.4,2,1.2)),14),T(4.9,3.6,0,rz=90),g)
for j in range(3): look(f'Band{j}',cylm(1.18,1.18,.12,brass,20),T(-1+j*2.1,2.3,0,rz=90),g)
plate('Frame',(11,.5,2.0),(0,.95,0),wheelr,g); plate('Cab',(2.8,3.0,2.9),(-4,2.8,0),wheelr,g); plate('CabRoof',(3.5,.2,3.5),(-4,4.4,0),boiler,g); plate('CabWindow',(1.4,1.0,2.95),(-3.9,3.4,0),lamp,g)
for j in range(5): a=-1.1+j*.55; plate(f'Cow{j}',(1.6,.14,.14),(5.7,.65,a),brass,g,rz=-28,ry=-a*22)
text('Number','NO. 13',T(-4,1.95,1.47),50,g,'Color(1, 0.85, 0.4, 1)'); text('Number2','NO. 13',T(-4,1.95,-1.47,ry=180),50,g,'Color(1, 0.85, 0.4, 1)')
many('Wheels',wh1,[(x,.85,z,1,0,90) for x in(2.4,.5,-1.4,-3.3) for z in(-1.1,1.1)],g); many('SmallWheels',wh2,[(x,.45,z,1,0,90) for x in(4.6,3.7) for z in(-1.1,1.1)],g)
for i,(l,c,t_) in enumerate(((7,boiler,''),(12,planks((.6,.4,.22)),'LIVE CHICKENS'),(12,planks((.45,.17,.1)),'TNT. DO NOT SHAKE'),(12,planks((.35,.42,.36)),'CRASH TEST CO.'),(9,wheelr,'THE END'))):
    x=(-15.6,-26,-39,-52,-63.4+.4)[i]; n_=f'Car{i}'; s.n(n_,'Node3D','Train/Cars',transform=T(x,0,0)); q='Train/Cars/'+n_; h=1.9 if i==0 else 3.0
    plate('Floor',(l,.35,2.6),(0,1.05,0),blk,q); plate('Box',(l-.4,h,2.7),(0,1.2+h/2,0),c,q); many('Wheels',wh2,[(x_,.45,z,1,0,90) for x_ in(-l/2+1,-l/2+2.1,l/2-1,l/2-2.1) for z in(-1.1,1.1)],q)
    if i==0: look('Coal',ballm(1.2,blk,8),'Transform3D(2.2, 0, 0, 0, 0.5, 0, 0, 0, 1, 0, 3.0, 0)',q)
    else: plate('Roof',(l,.2,3.1),(0,4.3,0),blk,q); [text(f'Text{e}',t_,T(0,2.7,1.38*e,ry=0 if e>0 else 180),90,q,'Color(1, 0.92, 0.75, 1)',px=.012 if i<4 else .02) for e in(1,-1)]
s.nodes=[q.replace('length = 64','length = 64') for q in s.nodes]
# town
glass=glow((1.35,.95,.45)); s.n('Town','Node3D'); nb=0; awn=[s.mat(c,0,.9) for c in((.55,.12,.1),(.18,.32,.28),(.75,.55,.22),(.24,.26,.42))]
def shop(d,side,w,h,name,c,tall=2.2):
    global nb
    (x,y,z),r=on(d,side*16.4); g=f'Shop{nb}'; s.n(g,'Node3D','Town',transform=T(x,GY,z,ry=r-90*side)); g='Town/'+g; m=planks(c); dp=11
    block('Hall',(w,h,dp),(0,h/2,-dp/2),m,parent=g); plate('Front',(w+.7,h+tall,.4),(0,(h+tall)/2,.1),m,g); plate('Cornice',(w+1.4,.4,1.0),(0,h+tall,.2),beam,g); plate('Board',(w-1.2,1.9,.2),(0,h+tall-1.6,.42),beam,g)
    text('Name',name,T(0,h+tall-1.6,.54),100 if len(name)<13 else 76,g,'Color(1, 0.88, 0.6, 1)',px=min(.0125,(w-1.8)/(len(name)*(56 if len(name)<13 else 42))))
    a_=awn[nb%4]; plate('Awning',(w+.4,.18,2.3),(0,3.5,1.2),a_,g,rx=9); plate('Deck',(w+.4,.5,2.2),(0,.25,1.2),pale,g)
    for j in range(3): plate(f'Pole{j}',(.2,3.3,.2),((j-1)*(w/2-.3),1.8,2.1),beam,g)
    plate('Door',(1.7,2.7,.14),(0,1.85,.36),dark if nb%3 else redwood,g)
    for j,x_ in enumerate((-w/3,w/3)): plate(f'Window{j}',(1.9,1.5,.12),(x_,2.2,.36),glass,g); plate(f'Sill{j}',(2.2,.18,.3),(x_,1.4,.4),beam,g); 
    if h>6.5:
        for j,x_ in enumerate((-w/3,0,w/3)): plate(f'Up{j}',(1.4,1.5,.12),(x_,5.2,.36),glass if (nb+j)%3 else dark,g)
    nb+=1
for q in((2338,1,14,5.4,'BLACKSMITH',(.45,.36,.3)),(2356,1,14,7.6,'HOTEL',(.7,.55,.42)),(2374,1,12,5.4,'BARBER',(.75,.7,.58)),(2391,1,13,6.8,'BANK',(.62,.62,.55)),(2408,1,13,5.2,'SHERIFF',(.55,.42,.28)),(2426,1,14,7.4,'GENERAL STORE',(.72,.45,.25)),(2444,1,12,5.6,'UNDERTAKER',(.3,.28,.3)),(2461,1,13,6.9,'TNT & SONS',(.62,.2,.13)),(9,1,13,5.4,'HATS',(.7,.6,.35)),(27,1,13,7.4,'OPERA HOUSE',(.5,.2,.28)),(45,1,12,5.2,'DENTIST',(.72,.72,.66)),(63,1,14,6.8,'POST OFFICE',(.4,.45,.5)),(82,1,13,5.4,'WHEELS',(.6,.42,.25)),(101,1,13,7.0,'NEWSPAPER',(.68,.6,.5)),
    (2346,-1,14,7.2,'STABLES',(.58,.24,.15)),(2364,-1,13,5.2,'CHICKENS',(.78,.62,.35)),(2382,-1,13,7.2,'JAIL',(.5,.48,.46)),(2399,-1,12,5.4,'TAILOR',(.42,.32,.45)),(2417,-1,14,7.4,'BOARDING HOUSE',(.7,.5,.35)),(2435,-1,13,5.4,'LAND OFFICE',(.45,.5,.36)),(2453,-1,14,6.8,'GOLD ASSAYER',(.8,.62,.25)),(2,-1,13,5.2,'DOC',(.8,.78,.7)),(20,-1,13,7.2,'TELEGRAPH',(.5,.36,.26)),(38,-1,12,5.4,'BAKERY',(.76,.56,.38)),(55,-1,13,6.8,'MAYOR',(.6,.6,.62)),
    (252,1,14,7.2,'SCHOOL',(.72,.2,.14)),(271,1,13,5.4,'LAWYER',(.42,.34,.3)),(290,1,14,6.6,'FREIGHT',(.6,.45,.28)),(278,-1,14,5.6,'BOOMTOWN STATION',(.68,.5,.3))): shop(*q)
# a corner church and water tower
(x,y,z),r=on(168,30); s.n('Church','Node3D','Town',transform=T(x,GY,z,ry=r-90)); g='Town/Church'; white=planks((.86,.84,.78)); block('Hall',(12,8,18),(0,4,-9),white,parent=g); look('Roof',s.r('PrismMesh',material=beam,size=V(13.4,5,19.4)),T(0,10.5,-9),g); block('Tower',(5,15,5),(0,7.5,1.5),white,parent=g); look('Spire',cylm(.05,3.7,8,beam,4),T(0,19,1.5,ry=45),g); plate('Door',(2.2,3.6,.2),(0,1.8,4.05),redwood,g); look('Bell',ballm(.9,brass,12),T(0,12.6,3.6),g)
def wrap(n,file,r1,r2,h,wide,at,par,c='Color(0.95, 0.93, 0.84, 1)',turn=0.0,both=False,scene=None):
    # words that follow something round and upright: a slightly bigger copy of it that only shows the letters
    from PIL import Image
    q_=scene or s; im=Image.open(file+'.png'); m=q_.r('ShaderMaterial',shader=q_.e('Shader','res://looks/wrapped_words.gdshader'),**{'shader_parameter/words':q_.e('Texture2D',f'res://{file}.png'),'shader_parameter/paint':c,'shader_parameter/radius':(r1+r2)/2,'shader_parameter/size':f'Vector2({wide}, {wide*im.height/im.width:.4f})','shader_parameter/turn':float(turn),'shader_parameter/is_on_both_sides':'true' if both else 'false'})
    q_.n(n,'MeshInstance3D',par,transform=at,cast_shadow=0,mesh=q_.r('CylinderMesh',material=m,top_radius=float(r1),bottom_radius=float(r2),height=float(h),radial_segments=28,rings=1,cap_top='false',cap_bottom='false'))
s.n('Tank','Node3D','Town',transform=T(120,GY,58)); g='Town/Tank'; look('Tub',cylm(4.2,4.2,5.5,wood,18),T(0,10.5,0),g); look('Lid',cylm(.2,4.8,2.4,beam,18),T(0,14.4,0),g); [look(f'Hoop{j}',cylm(4.28,4.28,.2,iron,18),T(0,8.6+j*1.8,0),g) for j in range(3)]; [plate(f'Leg{j}',(.6,8,.6),(2.6*(j%2*2-1),3.9,2.6*(j//2*2-1)),beam,g) for j in range(4)]; block('Body',(6,16,6),(0,8,0),None,parent=g,mesh=False); wrap('Text','west/oil_only',4.23,4.23,1.7,6.8,T(0,11.3,0),g,'Color(1, 0.9, 0.7, 1)')
# the saloon: straight across the corner
(ax,ay,az),_=on(SA,-9.5); (bx_,by,bz),_=on(SB,-9.5); SL=hypot(bx_-ax,bz-az); mx,mz=(ax+bx_)/2,(az+bz)/2; sr=atan2(-(bx_-ax),-(bz-az))*180/pi; HL=22.0; print('saloon path',SL,'at',mx,mz,'nearest road',min(hypot(p[0]-mx,p[2]-mz) for p in S))
s.n('Saloon','Node3D',transform=T(mx,ay,mz,ry=sr),script=s.e('Script','res://west/saloon.gd')); g='Saloon'; floor_=planks((.5,.3,.17),4.0); wall_=planks((.6,.28,.16)); inner=planks((.42,.24,.13))
block('Path',(11,.9,SL+9),(0,-.48,0),floor_,parent=g)
for q,sx in(('L',-1),('R',1)):
    block('Wall'+q,(.6,6.6,2*HL),(sx*8.3,3.0,0),wall_,parent=g)
    block('Floor'+q,(3.2,.9,2*HL),(sx*6.7,-.48,0),floor_,parent=g)
    for e,z in(('A',(HL+SL/2-5)/2),('B',-(HL+SL/2-5)/2)): block(f'Rail{q}{e}',(.4,1.6,SL/2-5-HL-3),(sx*5.7,.5,z),beam,parent=g)
block('Ceiling',(17.26,.5,2*HL+.06),(0,6.4,0),inner,parent=g); look('Roof',s.r('PrismMesh',material=beam,size=V(18.4,4,2*HL-1)),T(0,8.6,0),g)
for e,n_ in((1,'Front'),(-1,'Back')):
    for q,sx in(('L',-1),('R',1)): block(f'{n_}Wall{q}',(4.6,8.4,.6),(sx*6.4,3.7,e*HL),wall_,parent=g)
    block(n_+'Top',(17.6,7.0,.7),(0,8.4,e*HL),wall_,parent=g); plate(n_+'Sign',(13.6,3.0,.3),(0,9.0,e*(HL+.5)),beam,g); plate(n_+'Cap',(18.6,.6,1.4),(0,12.1,e*HL),beam,g)
    text(n_+'Name','OIL ON TAP',T(0,9.0,e*(HL+.68),ry=0 if e>0 else 180),200,g,'Color(1.2, 0.95, 0.5, 1)',px=.0115,out=24)
    s.n(n_,'Node3D',g,transform=T(0,.95,e*(HL+.1)))
    for q,sx in(('Left',-1),('Right',1)):
        s.n(q,'Node3D',f'{g}/{n_}',transform=T(sx*4.0,0,0)); h_=f'{g}/{n_}/{q}'; plate('Leaf',(3.7,2.0,.14),(-sx*1.95,.9,0),redwood,h_); plate('RimA',(3.8,.2,.22),(-sx*1.95,1.9,0),beam,h_); plate('RimB',(3.8,.2,.22),(-sx*1.95,-.1,0),beam,h_); [plate(f'Slat{j}',(3.2,.1,.2),(-sx*1.95,.35+j*.36,0),beam,h_) for j in range(4)]
for j in range(12):
    for q,sx in(('L',-1),('R',1)):
        if j<9 or q=='L': pass
s.n('Inside','Area3D',g,collision_layer=0,collision_mask=2,transform=T(0,1.5,0)); s.n('Shape','CollisionShape3D',g+'/Inside',shape=box_shape((15,3,6)))
block('Bar',(1.3,1.4,20),(-6.6,.67,-3),beam,parent=g); plate('BarTop',(1.7,.12,20.4),(-6.6,1.42,-3),pale,g); plate('Mirror',(.1,2.0,14),(-7.95,3.4,-3),s.mat((.6,.65,.7),.9,.12),g); 
bot=[s.mat(c,0,.25) for c in((.12,.4,.2),(.5,.28,.06),(.6,.1,.08),(.85,.65,.15))]
for j,m_ in enumerate(bot): many(f'Bottles{j}',cylm(.07,.13,.5,m_,8),[(-7.75 if k%2 else -6.5,(2.3 if k%2 else 1.7),6.4-(j*4+k)*.62+rnd.uniform(-.1,.1),1,0) for k in range(7)],g)
plate('Shelf',(.5,.08,19),(-7.75,2.02,-3),pale,g); block('Piano',(1.4,2.6,3.4),(7.1,1.3,-15),beam,parent=g); plate('Keys',(.8,.12,3.0),(6.2,1.35,-15),wht,g)
felt_=s.mat((.12,.33,.2),0,.95); paper=s.mat((.86,.76,.55),0,.95); card_=s.mat((.95,.94,.9),0,.6); stool=cylm(.32,.28,.55,redwood,10)
for j,(x_,z) in enumerate(((6.4,16),(6.4,6.5),(6.4,-2),(6.2,-9.5))):
    q=f'Table{j}'; s.n(q,'StaticBody3D',g,transform=T(x_,-.03,z,ry=j*31)); s.n('Shape','CollisionShape3D',g+'/'+q,transform=T(0,.45,0),shape=s.r('CylinderShape3D',height=.9,radius=.95)); q=g+'/'+q
    look('Top',cylm(1,1,.1,beam,18),T(0,.9,0),q); look('Felt',cylm(.86,.86,.02,felt_,18),T(0,.96,0),q); look('Leg',cylm(.12,.3,.85,beam,10),T(0,.43,0),q)
    many('Cards',box_mesh((.12,.01,.17),card_),[(.5*cos(a),.98,.5*sin(a),1,a*70) for a in(0,.3,1.7,2,3.2,3.5,4.8,5.1)],q); look('Mug',cylm(.09,.08,.2,brass,10),T(.2,1.06,-.15),q)
many('Stools',stool,[(6.4+1.25*cos(a),.25,z+1.25*sin(a),1,0) for z in(16,6.5,-2) for a in(2.6,4.2,1.1)]+[(-5.3,.25,5-k*2.2,1,0) for k in range(8)],g)
for j,(z,t_,u_) in enumerate(((12.5,'WANTED','GRANDMA'),(3,'WANTED','ONE CHICKEN'),(-6,'LOST','LEFT ARM'),(-12,'WANTED','DRIVERS'))):
    q=f'Wanted{j}'; s.n(q,'Node3D',g,transform=T(7.96,3.0,z,ry=-90)); q=g+'/'+q; plate('Paper',(1.9,2.5,.05),(0,0,0),paper,q,rz=(-1)**j*3); text('Title',t_,T(0,.75,.05,rz=(-1)**j*3),80,q,'Color(0.2, 0.09, 0.04, 1)',px=.0055); text('Text',u_,T(0,-.25,.05,rz=(-1)**j*3),46,q,'Color(0.2, 0.09, 0.04, 1)',px=.0058)
for j,z in enumerate((-13,0,13)):
    s.n(f'Ring{j}','Node3D',g,transform=T(0,5.3,z)); plate('Rope',(.07,1.0,.07),(0,.45,0),beam,f'{g}/Ring{j}'); plate('BarA',(3.0,.08,.1),(0,0,0),beam,f'{g}/Ring{j}'); plate('BarB',(.1,.08,3.0),(0,0,0),beam,f'{g}/Ring{j}'); look('Hoop',s.r('TorusMesh',material=beam,inner_radius=1.35,outer_radius=1.6,rings=20,ring_segments=6),T(0,0,0),f'{g}/Ring{j}'); many('Candles',cylm(.09,.09,.35,lamp,8),[(1.48*cos(a*pi/4),.25,1.48*sin(a*pi/4),1,0) for a in range(8)],f'{g}/Ring{j}')
for j,z in enumerate((-11,11)): s.n(f'Glow{j}','OmniLight3D',g,transform=T(0,4.6,z),light_color='Color(1, 0.72, 0.4, 1)',light_energy=2.2,omni_range=17.0,light_specular=.2)
def inhouse(x,z,y=0): a=sr*pi/180; return (mx+x*cos(a)+z*sin(a),ay+y,mz-x*sin(a)+z*cos(a))
# sand
s.n('SandTraps','Node3D'); st=s.e('Script','res://golf/sand_trap.gd'); sand=shader('golf/sand')
for i,(d,sd,hw,hl) in enumerate(((380,-3.8,3.2,9),(1395,3.8,3.2,10),(1500,-3.6,3.4,10),(1610,3.7,3.2,9),(1735,-3.7,3.3,10),(1860,3.9,3.2,10),(1975,-3.6,3.3,9),(2185,3.8,3.2,10))): s.n(f'Trap{i}','Node3D','SandTraps',script=st,along=float(d),side=sd,half_width=float(hw),half_length=float(hl),material=sand); refs('road = NodePath("../../Road")','road')
puff(s,'Spray','.',(.86,.58,.34),14,.6,.32,2.5,5.5,38,(0,-9,0))
# crates, pads and coins
s.n('ItemCrates','Node3D'); ic=s.e('PackedScene','res://items/item_crate.tscn'); q=0
for d in(205,420,600,930,1130,1330,1560,1800,2030,2290):
    for sd in(-5.4,-1.8,1.8,5.4): (x,y,z),_r=on(d,sd); s.n(f'Crate{q}',None,'ItemCrates',inst=ic,transform=T(x,y,z)); q+=1
for z_ in(-16,-13): s.n(f'Crate{q}',None,'ItemCrates',inst=ic,transform=T(*inhouse(-2 if q%2 else 2,z_))); q+=1
RAMPS=((1440,0),(1690,-3.2),(1925,3),(2240,-3))
s.n('Bumps','Node3D'); rmp=s.e('PackedScene','res://levels/ramp.tscn')
for i,(d,sd) in enumerate(RAMPS):
    (x,y,z),r=on(d,sd); s.n(f'Ramp{i}',None,'Bumps',inst=rmp,transform=Tt(x,y,z,slope(d+3,6),r))
    for x_ in(-1.2,1.2): (a,b,c),_=on(d+15,sd+x_,2.3); s.n(f'Crate{q}',None,'ItemCrates',inst=ic,transform=T(a,b,c)); q+=1
s.n('BoostPads','Node3D')
for i,(d,sd) in enumerate(((50,-3.4),(345,3),(470,-2.2),(470,2.2),(640,3),(JF-27,-4),(JF-27,0),(JF-27,4),(1000,-3),(1180,3.2),(1300,-3.2),(1480,3.4),(1650,3),(1830,-3.2),(2060,3.2),(2150,-3),(2380,3.4))): (x,y,z),r=on(d,sd,.01); s.n(f'Pad{i}',None,'BoostPads',inst=bp,transform=Tt(x,y,z,slope(d),r))
# barrels and boxes to plow through
s.n('Props','Node3D'); bar=s.e('PackedScene','res://west/barrel.tscn'); k=0
def prop(at,ry=0):
    global k; s.n(f'Prop{k}',None,'Props',inst=bar,transform=T(*at,ry=ry)); k+=1
for d,m_ in((70,4),(265,4),(445,3),(690,4),(1080,4),(1365,4),(1590,4),(1770,4),(1900,3),(2210,4),(2320,4)):
    sg=1 if m_%2 else -1; sg=(-1)**k
    for i in range(m_): prop(on(d+i*3.4,sg*(4.8-(i%2)*1.5),.02)[0])
for x,z in((4.6,12.4),(5.4,11),(4.6,2.4),(5.6,1.8),(4.8,-5.6),(4.2,-12.4),(5.3,-12),(-4.4,15)): prop(inhouse(x,z,.02))
ws=s.e('Script','res://items/weapon_spot.gd'); s.n('Weapons','Node3D')
for q_,(k_,at) in enumerate(((21,inhouse(6.2,18,.4)),(19,on(300,-8.4,.5)[0]),(18,on(1240,8.4,.5)[0]),(19,on(1545,-8.4,.5)[0]),(18,(-60,.1,120)),(21,on(700,8.4,.5)[0]),(15,on(2450,8.4,.5)[0]))): s.n(f'Spot{q_}','Marker3D','Weapons',transform=T(*at),script=ws,kind=k_,seconds=25.0)
# signs over the road
s.n('Gantries','Node3D'); cream='Color(1, 0.9, 0.7, 1)'
for i,(g,d,t1) in enumerate((('Start',0,'BOOMTOWN'),('Rails',RX[0]-34,'TRAIN CROSSING'),('Up',395,'HIGH ROAD'),('Bridge',JF-52,'GIANT BRIDGE'),('Down',1010,'LOW ROAD'),('Snake',1420,'RATTLESNAKE BENDS'),('Rails2',RX[1]-34,'TRAIN CROSSING'),('Town',2262,'WELCOME BACK'))):
    (x,y,z),r=on(d,0); s.n(g,'Node3D','Gantries',transform=T(x,y,z,ry=r)); g='Gantries/'+g
    for q_,sx in(('L',-10.9),('R',10.9)): plate('Post'+q_,(.9,9,.9),(sx,4,0),beam,g); look('Lamp'+q_,ballm(.42,lamp,10),T(sx,8.9,0),g)
    plate('Beam',(22.6,2.9,.6),(0,7.1,0),wood,g); plate('Edge',(23.4,.4,.8),(0,8.7,0),beam,g); text('Title',t1,T(0,7.1,.33),100,g,cream,out=20)
s.n('Arrows','Node3D'); ab=0; d=60
while d<LEN-30:
    b=bend(d)
    if abs(b)>30 and all(abs(bend(d+e))<=abs(b)+.01 for e in range(-24,25,3)):
        for e in(-14,0,14):
            if any(abs(d+e-q_)<14 for q_ in(*RX,SA,SB)): continue
            side=(1 if b>0 else -1)*10.25; (x,y,z),r=on(d+e,side,2.0); q_=f'Board{ab}'; ab+=1
            s.n(q_,'Node3D','Arrows',transform=T(x,y,z,ry=r+(1 if b>0 else -1)*-38)); plate('Back',(3.4,1.4,.14),(0,0,0),redwood,'Arrows/'+q_); plate('Pole',(.16,2.8,.16),(0,-.85,-.13),beam,'Arrows/'+q_); text('Text','<<<' if b>0 else '>>>',T(0,.05,.1),110,'Arrows/'+q_,cream)
        d+=40
    d+=3
# buttes, cacti and stones out in the desert
for x,z in((86,-206),(92,-252),(108,-248),(122,-209),(138,-250),(-8,-252),(-14,-206),(-36,-250),(-52,-209),(-74,-251),(-78,-212)): stone(x+rnd.uniform(-2,2),z,rnd.uniform(.9,2.6),y=21.2)
flat=[(a[0],a[2],a[1]) for a in S[::4]]; used=[(RCX,RCZ,62),(mx,mz,30),(120,58,9),(on(168,30)[0][0],on(168,30)[0][2],24)]
used+=[(on(q_,sd_*22)[0][0],on(q_,sd_*22)[0][2],11) for q_ in(*range(2330,2470,8),*range(0,110,8),*range(244,300,8)) for sd_ in(-1,1)]
def free(x,z,r_): return abs(x)<X1-17-r_ and abs(z)<Z1-17-r_ and all(hypot(x-a,z-b)>r_+14.5+max(0,y_)*.28 for a,b,y_ in flat) and all(hypot(x-a,z-b)>r_+q_ for a,b,q_ in used) and abs(z-RAIL)>r_+4 and not(-215<x<230 and z<-195)
def place(r_,far=200):
    for _ in range(6000):
        x,z=rnd.uniform(X0+8,X1-8),rnd.uniform(Z0+8,Z1-8)
        if free(x,z,r_) and min(hypot(x-a,z-b) for a,b,_y in flat)<far: used.append((x,z,r_)); return x,z
    raise SystemExit('no room '+str(r_))
for i,(r_,h) in enumerate(((26,40),(22,30),(18,34),(15,24),(14,28),(11,20),(10,26),(8,17),(8,22),(6,15),(6,19),(5,13))):
    x,z=place(r_); m_=9; pile(f'Butte{i}',[(x+r_*rnd.uniform(.78,1)*cos(2*pi*j/m_),z+r_*rnd.uniform(.78,1)*sin(2*pi*j/m_)) for j in range(m_)],h,2.2,r_*.12,40+i)
    for j in range(5): a=rnd.uniform(0,6.28); stone(x+(r_+1)*cos(a),z+(r_+1)*sin(a),rnd.uniform(1,2.6))
green=s.mat((.2,.38,.17),0,.9); trunks=[];arms=[];ups=[]; s.n('Cacti','StaticBody3D')
for i in range(74):
    x,z=place(1.6,46 if i%4 else 120); k_=rnd.uniform(.75,1.35); ry=rnd.uniform(0,360); trunks.append((x,GY+3.4*k_,z,k_,ry)); s.n(f'Cactus{i}','CollisionShape3D','Cacti',transform=T(x,GY+3*k_,z),shape=s.r('CylinderShape3D',height=round(6*k_,2),radius=round(.6*k_,2)))
    for sg in((-1,1) if i%3 else (1,)):
        a=ry*pi/180; h_=rnd.uniform(2.2,4.2); arms.append((x+sg*1.0*k_*cos(a),GY+h_*k_,z-sg*1.0*k_*sin(a),k_,ry,0,90)); ups.append((x+sg*1.75*k_*cos(a),GY+(h_+1.2)*k_,z-sg*1.75*k_*sin(a),k_,ry))
cap=lambda r_,h: s.r('CapsuleMesh',material=green,radius=r_,height=h,radial_segments=9,rings=3)
many('Trunks',cap(.58,7.6),trunks,'Cacti'); many('Arms',cap(.36,2.2),arms,'Cacti'); many('Ups',cap(.36,3.2),ups,'Cacti')
for i in range(46): x,z=place(2.4,60); [stone(x+rnd.uniform(-2,2),z+rnd.uniform(-2,2),rnd.uniform(.7,2.3)) for _ in range(rnd.choice((1,2,3)))]
for i in range(3): many(f'Rocks{i}',rock_mesh[i],rocks[i],'Stones')
twig=s.r('StandardMaterial3D',albedo_color='Color(0.55, 0.38, 0.2, 1)',roughness=1.0,cull_mode=2); s.n('Tumbleweeds','MultiMeshInstance3D',script=s.e('Script','res://west/tumbleweeds.gd'),multimesh=s.r('MultiMesh',transform_format=1,instance_count=26,mesh=s.e('ArrayMesh','res://west/tumbleweed.res')))
# locals, each at a crossing
s.nodes.append('[node name="Crowd" type="Node3D" parent="." node_paths=PackedStringArray("road", "race")]\n'+f'script = {s.e("Script","res://people/crowd.gd")}\nroad = NodePath("../Road")\nrace = NodePath("../Race")\n')
WK=[s.e('PackedScene',f'res://people/{q_}.tscn') for q_ in('cowboy','inspector','subject_zero')]; q=0; coats=((.85,.7,.5),(.55,.62,.7),(.8,.42,.3),(.62,.66,.45),(.9,.82,.66),(.6,.42,.5),(.75,.75,.72),(.45,.55,.5))
def person(kind,d,sd,c_=None):
    global q
    (x,y,z),r=on(d,sd,.16); s.n(f'Person{q}',None,'Crowd',inst=WK[kind],transform=T(x,y,z,ry=r+(90 if sd>0 else -90)),**({'paint':col(c_)} if c_ else {})); q+=1
stripe=box_mesh((.9,.02,3.6),planks((.75,.58,.4))); stripes=[]
for ci,(d,many_) in enumerate(((30,4),(2425,3),(2360,3),(2300,2),(260,3),(560,2),(985,2),(1200,2),(1375,2),(1630,3),(1780,2),(2010,3),(82,0))):
    for i in range(8): (x,y,z),r=on(d,-6.3+i*1.8,.012); stripes.append((x,y,z,1,r,slope(d,3)))
    for i in range(many_): person(0,d+(i-(many_-1)/2)*1.6,8.7*(-1)**i,coats[(ci*3+i)%8])
for d,sd in((130,8.7),(1100,-8.7),(1545,8.7),(2080,-8.7)): person(1,d,sd)
person(2,82,6); many('Boards',stripe,stripes,cast_shadow=0)
tail=G_[G_.index("s.n('Karts','Node3D')"):G_.index("s.save('levels/lab_track.tscn')")]; exec(tail)
s.nodes=[q_.replace('camera = NodePath("../RaceCamera")','track_name = "Boomtown"\ncamera = NodePath("../RaceCamera")') for q_ in s.nodes]
# ads
s.n('Ads','Node3D')
for i,(d,sd,f) in enumerate(((190,1,'brickwell'),(340,-1,'dentissimo'),(2300,1,'ohmy'))):
    (x,y,z),r=on(d,sd*19); s.n(f'Ad{i}',None,'Ads',inst=s.e('PackedScene',f'res://ads/billboard_{f}.tscn'),transform=T(x,y-.5,z,ry=r-sd*14))
s.save('west/west_track.tscn')
# a barrel to knock about
s=Scene(); s.n('Barrel','RigidBody3D',None,script=s.e('Script','res://levels/loose_thing.gd'),collision_layer=32,collision_mask=63,mass=5.0); s.nodes[-1]=s.nodes[-1].replace('type="RigidBody3D"]','type="RigidBody3D" groups=["props"]]')
o=s.mat((.5,.3,.16),0,.8); h=s.mat((.25,.23,.22),.6,.5); s.cyl('Low',.42,.34,.5,(0,.25,0),o); s.cyl('High',.34,.42,.5,(0,.75,0),o); [s.cyl(f'Hoop{i}',r_,r_,.07,(0,y_,0),h) for i,(y_,r_) in enumerate(((.16,.385),(.5,.435),(.84,.385)))]; s.cyl('Lid',.3,.3,.02,(0,1.0,0),s.mat((.62,.42,.25)))
s.n('Shape','CollisionShape3D',transform=T(0,.5,0),shape=s.r('CylinderShape3D',height=1.0,radius=.4)); sound(s,'Knock','grab',far=40); s.save('west/barrel.tscn')
