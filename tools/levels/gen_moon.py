# Generates moon/moon_track.tscn. Run from the repo: python3 tools/levels/gen_moon.py "$PWD"
import os,sys,random,bisect
from math import *
here=os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0,here)
G_=open(here+'/gen.py').read(); exec(G_[G_.index('import os,sys'):G_.index('def steering')])
import moonshape as ts
s=Scene(); sc=s.e('Script','res://moon/moon_track.gd'); rs=s.e('Script','res://moon/moon_road.gd'); rc=s.e('Script','res://levels/race.gd'); pd=s.e('Script','res://dummies/player_input.gd'); cc=s.e('Script','res://levels/follow_camera.gd'); dm=s.e('PackedScene','res://dummies/dummy.tscn'); hd=s.e('PackedScene','res://levels/hud.tscn')
bp=s.e('PackedScene','res://levels/boost_pad.tscn'); ks=s.e('Script','res://karts/kart_stats.gd'); lil0=s.e('FontFile','res://menu/fonts/lilita_one.woff2')
G=[s.e('Resource',f'res://karts/stats/{f}.tres') for f in('office_chair','bathtub','shopping_trolley')]
s.n('MoonTrack','Node3D',None,script=sc,garage=f'Array[{ks}]([{", ".join(G)}])')
specks=s.e('Texture2D','res://levels/noise.png'); shaders={}
def shader(name,look='noise',**k):
    if name not in shaders: shaders[name]=s.e('Shader',f'res://{name}.gdshader')
    return s.r('ShaderMaterial',shader=shaders[name],**{'shader_parameter/'+look:specks},**{'shader_parameter/'+a:b for a,b in k.items()})
def col(c): return 'Color(%s, 1)'%', '.join(map(str,c))
def glow(c): return s.r('StandardMaterial3D',shading_mode=0,albedo_color=col(c))
def v2(*a): return 'Vector2(%s)'%', '.join(f'{x:g}' for x in a)
def spans(l): return 'Array[Vector2]([%s])'%', '.join(v2(*x) for x in l)
sky=s.r('Sky',sky_material=shader('moon/sky','specks'),radiance_size=1,process_mode=1)
env=s.r('Environment',background_mode=2,sky=sky,ambient_light_source=2,ambient_light_color='Color(0.62, 0.7, 0.92, 1)',ambient_light_energy=0.42,tonemap_mode=2,tonemap_exposure=1.05,tonemap_white=4.0,glow_enabled='true',glow_intensity=0.6,glow_strength=1.0,glow_bloom=0.0,glow_hdr_threshold=1.1,adjustment_enabled='true',adjustment_contrast=1.06,adjustment_saturation=1.12)
s.n('Environment','WorldEnvironment',environment=env)
SUN=(-34,28)
s.n('Lights','DirectionalLight3D',transform=T(0,20,0,rx=SUN[0],ry=SUN[1]),light_color='Color(1, 0.97, 0.9, 1)',light_energy=1.7,shadow_enabled='true',shadow_blur=1.0,shadow_normal_bias=3.0,shadow_bias=.06,directional_shadow_mode=1,directional_shadow_max_distance=90.0); fill(s,200,.2,(.55,.7,1))
suit=s.mat((.9,.91,.94),0,.75); steel=s.mat((.4,.43,.5),0,.7); dim=s.mat((.16,.17,.21),0,.7); orange=s.mat((.98,.5,.12),0,.7); red=s.mat((.86,.16,.12),0,.6); cold=glow((1.3,1.6,2.0)); CREAM='Color(1, 0.97, 0.9, 1)'
def box_mesh(size,m,_k={}):
    if (size,m) not in _k: _k[size,m]=s.r('BoxMesh',material=m,size=V(*size))
    return _k[size,m]
def look(n,mesh,tr,parent,**k): s.n(n,'MeshInstance3D',parent,transform=tr,mesh=mesh,**k)
def plate(n,size,at,m,parent,ry=0,rx=0,rz=0,**k): look(n,box_mesh(size,m),T(*at,ry=ry,rx=rx,rz=rz),parent,**k)
def ballm(r,m,seg=16): return s.r('SphereMesh',material=m,radius=float(r),height=float(r*2),radial_segments=seg,rings=seg//2)
def cylm(r1,r2,h,m,seg=14,**k): return s.r('CylinderMesh',material=m,top_radius=float(r1),bottom_radius=float(r2),height=float(h),radial_segments=seg,rings=1,**k)
def text(n,t,tr,size,par,c='Color(1, 1, 1, 1)',px=.02,out=0,**k): s.n(n,'Label3D',par,transform=tr,text=f'"{t}"',font=lil0,font_size=size,pixel_size=px,modulate=c,outline_size=out,double_sided='false',**k)
def refs(nodetext,*names): s.nodes[-1]=s.nodes[-1].replace(']\n',' node_paths=PackedStringArray(%s)]\n'%', '.join(f'"{q}"' for q in names),1).rstrip()+'\n'+nodetext+'\n'
# the road
S,LEN=ts.S,ts.LEN; acc=list(ts.ACC); H=ts.handles(); P=ts.P; n=len(P); pts=[]
for i in list(range(n))+[0]: pts+=[*H[i][0],*H[i][1],*P[i]]
cv=s.r('Curve3D',bake_interval=1.0,_data='{\n"points": PackedVector3Array(%s),\n"tilts": PackedFloat32Array(%s)\n}'%(', '.join(f'{x:.5g}' for x in pts),', '.join(['0']*(n+1))),point_count=n+1)
def on(d,side,up=0):
    d%=LEN; i=min(bisect.bisect_right(acc,d)-1,len(S)-1); a,b=S[i],S[(i+1)%len(S)]; f=(d-acc[i])/(acc[i+1]-acc[i]); p=[a[k]+(b[k]-a[k])*f for k in range(3)]
    dx,dz=b[0]-a[0],b[2]-a[2]; h=hypot(dx,dz); return (p[0]-dz/h*side,p[1]+up,p[2]+dx/h*side),atan2(-dx,-dz)*180/pi
def slope(d,l=4): return atan2(on(d+l/2,0)[0][1]-on(d-l/2,0)[0][1],l)*180/pi
def bend(d): return (on(d+15,0)[1]-on(d-15,0)[1]+180)%360-180
def where(a,b,z): return min((a+k*.25 for k in range(int((b-a)*4))),key=lambda d:abs(on(d,0)[0][2]-z))
JF,JT=round(where(935,1000,ts.RIFT_Z-14),1),round(where(960,1030,ts.RIFT_Z+14),1)
MA,MB=705.0,805.0
LEFT_OPEN=[(18,118),(236,352),(420,560),(MA+3,MB-3),(1322,1350)]; RIGHT_OPEN=[(140,300),(372,520),(640,680),(MA+3,MB-3),(1130,1158),(1395,1425)]
print('length',LEN,'jump',JF,JT)
sun_=(sin(SUN[1]*pi/180)*cos(SUN[0]*pi/180),-sin(SUN[0]*pi/180),cos(SUN[1]*pi/180)*cos(SUN[0]*pi/180))
land=shader('moon/ground',sun=V(*sun_)); road_=dict(mine=v2(MA,MB),slabs_to=130.0,slabs_from=1430.0)
s.n('Road','Path3D',curve=cv,script=rs,road_material=shader('moon/road',**road_),kerb_material=shader('moon/road',is_kerb='true',**road_),sidewalk_material=shader('moon/road',**road_),bank_material=land,wall_material=shader('moon/wall'),underside_material=steel,led_material=cold,jump_from=JF,jump_to=JT,ramp_height=1.9,
    left_openings=spans(LEFT_OPEN),right_openings=spans(RIGHT_OPEN))
# the ground
xs,zs,GH=ts.grid()
def gy(x,z): return float(ts.ground(x,z))
line=[(x,ts.FONDUE,float(ts.rift_z(x))) for x in [ts.RIFT_FROM-ts.RIFT_HALF-3+i*4.0 for i in range(int((ts.RIFT_TO-ts.RIFT_FROM+2*ts.RIFT_HALF+6)/4)+1)]]
s.n('Ground','Node3D',script=s.e('Script','res://moon/moon_ground.gd'),heights='PackedFloat32Array(%s)'%', '.join(f'{round(float(v),4):g}' for v in GH.ravel()),columns=len(xs),step=ts.STEP,**{'from':v2(ts.X0,ts.Z0)},peak=v2(9999,9999),paint=land,lava_line='PackedVector3Array(%s)'%', '.join(f'{v:.5g}' for p in line for v in p),lava_half=ts.RIFT_HALF+3)
xs,zs,FH=ts.far_grid()
s.n('Outskirts','Node3D','Ground',script=s.e('Script','res://moon/moon_outskirts.gd'),heights='PackedFloat32Array(%s)'%', '.join(f'{v:.2f}' for v in FH.ravel()),columns=len(xs),step=ts.FAR_STEP,**{'from':v2(xs[0],zs[0])},paint=land,hole=f'Rect2({ts.X0}, {ts.Z0}, {ts.X1-ts.X0}, {ts.Z1-ts.Z0})')
# what throws people back out: the crack, and the far side of the moon
nets=s.e('Script','res://tropics/sea_net.gd')
s.n('Edge','Area3D',transform=T(0,-75,0),collision_layer=0,collision_mask=14,script=nets); refs('road = NodePath("../Road")','road'); s.n('Shape','CollisionShape3D','Edge',shape=s.r('BoxShape3D',size=V(3000,30,3000))); s.n('Net','MeshInstance3D','Edge',visible='false'); sound(s,'Sound','boing','Edge',far=2000,size=700)
s.n('Lava','Area3D',collision_layer=0,collision_mask=14,script=nets,is_lava='true',counts_as='"fondues"'); refs('road = NodePath("../Road")','road')
for i in range(0,len(line)-2,2):
    a,b=line[i],line[i+2]; yaw=atan2(-(b[0]-a[0]),-(b[2]-a[2]))*180/pi
    s.n(f'Shape{i}','CollisionShape3D','Lava',transform=T((a[0]+b[0])/2,ts.FONDUE-1.2,(a[2]+b[2])/2,ry=yaw),shape=s.r('BoxShape3D',size=V(2*ts.RIFT_HALF+6,2.6,dist(a,b)+1)))
s.n('Net','MeshInstance3D','Lava',cast_shadow=0); sound(s,'Sound','splat','Lava',-2,2000,600)
# the mine
cheese=shader('moon/cheese')
s.n('Mine','StaticBody3D',script=s.e('Script','res://moon/cheese_mine.gd'),**{'from':MA,'to':MB},material=cheese); refs('road = NodePath("../Road")','road')
s.n('MineWorks','Node3D'); warm=glow((2.0,1.3,.5))
for i in range(6):
    d=MA+2+(MB-MA-4)*i/5; p,r=on(d,0); s.n(f'Rib{i}','Node3D','MineWorks',transform=T(*p,ry=r)); g=f'MineWorks/Rib{i}'
    for q_,sx in(('L',-1),('R',1)): plate('Post'+q_,(.5,6.2,.5),(sx*10.95,1.9,0),steel,g); plate('Slope'+q_,(.45,4.7,.45),(sx*9.3,6.4,0),steel,g,rz=sx*43); plate('Lamp'+q_,(.24,.24,2.2),(sx*10.62,3.2,0),warm,g)
    plate('Bar',(15.0,.5,.5),(0,8.0,0),steel,g); plate('Top',(3.0,.2,.4),(0,7.66,0),warm,g)
s.n('Mice','Node3D',script=s.e('Script','res://moon/mice.gd'),places='Array[float]([%s])'%', '.join(map(str,(722.0,740.0,760.0,778.0,792.0))),widest=13.6,counts_as='"mice"',hole_material=glow((.05,.025,.01))); refs('road = NodePath("../Road")','road')
s.n('Saucers','Node3D',script=s.e('Script','res://moon/saucers.gd'),zones=spans([(150,268),(590,680),(1270,1390)]),mine=v2(MA,MB)); refs('road = NodePath("../Road")','road')
# the golfer
GOLF=(70,20); gz=gy(*GOLF)
s.n('Golfer','Node3D',transform=T(GOLF[0],gz,GOLF[1],ry=180),script=s.e('Script','res://moon/moon_golfer.gd'),zone=v2(1125,1200),acorn_mesh=s.r('SphereMesh',material=s.r('ShaderMaterial',shader=s.e('Shader','res://golf/ball.gdshader')),radius=.8,height=1.6,radial_segments=20,rings=10),shadow_material=s.r('ShaderMaterial',shader=s.e('Shader','res://treehouse/acorn_shadow.gdshader'))); refs('road = NodePath("../Road")\nground = NodePath("../Ground")','road','ground'); s.n('Thrower','Node3D','Golfer')
s.n('GolferBody','StaticBody3D','Golfer'); s.n('Shape','CollisionShape3D','Golfer/GolferBody',transform=T(-2.8,2.6,0),shape=s.r('BoxShape3D',size=V(2,5.4,2)))
# crates, ramps, pads and things to knock about
s.n('ItemCrates','Node3D'); ic=s.e('PackedScene','res://items/item_crate.tscn'); q=0
for d in(205,345,520,672,850,1090,1222,1345,1440):
    for sd in(-5.4,-1.8,1.8,5.4): (x,y,z),_r=on(d,sd); s.n(f'Crate{q}',None,'ItemCrates',inst=ic,transform=T(x,y,z)); q+=1
s.n('Bumps','Node3D'); rmp=s.e('PackedScene','res://levels/ramp.tscn')
for i,(d,sd) in enumerate(((128,-3.2),(128,3.2),(560,3.2),(1300,2.6))):
    (x,y,z),r=on(d,sd); s.n(f'Ramp{i}',None,'Bumps',inst=rmp,transform=Tt(x,y,z,slope(d+3,6),r))
    if i<3: (a,b,c),_=on(d+19,sd,3.6); s.n(f'Crate{q}',None,'ItemCrates',inst=ic,transform=T(a,b,c)); q+=1
s.n('BoostPads','Node3D')
for i,(d,sd) in enumerate(((46,-3.4),(46,3.4),(262,3),(400,-3),(575,-3),(690,3),(830,-3.2),(1112,3),(1245,-3.2),(1372,3.2),(1490,0))): (x,y,z),r=on(d,sd,.01); s.n(f'Pad{i}',None,'BoostPads',inst=bp,transform=Tt(x,y,z,slope(d),r))
s.n('Props','Node3D'); bb=s.e('PackedScene','res://moon/golf_ball.tscn'); k=0
for d,sd in((30,14),(62,15),(84,13),(108,-5.5),(155,-14),(176,5.5),(232,-15),(268,14),(322,5),(430,5.5),(452,-13),(478,-5),(500,14),(545,13.5),(630,5.2),(900,-5.5),(1080,5.4),(1140,3),(1175,-4),(1210,5),(1332,13),(1410,-13.5),(1470,5.4)):
    (x,y,z),_=on(d,sd); y=(y+.14 if abs(sd)<10.5 else gy(x,z))+.8; s.n(f'Ball{k}',None,'Props',inst=bb,transform=T(x,y,z,ry=k*47,rx=k*31)); k+=1
ws=s.e('Script','res://items/weapon_spot.gd'); s.n('Weapons','Node3D')
for q_,(k_,(d,sd)) in enumerate(((21,(190,8.4)),(19,(360,-8.4)),(18,(600,8.4)),(16,(870,8.4)),(19,(1075,-8.4)),(15,(1260,8.4)),(21,(1460,8.4)))): (x,y,z),_=on(d,sd,.5); s.n(f'Spot{q_}','Marker3D','Weapons',transform=T(x,y,z),script=ws,kind=k_,seconds=25.0)
# gates over the road
s.n('Gantries','Node3D')
for i,(g,d,t1) in enumerate((('Start',0,'LUNAR IMPACT'),('Crater',352,'BIG CRATER'),('Mine',MA-14,'CHEESE MINE'),('Jump',JF-62,'FONDUE JUMP'),('Golf',1112,'DRIVING RANGE'),('Base',1436,'MOON BASE'))):
    (x,y,z),r=on(d,0); s.n(g,'Node3D','Gantries',transform=T(x,y,z,ry=r)); g='Gantries/'+g
    for q_,sx in(('L',-11.45),('R',11.45)): look('Post'+q_,cylm(.32,.42,10.6,suit,14),T(sx,3.2,0),g); look('Band'+q_,cylm(.46,.46,.7,orange,14),T(sx,3.4,0),g); look('Cap'+q_,ballm(.52,orange,14),T(sx,8.6,0),g)
    for j,y_ in enumerate((5.75,8.15)): look(f'Bar{j}',cylm(.14,.14,22.8,steel,10),T(0,y_,0,rz=90),g)
    plate('Board',(15.4,1.85,.3),(0,6.95,.12),dim,g); plate('Edge',(15.9,2.25,.2),(0,6.95,.03),orange,g); text('Title',t1,T(0,6.95,.285),100,g,CREAM,px=.0155,out=16)
    for j in(-1,1): look(f'Light{j}',ballm(.34,cold,12),T(j*9.7,6.95,0),g); plate(f'Rod{j}',(.12,2.4,.12),(j*9.7,6.95,0),steel,g)
s.n('Arrows','Node3D'); ab=0; d=60
while d<LEN-30:
    b=bend(d)
    if abs(b)>30 and all(abs(bend(d+e))<=abs(b)+.01 for e in range(-24,25,3)):
        for e in(-14,0,14):
            side=(1 if b>0 else -1)*10.25; (x,y,z),r=on(d+e,side,2.0)
            if any(a_-2<(d+e)%LEN<b_+2 for a_,b_ in(RIGHT_OPEN if side>0 else LEFT_OPEN)): continue
            q_=f'Board{ab}'; ab+=1
            s.n(q_,'Node3D','Arrows',transform=T(x,y,z,ry=r+(1 if b>0 else -1)*-38)); plate('Back',(3.4,1.4,.14),(0,0,0),red,'Arrows/'+q_); plate('Pole',(.16,2.8,.16),(0,-.85,-.13),steel,'Arrows/'+q_); text('Text','<<<' if b>0 else '>>>',T(0,.05,.1),110,'Arrows/'+q_,CREAM)
        d+=40
    d+=3
# whoever lives here
s.nodes.append('[node name="Crowd" type="Node3D" parent="." node_paths=PackedStringArray("road", "race")]\n'+f'script = {s.e("Script","res://people/crowd.gd")}\nroad = NodePath("../Road")\nrace = NodePath("../Race")\n')
WK=[s.e('PackedScene',f'res://{q_}.tscn') for q_ in('space/bowl_head','space/bucket_head','people/inspector')]; q=0
def person(kind,d,sd):
    global q
    (x,y,z),r=on(d,sd,.16); s.n(f'Person{q}',None,'Crowd',inst=WK[kind],transform=T(x,y,z,ry=r+(90 if sd>0 else -90))); q+=1
for ci,(d,many_) in enumerate(((34,3),(72,2),(104,3),(180,2),(300,2),(505,2),(650,2),(835,2),(905,2),(1095,2),(1180,2),(1290,2),(1385,2),(1450,3),(1500,3))):
    for i in range(many_): person((ci+i)%2,d+(i-(many_-1)/2)*1.9,8.7*(-1)**i)
person(2,1130,8.7); person(2,240,-8.7)
tail=G_[G_.index("s.n('Karts','Node3D')"):G_.index("s.save('levels/lab_track.tscn')")]; exec(tail)
s.nodes=[q_.replace('camera = NodePath("../RaceCamera")','track_name = "Lunar Impact"\ncamera = NodePath("../RaceCamera")').replace('far = 750.0','far = 900.0') for q_ in s.nodes]
s.save('moon/moon_track.tscn')
# a golf ball that has been hit too far
s=Scene(); s.n('GolfBall','RigidBody3D',None,script=s.e('Script','res://levels/loose_thing.gd'),collision_layer=32,collision_mask=63,mass=2.2,linear_damp=.15,angular_damp=.5,physics_material_override=s.r('PhysicsMaterial',friction=.6,bounce=.7)); s.nodes[-1]=s.nodes[-1].replace('type="RigidBody3D"]','type="RigidBody3D" groups=["props"]]')
s.n('Mesh','MeshInstance3D',mesh=s.r('SphereMesh',radius=.8,height=1.6,radial_segments=20,rings=10,material=s.r('ShaderMaterial',shader=s.e('Shader','res://golf/ball.gdshader')))); s.n('Shape','CollisionShape3D',shape=s.r('SphereShape3D',radius=.8)); sound(s,'Knock','ball',far=40); s.save('moon/golf_ball.tscn')
