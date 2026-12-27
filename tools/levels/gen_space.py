# Generates space/space_track.tscn, its road, its people and its loose things. Run from the repo: python3 ../gen_space.py "$PWD"
# then, when the road has changed: godot --headless --path . -s tools/make_meteor.gd
import os,sys,random,bisect,json,re
from math import *
here=os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0,here)
G_=open(here+'/gen.py').read(); exec(G_[G_.index('import os,sys'):G_.index('def steering')])
import spaceshape as ts
s=Scene(); sc=s.e('Script','res://space/space_track.gd'); rs=s.e('Script','res://space/space_road.gd'); rc=s.e('Script','res://levels/race.gd'); pd=s.e('Script','res://dummies/player_input.gd'); cc=s.e('Script','res://levels/follow_camera.gd'); dm=s.e('PackedScene','res://dummies/dummy.tscn'); hd=s.e('PackedScene','res://levels/hud.tscn')
bp=s.e('PackedScene','res://levels/boost_pad.tscn'); ks=s.e('Script','res://karts/kart_stats.gd'); lil0=s.e('FontFile','res://menu/fonts/lilita_one.woff2')
G=[s.e('Resource',f'res://karts/stats/{f}.tres') for f in('office_chair','bathtub','shopping_trolley')]
s.n('SpaceTrack','Node3D',None,script=sc,garage=f'Array[{ks}]([{", ".join(G)}])')
clouds=s.e('Texture2D','res://space/clouds.png'); shaders={}
def shader(name,**k):
    if name not in shaders: shaders[name]=s.e('Shader',f'res://{name}.gdshader')
    if name in('space/sky','space/deck','space/rock'): k['specks']=clouds
    return s.r('ShaderMaterial',shader=shaders[name],**{'shader_parameter/'+a:b for a,b in k.items()})
def col(c): return 'Color(%s, 1)'%', '.join(map(str,c))
def glow(c): return s.r('StandardMaterial3D',shading_mode=0,albedo_color=col(c))
SUN=T(0,20,0,rx=-34,ry=148)
sky=s.r('Sky',sky_material=shader('space/sky',sun_way='Vector3(0.44, 0.56, -0.7)',planet_at='Vector3(0.9, 0.1, 0.42)'),radiance_size=1,process_mode=1)
env=s.r('Environment',background_mode=2,sky=sky,ambient_light_source=2,ambient_light_color='Color(0.56, 0.62, 0.8, 1)',ambient_light_energy=0.62,tonemap_mode=2,tonemap_exposure=1.1,tonemap_white=4.0,glow_enabled='true',glow_intensity=0.6,glow_strength=1.0,glow_bloom=0.02,glow_hdr_threshold=1.05,adjustment_enabled='true',adjustment_contrast=1.05,adjustment_saturation=1.05)
s.n('Environment','WorldEnvironment',environment=env)
s.n('Lights','DirectionalLight3D',transform=SUN,light_color='Color(1, 0.95, 0.86, 1)',light_energy=1.75,shadow_enabled='true',shadow_blur=1.0,shadow_normal_bias=3.0,shadow_bias=.06,directional_shadow_mode=1,directional_shadow_max_distance=90.0); fill(s,-70,.42,(.95,.68,.52))
# paint
hullw=shader('levels/panels',paint=col((.6,.59,.56)),panel_size='Vector2(4, 3)',shine=.25); hullo=shader('levels/panels',paint=col((.62,.38,.12)),panel_size='Vector2(3, 3)',dirt=.3); hulld=shader('levels/panels',paint=col((.17,.18,.21)),panel_size='Vector2(3, 3)'); hullb=shader('levels/panels',paint=col((.24,.33,.41)),panel_size='Vector2(5, 3)',dirt=.28)
hold=shader('levels/panels',paint=col((.5,.56,.58)),panel_size='Vector2(5, 3)',dirt=.25); grate=shader('levels/panels',paint=col((.3,.31,.33)),panel_size='Vector2(1.25, 1.25)',join_width=.09,dirt=.3); hazard=shader('levels/hazard',stripe_length=2.0)
steel=s.mat((.42,.43,.45),.5,.5); darks=s.mat((.12,.125,.14),.3,.6); orange=s.mat((.85,.33,.06),0,.6); yellow=s.mat((.85,.6,.08),0,.6); white=s.mat((.86,.85,.8),0,.6); red=s.mat((.6,.1,.07),0,.6); solar=s.mat((.05,.08,.2),.6,.25); cable=s.mat((.07,.07,.08),0,.8)
window=glow((1.35,1.0,.6)); cyan=glow((.3,1.2,1.7)); lampw=glow((1.7,1.6,1.4)); void=glow((.01,.01,.015)); oreglow=glow((.15,1.3,1.0))
crystal=s.r('StandardMaterial3D',albedo_color='Color(0.06, 0.45, 0.38, 1)',roughness=.15,emission_enabled='true',emission='Color(0.05, 0.75, 0.6, 1)',emission_energy_multiplier=.75)
beamm=shader('space/beam'); flame=shader('space/engine_glow'); beacon=shader('space/beacon'); rockm=shader('space/rock'); rockp=shader('space/rock',veins=0.0)
_bm={}; _bs={}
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
_c={}
def ballm(r,m,seg=16):
    if (r,m,seg) not in _c: _c[r,m,seg]=s.r('SphereMesh',material=m,radius=float(r),height=float(r*2),radial_segments=seg,rings=seg//2)
    return _c[r,m,seg]
def cylm(r1,r2,h,m,seg=14,**k):
    q=(r1,r2,h,m,seg,str(k))
    if q not in _c: _c[q]=s.r('CylinderMesh',material=m,top_radius=float(r1),bottom_radius=float(r2),height=float(h),radial_segments=seg,rings=1,**k)
    return _c[q]
def tank(n,r_,l_,at,m,parent,ry=0,rx=0,rz=0,seg=18,solid=True):
    s.n(n,'StaticBody3D' if solid else 'Node3D',parent,transform=T(*at,ry=ry,rx=rx,rz=rz)); q=parent+'/'+n; look('Mesh',cylm(r_,r_,l_,m,seg),T(0,0,0),q)
    if solid: s.n('Shape','CollisionShape3D',q,shape=s.r('CylinderShape3D',height=float(l_),radius=float(r_)))
    return q
def text(n,t,tr,size,par,c='Color(1, 1, 1, 1)',px=.02,out=0,**k): s.n(n,'Label3D',par,transform=tr,text=f'"{t}"',font=lil0,font_size=size,pixel_size=px,modulate=c,outline_size=out,double_sided='false',**k)
def many(n,mesh,places,parent='.',**k): # places: (x,y,z,scale,ry[,rx,rz])
    buf=[]
    for q in places:
        x,y,z,k_,ry=q[:5]; m=[float(v) for v in T(0,0,0,ry=ry,rx=q[5] if len(q)>5 else 0,rz=q[6] if len(q)>6 else 0)[12:-1].split(',')]; k_=k_ if isinstance(k_,tuple) else (k_,)*3
        buf+=[m[0]*k_[0],m[1]*k_[1],m[2]*k_[2],x,m[3]*k_[0],m[4]*k_[1],m[5]*k_[2],y,m[6]*k_[0],m[7]*k_[1],m[8]*k_[2],z]
    s.n(n,'MultiMeshInstance3D',parent,multimesh=s.r('MultiMesh',transform_format=1,instance_count=len(places),mesh=mesh,buffer='PackedFloat32Array(%s)'%', '.join(f'{v:.4g}' for v in buf)),**k)
def refs(nodetext,*names): s.nodes[-1]=s.nodes[-1].replace(']\n',' node_paths=PackedStringArray(%s)]\n'%', '.join(f'"{q}"' for q in names),1).rstrip()+'\n'+nodetext+'\n'
def group(n,at=(0,0,0),ry=0,parent='.',rx=0): s.n(n,'Node3D',parent,transform=T(*at,ry=ry,rx=rx)); return n if parent=='.' else parent+'/'+n
def between(p,q):
    d=[q[i]-p[i] for i in range(3)]; L=sqrt(sum(v*v for v in d)); return tuple((p[i]+q[i])/2 for i in range(3)),L,degrees(acos(d[1]/L)),degrees(atan2(d[0],d[2]))
cables=[]
def rope(p,q,r_=.09): m,L,rx,ry=between(p,q); cables.append((*m,(r_,L,r_),ry,rx))
def beam(n,p,q,w,m,parent): c,L,rx,ry=between(p,q); look(n,box_mesh((w,round(L,2),w),m),T(*c,rx=rx,ry=ry),parent)
rnd=random.Random(9)
# the road
H=ts.handles(); P=ts.P; n=len(P); pts=[]
for i in list(range(n))+[0]: pts+=[*H[i][0],*H[i][1],*P[i]]
S=ts.sample(); acc=[0]
for i in range(1,len(S)+1): acc.append(acc[-1]+dist(S[i-1],S[i%len(S)]))
LEN=acc[-1]
def on(d,side,up=0):
    d%=LEN; i=min(bisect.bisect_right(acc,d)-1,len(S)-1); a,b=S[i],S[(i+1)%len(S)]; f=(d-acc[i])/(acc[i+1]-acc[i]); p=[a[k]+(b[k]-a[k])*f for k in range(3)]
    dx,dz=b[0]-a[0],b[2]-a[2]; h=hypot(dx,dz); return (p[0]-dz/h*side,p[1]+up,p[2]+dx/h*side),atan2(-dx,-dz)*180/pi
def slope(d,l=4): return atan2(on(d+l/2,0)[0][1]-on(d-l/2,0)[0][1],l)*180/pi
def bend(d): return (on(d+15,0)[1]-on(d-15,0)[1]+180)%360-180
def local(p,at,ry): a=ry*pi/180; dx,dz=p[0]-at[0],p[2]-at[2]; return (dx*cos(a)-dz*sin(a),p[1]-at[1],dx*sin(a)+dz*cos(a))
JF,JT=acc[ts.LIP*40],acc[ts.LAND*40]; d_x=lambda x,a,b: min(range(a,b),key=lambda d:abs(on(d,0)[0][0]-x))
BAY0,BAY1=d_x(108,330,420),d_x(-18,460,540); CA,CB=d_x(-47,500,560),d_x(-113,570,640)
TUN=(1408.0,1474.0); ROCK=((964,1010),(1074,1405)); CHUTE=1035.0
LASERS=(1128,1160,1192); DRILL=1342.0; RAIL=50.0
print('length',LEN,'jump',JF,JT,'bay',BAY0,BAY1,'corkscrew',CA,CB)
open('space/road.tres','w').write('[gd_resource type="Curve3D" format=3]\n\n[resource]\nbake_interval = 1.0\n_data = {\n"points": PackedVector3Array(%s),\n"tilts": PackedFloat32Array(%s)\n}\npoint_count = %d\n'%(', '.join(f'{x:.5g}' for x in pts),', '.join(['0']*(n+1)),n+1))
json.dump(dict(on_rock=ROCK,tunnel=TUN),open('tools/levels/space_road.json','w'))
def spans(L): return 'Array[Vector2]([%s])'%', '.join(f'Vector2({float(a)}, {float(b)})' for a,b in L)
BOTH=[(24,150),(BAY0+3,BAY1-3),(1292,1398)]
LEFT=[(150,226),(640,700),(764,850),(866,955),(CHUTE-6,CHUTE+6),(1092,1118),(1204,1268),(1482,1572),(1640,1690),(1730,1775),(2085,2145),(2180,2205)]
RIGHT=[(296,342),(626,664),(742,806),(1486,1560),(1706,1770),(2062,2092),(2196,2222)]
s.n('Road','Path3D',curve=s.e('Curve3D','res://space/road.tres'),script=rs,road_material=shader('space/deck',launch_from=JF-RAIL,launch_to=JF),kerb_material=hazard,sidewalk_material=grate,wall_material=hullw,underside_material=hulld,led_material=glow((1.5,.75,.2)),hoop_material=hullo,girder_material=darks,ground_height=61.6,wall_height=1.7,corkscrew_from=float(CA),corkscrew_to=float(CB),jump_from=JF,jump_to=JT,ramp_height=0.0,openings=spans(BOTH),left_openings=spans(LEFT),right_openings=spans(RIGHT),left_shoulders=spans([(1206,1266),(1294,1396)]),right_shoulders=spans([(1294,1396)]),grounded=spans([(964,1004),(1080,TUN[1]),(1984,2040),(BAY0,BAY1)]))
def is_open(d,side): return any(a<d<b for a,b in BOTH+(LEFT if side<0 else RIGHT))
# the rock
s.n('Meteor','StaticBody3D',script=s.e('Script','res://space/meteor.gd'),mesh=s.e('ArrayMesh','res://space/meteor.res'),material=rockm)
s.n('Works','Node3D')
s.n('Tunnel','StaticBody3D','Works',script=s.e('Script','res://space/rock_tunnel.gd'),**{'from':TUN[0],'to':TUN[1]},material=rockm); refs('road = NodePath("../../Road")','road')
for i,(d,e) in enumerate(((TUN[0],1),(TUN[1],-1))):
    p,r=on(d,0); g=group(f'Portal{i}',p,r,'Works')
    for q,sx in(('L',-1),('R',1)): block('Post'+q,(6.2,17,5),(sx*14.4,6.5,0),hulld,parent=g); plate('Edge'+q,(1.1,10.4,5.3),(sx*11.9,4.2,0),hazard,g); plate('Lamp'+q,(.5,3,.3),(sx*14.4,8,2.6*e),window,g)
    block('Lintel',(35,6.4,5),(0,12.4,0),hulld,parent=g); plate('LintelEdge',(24.6,.9,5.3),(0,9.5,0),hazard,g)
for i in range(1,8):
    d=TUN[0]+i*(TUN[1]-TUN[0])/8; p,r=on(d,0); g=group(f'Rib{i}',p,r,'Works/Tunnel' if 0 else 'Works')
    for q,sx in(('L',-1),('R',1)): plate('Post'+q,(.6,6.4,.6),(sx*11.1,2.6,0),steel,g); plate('Slope'+q,(.55,5.6,.55),(sx*9.1,7.4,0),steel,g,rz=sx*48); plate('Lamp'+q,(.18,.18,2.6),(sx*10.7,3.6,0),window,g)
# lamps, cables, and tugs that hold the road where it hangs over nothing
posts=[]; lamps=[]; d=8
while d<LEN:
    for sd in(-1,1):
        if is_open(d,sd) and is_open(d-1,sd) and is_open(d+1,sd) and not(BAY0<d<BAY1) and not(1290<d<1400): p,_=on(d,sd*10.15); posts.append((p[0],p[1]+.45,p[2],1,0)); lamps.append((p[0],p[1]+.98,p[2],1,0))
    d+=11
s.n('Edges','Node3D'); many('Posts',cylm(.07,.1,.9,yellow,6),posts,'Edges',cast_shadow=0); many('Lamps',ballm(.17,beacon,8),lamps,'Edges',cast_shadow=0)
s.n('Tugs','Node3D')
def tug(i,d,sd,m,out=25,up=10):
    p,r=on(d,sd*out,up); g=group(f'Tug{i}',p,r,'Tugs'); plate('Hull',(4.4,3.2,8),(0,0,0),m,g); plate('Nose',(3.4,2.2,2.4),(0,-.2,-5),hullw,g); plate('Window',(3.0,.8,.3),(0,.35,-6.15),window,g); plate('Stripe',(4.6,.5,1.6),(0,.9,1),hazard,g); look('Dish',cylm(1.1,.2,.5,white,12),T(0,2.4,1.5,rx=30),g); plate('Mast',(.2,1.4,.2),(0,2,1.8),darks,g)
    for q,x in(('L',-2.9),('R',2.9)): look('Engine'+q,cylm(.9,.9,4.2,steel,12),T(x,-.4,1.8,rx=90),g); look('Bell'+q,cylm(.8,1.3,1.3,darks,12),T(x,-.4,4.4,rx=-90),g); look('Glow'+q,cylm(1.0,.1,5,flame,10,cap_top='false',cap_bottom='false'),T(x,-.4,7.4,rx=-90),g,cast_shadow=0)
    for e in(-6,6): q,_=on(d+e,sd*10.6,.2); rope((p[0],p[1]-1.4,p[2]),q)
for i,(d,sd,m) in enumerate(((176,1,hullo),(236,-1,hullb),(318,-1,hullo),(690,1,hullb),(716,-1,hullo),(848,1,hullo),(912,-1,hullb),(1500,-1,hullo),(1586,1,hullb),(1640,-1,hullb),(1716,-1,hullo),(1762,1,hullb),(2110,1,hullo),(2150,-1,hullb),(2210,1,hullo))): tug(i,d,sd,m,24+(i*7)%5,8+(i*3)%6)
# the dock, where races start
g='Dock'; group(g); DX=252
block('East',(22.6,1.2,108),(273.9,61,76),grate,parent=g); block('West',(24,1.2,84),(229.4,61,66),grate,parent=g); block('Keel',(64,6.4,46),(251,57.3,64),hulld,parent=g); plate('KeelStripe',(64.3,.8,46.3),(251,57.6,64),hazard,g); look('Hub',cylm(9,3,16,hullb,20),T(251,46.4,64),g); look('HubRing',s.r('TorusMesh',material=hullo,inner_radius=7.2,outer_radius=9.6,rings=28,ring_segments=8),T(251,50.5,64),g)
for i,z in enumerate((30,122)): plate(f'Lip{i}',(22.8,.35,1),(273.9,61.65,z),hazard,g)
for i,z in enumerate((24.6,107.4)): plate(f'LipW{i}',(24.06,.35,1),(229.4,61.65,z),hazard,g)
for i in range(3): tank(f'Cabin{i}',4.4,17,(279.4,65.4,40+i*21),hullw if i%2 else hullb,g,rx=90); plate(f'CabinDoor{i}',(.4,3.0,2.4),(275.1,63.6,40+i*21),orange,g); [plate(f'CabinWindow{i}{j}',(.3,1.0,1.5),(275.35,66.4,40+i*21+j*4.6),window,g) for j in(-1,1)]; [look(f'CabinHoop{i}{j}',cylm(4.55,4.55,.5,darks,18),T(279.4,65.4,40+i*21+j*6.6,rx=90),g) for j in(-1,1)]
block('Tower',(7,17,7),(279,70,114),hullw,parent=g); plate('TowerTop',(10,3.6,10),(279,80,114),hulld,g); plate('TowerGlass',(10.3,1.5,10.3),(279,80.3,114),window,g); plate('TowerRoof',(11,.6,11),(279,82.1,114),hullo,g); look('Mast',cylm(.12,.25,12,steel,8),T(281,88,116),g); look('MastLamp',ballm(.5,beacon,10),T(281,94.2,116),g); look('Radar',cylm(2.6,.5,1.0,white,16),T(277,84.6,112,rx=40),g); plate('RadarNeck',(.4,2.4,.4),(277,83.4,112),steel,g)
boxes=[]
def crate_stack(x,y,z,ry,m,par,i): block(f'Box{i}',(6,2.8,2.7),(x,y+1.4,z),m,ry=ry,parent=par); plate('Rim','x' and (6.1,.25,2.8),(0,1.3,0),darks,f'{par}/Box{i}'); plate('RimLow',(6.1,.25,2.8),(0,-1.3,0),darks,f'{par}/Box{i}')
for i,(x,y,z,ry,m) in enumerate(((222,61.6,36,0,hullo),(222,64.4,36.3,4,hullb),(222.6,61.6,40,2,red),(221,61.6,96,90,hullb),(224.2,61.6,96.4,90,hullo),(222.6,64.4,96,93,white),(220.8,61.6,60,90,hullo),(268,61.6,28,4,red))): crate_stack(x,y,z,ry,m,g,i)
for i,z in enumerate((70,79)): tank(f'Fuel{i}',3.4,9,(222.6,66.1,z),white if i else hullo,g,seg=20); look(f'FuelLid{i}',s.r('SphereMesh',material=darks,radius=3.45,height=2.6,is_hemisphere='true',radial_segments=20,rings=5) ,T(222.6,70.6,z),g); [look(f'FuelBand{i}{j}',cylm(3.48,3.48,.4,darks,20),T(222.6,63.6+j*4.2,z),g) for j in range(2)]
# a crane with a net of rocks
block('CraneFoot',(3.4,1,3.4),(236,62.1,46),hazard,parent=g); plate('CraneMast',(1.4,15,1.4),(236,69.5,46),yellow,g); plate('CraneArm',(1,1,24),(236,77,41),yellow,g); plate('CraneWeight',(2.4,2,3),(236,76.6,54),darks,g); rope((236,76.5,31),(236,71,31)); beam('CraneStay',(236,80,46),(236,77.4,32),.18,darks,g); plate('CraneTip',(.6,4,.6),(236,79,46),yellow,g)
for q,x in(('A',-196),): pass
for j,(x,z0) in enumerate(((172,40),(172,92))):
    plate(f'Wing{j}',(84,.3,17),(x,57,z0),solar,g); plate(f'WingSpar{j}',(92,.8,.8),(x+4,56.6,z0),steel,g); many(f'WingLines{j}',box_mesh((.25,.36,17.2),steel),[(x-42+q*12,57,z0,1,0) for q in range(8)],g,cast_shadow=0)
# the hauler, which the road goes straight through
hx=(on(BAY0,0)[0][0]+on(BAY1,0)[0][0])/2; HL=on(BAY0,0)[0][0]-on(BAY1,0)[0][0]; hy=68.0; g=group('Hauler',(hx,hy,-226)); print('hauler',hx,HL)
for q,sz in(('L',-1),('R',1)):
    block('Floor'+q,(HL,1.1,8.2),(0,-.43,sz*14),grate,parent=g); block('Wall'+q,(HL,15,1),(0,6.5,sz*18.3),hold,parent=g); block('Side'+q,(HL-14,9,6),(1,5.5,sz*21.6),hullw,parent=g); plate('SideStripe'+q,(HL-13.6,1.1,6.2),(1,8.4,sz*21.6),hullo,g); plate('Skirt'+q,(HL-30,3,4),(4,-1.2,sz*20.6),hulld,g)
    many('Ribs'+q,box_mesh((1.0,14,.9),hulld),[(-HL/2+4+j*(HL-8)/9,6.4,sz*17.4,1,0) for j in range(10)],g); plate('Strip'+q,(HL-6,.25,.25),(0,10.6,sz*17.6),lampw,g)
    for j in range(4): tank(f'Drop{q}{j}',2.3,16,(-34+j*23,-3.2,sz*22.8),hullo if j%2 else steel,g,rz=90,seg=14,solid=False)
    look('Engine'+q,cylm(5,5.6,20,hulld,20),T(HL/2+2,9,sz*25,rz=90),g); look('EngineBand'+q,cylm(5.75,5.75,1.6,hullo,20),T(HL/2-3,9,sz*25,rz=90),g); look('Bell'+q,cylm(4.4,6.4,5,darks,20),T(HL/2+14,9,sz*25,rz=90),g); look('BellGlow'+q,cylm(5.6,5.6,.3,cyan,20),T(HL/2+16.6,9,sz*25,rz=90),g); look('Flame'+q,cylm(4.6,.4,26,flame,16,cap_top='false',cap_bottom='false'),T(HL/2+29,9,sz*25,rz=90),g,cast_shadow=0)
    for e in(-1,1): block(f'Door{q}{e+1}',(2.4,16,3.2),(e*(HL/2-1),6.6,sz*16.9),hulld,parent=g); plate(f'DoorEdge{q}{e+1}',(2.6,13,.7),(e*(HL/2-1),6.2,sz*15.2),hazard,g)
block('Roof',(HL,1,37.6),(0,14.4,0),hold,parent=g); plate('RoofBack',(HL-30,3,26),(8,16.2,0),hullw,g); [plate(f'Hatch{j}',(12,.6,16),(-18+j*20,18,0),hullo if j%2 else hulld,g) for j in range(4)]
for e in(-1,1): plate(f'Lintel{e+1}',(2.6,1.4,30),(e*(HL/2-1),13.4,0),hazard,g)
many('Lamps',box_mesh((5,.2,1.0),lampw),[(-HL/2+12+j*(HL-24)/6,13.7,0,1,0) for j in range(7)],g,cast_shadow=0)
block('Bridge',(17,9.6,24),(-HL/2+11,19.2,0),hullw,parent=g); plate('BridgeGlass',(17.4,2,20),(-HL/2+10.9,21.8,0),window,g); plate('BridgeRoof',(19,.8,26),(-HL/2+11,24.4,0),hulld,g); [look(f'Dish{j}',cylm(2.2,.4,.9,white,16),T(-HL/2+14,26.4,-6+j*12,rx=-35,rz=20),g) for j in range(2)]; [plate(f'DishNeck{j}',(.35,1.6,.35),(-HL/2+14,25.5,-6+j*12),steel,g) for j in range(2)]; look('Mast',cylm(.12,.3,10,steel,8),T(-HL/2+8,29.6,0),g); look('MastLamp',ballm(.5,beacon,10),T(-HL/2+8,34.8,0),g)
for j,(x,z,l_,m) in enumerate(((44,-14.4,2,hullo),(31,14.6,1,red),(17,-14.5,2,hullb),(4,14.4,2,hullo),(-9,-14.5,1,white),(-23,14.5,2,hullb),(-37,-14.4,2,hullo))):
    for l in range(l_): crate_stack(x+l*.4,.12+l*2.8,z,0,m if l==0 else hullw,g,f'{j}{l}')
for j,x in enumerate((36,-20)): s.n(f'Glow{j}','OmniLight3D',g,transform=T(x,10,0),light_color='Color(1, 0.88, 0.7, 1)',light_energy=5.0,omni_range=44.0,omni_attenuation=.8,light_specular=.1)
# pods sliding about in the hold
PODS=[BAY0+30,BAY0+80]
s.n('SlidingPods','Node3D',script=s.e('Script','res://space/sliding_pods.gd'),along='PackedFloat32Array(%s)'%', '.join(f'{d:g}' for d in PODS)); refs('road = NodePath("../Road")','road'); s.n('Pods','Node3D','SlidingPods')
pm_=s.r('PhysicsMaterial',friction=.1)
rails=[]
for i,d in enumerate(PODS):
    p,r=on(d,0); q=f'Lane{i}'; rails.append((p,r))
# each pod's x runs across the road
for i,(p,r) in enumerate(rails):
    q=f'Pod{i}'; s.n(q,'AnimatableBody3D','SlidingPods/Pods',transform=T(p[0],p[1]+1.55,p[2],ry=r),physics_material_override=pm_,sync_to_physics='false'); q='SlidingPods/Pods/'+q
    m=(hullo,hullw,hullo,hullw)[i]; s.n('Shape','CollisionShape3D',q,shape=box_shape((4.6,2.9,3.2))); plate('Body',(4.6,2.5,3.0),(0,0,0),m,q); plate('Top',(4.7,.3,3.2),(0,1.3,0),darks,q); plate('Low',(4.7,.3,3.2),(0,-1.3,0),darks,q); plate('Stripe',(4.64,.5,3.04),(0,0,0),hazard,q); [plate(f'Lamp{e}{f_}',(.35,.35,.1),(e*1.8,.75,f_*1.53),window,q) for e in(-1,1) for f_ in(-1,1)]
    group(f'Rail{i}',p,r,'SlidingPods'); [plate(f'Line{e}',(24,.05,.3),(0,.03,e*1.1),darks,f'SlidingPods/Rail{i}',cast_shadow=0) for e in(-1,1)]
s.nodes=[re.sub(r'(\[node name="Pod\d" type="AnimatableBody3D" parent="SlidingPods/Pods"\]\ntransform = Transform3D\()',r'\1',q) for q in s.nodes]
# drifting rocks
bm=[s.e('ArrayMesh',f'res://space/boulder{i}.res') for i in range(3)]
def rocky(i): return bm[i%3]
CROSS=(656,700,752,790,832,892)
s.n('DriftRocks','Node3D',script=s.e('Script','res://space/drift_rocks.gd'),crossings='PackedFloat32Array(%s)'%', '.join(map(str,CROSS)),rock=bm[0],material=rockp); refs('road = NodePath("../Road")','road')
# lasers cutting ore
for i,d in enumerate(LASERS):
    p,r=on(d,0); g=f'Laser{i}'; s.n(g,'Node3D',transform=T(*p,ry=r),script=s.e('Script','res://space/ore_laser.gd'),delay=round(i*1.45,2))
    group('Beam',(0,1.0,0),0,g); look('Core',cylm(.24,.24,19.5,beamm,12,cap_top='false',cap_bottom='false'),T(.2,0,0,rz=90),g+'/Beam',cast_shadow=0)
    look('Hot',ballm(.42,glow((2.4,.9,.4)),10),T(9.9,1.0,0),g,cast_shadow=0); sound(s,'Sound','blast',g,-8,70,8)
    plate('Foot',(3,1.4,3),(-13.4,-.5,0),darks,g); plate('Body',(2.6,1.7,2.4),(-13.6,1.1,0),yellow,g); look('Barrel',cylm(.38,.55,2.9,steel,14),T(-10.95,1.0,0,rz=-90),g); look('Ring',cylm(.7,.7,.3,cyan,14),T(-11.6,1.0,0,rz=-90),g); look('Collar',cylm(.66,.78,.16,darks,14),T(-9.94,1.0,0,rz=-90),g); look('Muzzle',cylm(.46,.46,.2,yellow,14),T(-9.56,1.0,0,rz=-90),g); look('Tip',cylm(.27,.27,.06,glow((2.4,.9,.4)),12),T(-9.45,1.0,0,rz=-90),g); plate('Target',(.12,1.2,2.2),(9.96,1.0,0),darks,g); plate('TargetEdge',(.08,1.4,2.4),(9.98,1.0,0),hazard,g); look('Light',ballm(.32,beacon,8),T(-13.6,2.3,0),g)
    for j,(z,h,a) in enumerate(((0,3.4,8),(1.5,2.4,-14),(-1.5,2.8,18),(.7,1.8,30),(-.8,2.0,-25))): look(f'Ore{j}',cylm(.12,.62,h,crystal,5),T(12.6+(j%2)*.6,h/2-.9,z,rz=a*.6,rx=a),g)
# the drill
p,r=on(DRILL,-18); g='Drill'; s.n(g,'Node3D',transform=T(p[0],on(DRILL,0)[0][1],p[2],ry=r),script=s.e('Script','res://space/drill_arm.gd'),along=DRILL,reach=18.0); refs('road = NodePath("../Road")','road')
block('Foot',(6,4,6),(0,-1.2,0),darks,parent=g); block('Mast',(2.6,13,2.6),(0,6.5,0),yellow,parent=g); plate('Boom',(33,1.3,1.6),(12.5,10.6,0),yellow,g); plate('BoomEdge',(33.2,.4,1.7),(12.5,9.9,0),hazard,g); plate('Weight',(3,2.6,3.4),(-4.6,10.4,0),darks,g); plate('Cab',(2.2,2.4,2.4),(2.2,8.6,0),hullw,g); plate('CabGlass',(.2,1.2,2.0),(3.35,8.8,0),window,g); beam('StayA',(0,15,0),(25,11.4,0),.22,darks,g); beam('StayB',(0,15,0),(-4.4,11.6,0),.22,darks,g); plate('Peak',(.8,3,.8),(0,14.2,0),yellow,g)
group('Trolley',(18,0,0),0,g); q=g+'/Trolley'; plate('Car',(2.6,1.0,2.6),(0,9.3,0),darks,q); look('Shaft',cylm(.42,.42,5.2,steel,12),T(0,6.6,0),q); look('Collar',cylm(1.0,1.35,.9,hullo,14),T(0,4.6,0),q); look('Lamp',ballm(.3,beacon,8),T(0,9.0,1.5),q)
group('Bit',(0,0,0),0,q); look('Cone',cylm(1.75,.16,4.2,steel,14),T(0,2.1,0),q+'/Bit')
for j in range(9): a=j*47*pi/180; y=.5+j*.42; r_=.16+(1.75-.16)*y/4.2; plate(f'Tooth{j}',(.5,.3,.42),(r_*cos(a),y,r_*sin(a)),yellow,q+'/Bit',ry=-j*47)
puff(s,'Sparks',q,(1,.75,.3),26,.45,.16,3,7,70,(0,-6,0)); s.nodes[-1]=s.nodes[-1].rstrip()+'\nposition = Vector3(0, 0.15, 0)\n'; sound(s,'Hum','treads',q,-7,60,8); s.nodes[-1]=s.nodes[-1].rstrip()+'\nautoplay = true\n'
# a chute from the top of the pit to the bottom, for ore and for people in a hurry
(c0,_),(cx,cy,cz)=on(CHUTE,-10.2,.1),(-10,40.5,-16); L_=dist(c0,(cx,cy,cz)); yaw=degrees(atan2(-(cx-c0[0]),-(cz-c0[2]))); pit_=degrees(asin((cy-c0[1])/L_)); print('chute',c0,'length',L_,'pitch',pit_,'yaw',yaw,'road',on(CHUTE,0)[1])
s.n('Chute','Node3D','Works',transform=Tt((c0[0]+cx)/2,(c0[1]+cy)/2,(c0[2]+cz)/2,pit_,yaw)); g='Works/Chute'
block('Bed',(6.4,.5,L_+3),(0,-.25,-1.6),steel,parent=g); [block('Side'+q,(.4,1.1,L_+3),(sx*3.3,.3,-1.6),hullo,parent=g) for q,sx in(('L',-1),('R',1))]; many('Rungs',box_mesh((6.2,.05,.3),darks),[(0,.02,-L_/2+2+j*3,1,0) for j in range(int(L_/3))],g,cast_shadow=0)
for j,f_ in enumerate((.25,.5,.75)): x,y,z=[c0[k]+((cx,cy,cz)[k]-c0[k])*f_ for k in range(3)]; plate(f'Leg{j}',(.7,y-36,.7),(x,(y+36)/2-.6,z),darks,'Works',ry=yaw)
s.save_later=None
exec(open(here+'/gen_space2.py').read())
