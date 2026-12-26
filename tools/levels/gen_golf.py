# Generates golf/golf_track.tscn. Run from the repo: python3 ../gen_golf.py "$PWD"
import os,sys,random,bisect
from math import *
here=os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0,here)
G_=open(here+'/gen.py').read(); exec(G_[G_.index('import os,sys'):G_.index('def steering')])
import golfshape as ts
W_={'specks':None}
s=Scene(); sc=s.e('Script','res://golf/golf_track.gd'); rs=s.e('Script','res://levels/track_road.gd'); rc=s.e('Script','res://levels/race.gd'); pd=s.e('Script','res://dummies/player_input.gd'); cc=s.e('Script','res://levels/follow_camera.gd'); dm=s.e('PackedScene','res://dummies/dummy.tscn'); hd=s.e('PackedScene','res://levels/hud.tscn')
bp=s.e('PackedScene','res://levels/boost_pad.tscn'); ks=s.e('Script','res://karts/kart_stats.gd'); lil0=s.e('FontFile','res://menu/fonts/lilita_one.woff2')
G=[s.e('Resource',f'res://karts/stats/{f}.tres') for f in('office_chair','bathtub','shopping_trolley')]
s.n('GolfTrack','Node3D',None,script=sc,garage=f'Array[{ks}]([{", ".join(G)}])')
specks=s.e('Texture2D','res://levels/noise.png')
def shader(name,**k): return s.r('ShaderMaterial',shader=s.e('Shader',f'res://golf/{name}.gdshader'),**{'shader_parameter/specks':specks},**{'shader_parameter/'+a:b for a,b in k.items()})
def col(c): return 'Color(%s, 1)'%', '.join(map(str,c))
sky=s.r('Sky',sky_material=shader('sky'),radiance_size=1,process_mode=1)
env=s.r('Environment',background_mode=2,sky=sky,ambient_light_source=2,ambient_light_color='Color(0.72, 0.82, 1, 1)',ambient_light_energy=0.55,tonemap_mode=2,tonemap_exposure=1.08,tonemap_white=4.0,glow_enabled='true',glow_intensity=0.6,glow_strength=1.0,glow_bloom=0.02,glow_hdr_threshold=1.05,adjustment_enabled='true',adjustment_contrast=1.05,adjustment_saturation=1.12,fog_enabled='true',fog_light_color='Color(0.66, 0.8, 0.92, 1)',fog_density=0.0011,fog_sky_affect=0.0)
s.n('Environment','WorldEnvironment',environment=env)
s.n('Lights','DirectionalLight3D',transform=T(0,20,0,rx=-48,ry=35),light_color='Color(1, 0.94, 0.8, 1)',light_energy=1.35,shadow_enabled='true',shadow_blur=1.3,shadow_normal_bias=3.0,shadow_bias=.06,directional_shadow_mode=1,directional_shadow_max_distance=90.0); fill(s,-140,.25,(.8,.9,1))
timber=shader('timber',is_bumper='true'); beam=shader('timber',wood=col((.5,.28,.13))); plank=shader('timber',wood=col((.72,.5,.3)),plank_length=3.0); redwood=shader('timber',wood=col((.62,.16,.1)),plank_length=4.0); white=shader('timber',wood=col((.92,.9,.84)),plank_length=5.0)
ps=s.e('Shader','res://levels/panels.gdshader')
def panels(c,size,**k): return s.r('ShaderMaterial',shader=ps,**{'shader_parameter/paint':col(c),'shader_parameter/panel_size':'Vector2(%s, %s)'%size},**{'shader_parameter/'+a:b for a,b in k.items()})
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
def ballm(r,m,seg=20): return s.r('SphereMesh',material=m,radius=float(r),height=float(r*2),radial_segments=seg,rings=seg//2)
def cylm(r1,r2,h,m,seg=16,**k): return s.r('CylinderMesh',material=m,top_radius=float(r1),bottom_radius=float(r2),height=float(h),radial_segments=seg,rings=1,**k)
def text(n,t,tr,size,par,c='Color(1, 1, 1, 1)',px=.02,out=0): s.n(n,'Label3D',par,transform=tr,text=f'"{t}"',font=lil0,font_size=size,pixel_size=px,modulate=c,outline_size=out,double_sided='false')
X0,X1,Z0,Z1=-308,308,-272,272; W,D=X1-X0,Z1-Z0; GY=-.4
block('Floor',(W,1,D),(0,GY-.5,0),shader('ground'))
fence=panels((.42,.66,.76),(5,60),join_width=.12,dirt=.25,shine=.1); post=panels((.9,.92,.9),(3,3),join_width=.0,dirt=.1)
for n,at,size in(('North',(0,13,Z0),(W,28,2)),('South',(0,13,Z1),(W,28,2)),('West',(X0,13,0),(2,28,D)),('East',(X1,13,0),(2,28,D))):
    block('Wall'+n,size,at,fence); o=1.3*(1 if n in('North','West') else -1); g=[at[0],0,at[2]]
    for i,y in enumerate((3.5,22)): block(f'Rail{n}{i}',(size[0] if size[0]>2 else .7,1.6,size[2] if size[2]>2 else .7),(at[0]+(o if size[0]==2 else 0),y,at[2]+(o if size[2]==2 else 0)),post,solid=False)
# the road
H=ts.handles(); P=ts.P; n=len(P); pts=[]
for i in list(range(n))+[0]: pts+=[*H[i][0],*H[i][1],*P[i]]
cv=s.r('Curve3D',bake_interval=1.0,_data='{\n"points": PackedVector3Array(%s),\n"tilts": PackedFloat32Array(%s)\n}'%(', '.join(f'{x:.5g}' for x in pts),', '.join(['0']*(n+1))),point_count=n+1)
S=ts.sample(); acc=[0]
for i in range(1,len(S)+1): acc.append(acc[-1]+dist(S[i-1],S[i%len(S)]))
LEN=acc[-1]; LF,LT=ts.at(ts.NA),ts.at(ts.NA+len(ts.LP)-1)
def on(d,side,up=0):
    d%=LEN; i=min(bisect.bisect_right(acc,d)-1,len(S)-1); a,b=S[i],S[(i+1)%len(S)]; f=(d-acc[i])/(acc[i+1]-acc[i]); p=[a[k]+(b[k]-a[k])*f for k in range(3)]
    dx,dz=b[0]-a[0],b[2]-a[2]; h=hypot(dx,dz); return (p[0]-dz/h*side,p[1]+up,p[2]+dx/h*side),atan2(-dx,-dz)*180/pi
def slope(d,l=4): return atan2(on(d+l/2,0)[0][1]-on(d-l/2,0)[0][1],l)*180/pi
JF,JT=2097.0,2119.0; BALLS=((190,1,0.0),(1645,-1,1.3),(2235,1,2.1)); OW=3.4
print('length',LEN,'loop',LF,LT)
s.n('Road','Path3D',curve=cv,script=rs,road_material=shader('felt'),kerb_material=s.r('ShaderMaterial',shader=s.e('Shader','res://levels/kerb.gdshader'),**{'shader_parameter/dark':V(.75,.33,.2),'shader_parameter/light':V(.88,.84,.74)}),sidewalk_material=panels((.72,.5,.38),(2,1),join_width=.05,dirt=.3),bank_material=panels((.2,.36,.09),(40,40),join_width=0,dirt=.4,shine=0),wall_material=timber,underside_material=plank,led_material=s.r('StandardMaterial3D',shading_mode=0,albedo_color='Color(1.35, 1.1, 0.6, 1)'),loop_from=round(LF,1),loop_to=round(LT,1),jump_from=JF,jump_to=JT,openings='Array[Vector2]([%s])'%', '.join(f'Vector2({d-OW}, {d+OW})' for d,_,_ in BALLS))
# sand
s.n('SandTraps','Node3D'); st=s.e('Script','res://golf/sand_trap.gd'); sand=shader('sand')
SAND=((108,3.9,3.1,9),(148,-3.9,3.1,9),(655,-3.6,3.3,10),(870,3.7,3.2,9),(1120,-3.9,3,8),(1395,3.9,3,9),(1800,-3.6,3.3,9),(1950,3.8,3.1,9),(2275,-3.6,3.3,10))
for i,(d,sd,hw,hl) in enumerate(SAND):
    s.nodes.append(f'[node name="Trap{i}" type="Node3D" parent="SandTraps" node_paths=PackedStringArray("road")]\nscript = {st}\nroad = NodePath("../../Road")\nalong = {float(d)}\nside = {sd}\nhalf_width = {float(hw)}\nhalf_length = {float(hl)}\nmaterial = {sand}\n')
puff(s,'Spray','.',(.86,.68,.4),14,.6,.32,2.5,5.5,38,(0,-9,0))
# rolling balls: a wooden lane on each side, a hut at each end
bc=s.e('Script','res://golf/ball_crossing.gd'); s.n('Balls','Node3D'); ball_mat=s.e('Material','res://golf/ball.tres'); bigball=ballm(2.1,ball_mat,40); R=26.0; roof=panels((.75,.16,.12),(1.6,1.0),join_width=.07,dirt=.2); darkm=s.r('StandardMaterial3D',shading_mode=0,albedo_color='Color(0.02, 0.02, 0.025, 1)')
for i,(d,way,delay) in enumerate(BALLS):
    (x,y,z),r=on(d,0); g=f'Crossing{i}'; s.n(g,'Node3D','Balls',transform=T(x,y,z,ry=r),script=bc,reach=R,way=float(way),delay=delay,ball_mesh=bigball); g='Balls/'+g
    for q,sg in(('L',-1),('R',1)):
        h=y-GY+.3; block('Lane'+q,(R-10+4,h,2*OW),(sg*(10.4+(R-10+4)/2),-h/2-.03,0),plank,parent=g)
        for e in(-1,1): block(f'Edge{q}{e+1}',(R-10,.8,.4),(sg*(10.6+(R-10)/2),.3,e*(OW+.2)),beam,parent=g); block(f'Post{q}{e+1}',(1.0,2.2,1.0),(sg*10.45,.9,e*(OW+.45)),white,parent=g)
        for e in(-1,1): block(f'HutSide{q}{e+1}',(8,6.4,1.2),(sg*(R+3),3.0-(y-GY)/2,e*(OW+.4)),white,parent=g)
        block('HutBack'+q,(1,6.4,2*OW+2),(sg*(R+6.6),3.0-(y-GY)/2,0),white,parent=g)
        look('Dark'+q,box_mesh((.1,5.4,2*OW),darkm),T(sg*(R+1.2),2.6,0),g)
        look('Roof'+q,s.r('PrismMesh',material=roof,size=V(2*OW+4,3.2,9.6)),T(sg*(R+3),7.6-(y-GY)/2,0,ry=90),g)
    for sg in(-1,1): text(f'Sign{sg+1}','FORE!',T(sg*10.45,2.9,OW+1.0),90,g,'Color(1, 0.95, 0.85, 1)',out=24)
# crates, pads and coins
s.n('ItemCrates','Node3D'); ic=s.e('PackedScene','res://items/item_crate.tscn'); q=0
for d in(235,395,760,1010,1290,1490,1740,2005,2325):
    for sd in(-5.4,-1.8,1.8,5.4):
        (x,y,z),_r=on(d,sd); s.n(f'Crate{q}',None,'ItemCrates',inst=ic,transform=T(x,y,z)); q+=1
RAMPS=((935,0),(1345,-3.4),(2395,3))
s.n('Bumps','Node3D'); rmp=s.e('PackedScene','res://levels/ramp.tscn')
for i,(d,sd) in enumerate(RAMPS):
    (x,y,z),r=on(d,sd); s.n(f'Ramp{i}',None,'Bumps',inst=rmp,transform=Tt(x,y,z,slope(d+3,6),r))
    for x_ in(-1.2,1.2): (a,b,c),_=on(d+15,sd+x_,2.3); s.n(f'Crate{q}',None,'ItemCrates',inst=ic,transform=T(a,b,c)); q+=1
s.n('BoostPads','Node3D')
PADS=((60,-3.5),(405,-2.2),(405,2.2),(810,-3),(1040,3.4),(1075,-3.4),(1225,3),(1445,-3),(1700,3.5),(1870,3.5),(JF-27,-1.9),(JF-27,1.9),(2190,3.4),(2430,-3.5))
for i,(d,sd) in enumerate(PADS): (x,y,z),r=on(d,sd,.01); s.n(f'Pad{i}',None,'BoostPads',inst=bp,transform=Tt(x,y,z,slope(d),r))
# loose things: tees and balls
s.n('Props','Node3D'); tee=s.e('PackedScene','res://golf/tee.tscn'); lb=s.e('PackedScene','res://golf/loose_ball.tscn'); k=0
def prop(w,d,sd):
    global k; (x,y,z),r=on(d,sd,.03 if abs(sd)<7.4 else .17); s.n(f'Prop{k}',None,'Props',inst=w,transform=T(x,y,z)); k+=1
for i in range(7): prop(tee,275+i*8,-3 if i%2 else 3)
for i in range(6): prop(tee,815+i*7,4.5)
for i in range(7): prop(tee,1165+i*9,3 if i%2 else -3)
for i in range(6): prop(tee,1900+i*7,-4.4)
for i in range(6): prop(tee,2345+i*7,3.4 if i%2 else -3.4)
for d,sd in RAMPS:
    for i in range(3):
        for x in(-1,1): prop(tee,d-9-i*4,sd+x*(3.1+i*.7))
rnd=random.Random(11)
for d in(80,330,600,985,1265,1540,1720,1850,2165,2300):
    for i in range(3): prop(lb,d+i*2.2,(-6,-3,0,3,5.5)[rnd.randrange(5)]+rnd.uniform(-.8,.8))
# weapons off the beaten track
ws=s.e('Script','res://items/weapon_spot.gd'); s.n('Weapons','Node3D')
for q_,(k_,at) in enumerate(((19,on(300,8.2,.5)[0]),(19,on(1180,-8.2,.5)[0]),(18,on(1930,8.2,.5)[0]),(18,(0,.1,-140)),(21,on(700,-8.2,.5)[0]),(21,(60,.1,130)),(15,(-150,.1,-110)))): s.n(f'Spot{q_}','Marker3D','Weapons',transform=T(*at),script=ws,kind=k_,seconds=25.0)
# the pond under the jump
(px,_,pz),pr=on((JF+JT)/2,0); PW,PL=34.0,27.0; m=28
hull=', '.join(f'{PW*cos(2*pi*i/m):.3g}, {h}, {PL*sin(2*pi*i/m):.3g}' for i in range(m) for h in(-.6,1.0))
s.n('Pond','Area3D',transform=T(px,.12,pz,ry=pr),collision_layer=0,collision_mask=14); s.nodes[-1]=s.nodes[-1].replace('type="Area3D" parent="."]','type="Area3D" parent="." node_paths=PackedStringArray("road")]')+f'\nscript = {s.e("Script","res://levels/bounce_net.gd")}\nroad = NodePath("../Road")\nis_wet = true\n'
s.n('Shape','CollisionShape3D','Pond',shape=s.r('ConvexPolygonShape3D',points=f'PackedVector3Array({hull})'))
disc=cylm(1,1,.02,shader('water'),56,cap_bottom='false')
s.n('Net','MeshInstance3D','Pond',transform=T(0,0,0).replace('Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1','Transform3D(%g, 0, 0, 0, 1, 0, 0, 0, %g'%(PW+1,PL+1)),mesh=disc,cast_shadow=0)
s.n('Sound','AudioStreamPlayer3D','Pond',stream=s.e('AudioStream','res://sounds/splash.wav'),unit_size=18.0,max_distance=90.0)
rockm=[panels(c_,(50,50),join_width=0,dirt=.55,shine=.05) for c_ in((.55,.53,.5),(.62,.56,.48),(.46,.47,.48))]; rock_mesh=[ballm(1,m_,9) for m_ in rockm]; rs_=s.r('SphereShape3D',radius=1.0)
def rock(n_,at,sz,par,solid=True,sq=.7):
    ry=rnd.uniform(0,6.28); c_,s_=cos(ry)*sz,sin(ry)*sz*1.0; tr='Transform3D(%.3g, 0, %.3g, 0, %.3g, 0, %.3g, 0, %.3g, %.4g, %.4g, %.4g)'%(c_*1.25,s_,sz*sq,-s_*1.25,c_,*at)
    s.n(n_,'MeshInstance3D',par,transform=tr,mesh=rnd.choice(rock_mesh))
    if solid: s.n(n_+'Body','StaticBody3D',par,transform=T(*at)); s.n('Shape','CollisionShape3D',par+'/'+n_+'Body',shape=s.r('SphereShape3D',radius=round(sz*.85,2)))
s.n('Shore','Node3D','Pond')
for i in range(44):
    a=2*pi*i/44+rnd.uniform(-.03,.03); rock(f'Rock{i}',((PW+1.2)*cos(a),-.3,(PL+1.2)*sin(a)),rnd.uniform(1.5,3.0),'Pond/Shore')
lily=s.mat((.12,.42,.12)); pink=s.mat((.95,.5,.7))
for i,(x,z,r_) in enumerate(((-18,14,2.4),(-22,9,1.7),(16,-17,2.2),(21,-12,1.6),(24,8,2.6),(-9,20,1.8),(6,-21,2))): look(f'Lily{i}',cylm(r_,r_,.12,lily,20),T(x,.06,z),'Pond/Shore'); (i%2==0) and look(f'Bloom{i}',ballm(.6,pink,10),T(x+.3,.4,z),'Pond/Shore')
# the windmill
WM=722; (x,y,z),r=on(WM,0); s.n('Windmill','Node3D',transform=T(x,y,z,ry=r),script=s.e('Script','res://golf/windmill.gd')); g='Windmill'
for q_,sx in(('L',-1),('R',1)): block('Pier'+q_,(6,11,13),(sx*14.2,5,-8),white,parent=g); look('Foot'+q_,box_mesh((7,2,14),beam),T(sx*14.2,.2,-8),g)
block('Lintel',(34.4,3.2,13),(0,11.2,-8),beam,parent=g)
look('Tower',cylm(8,13,17,white,8),T(0,21,-8,ry=22.5),g); look('Collar',cylm(9.4,9.4,1.2,beam,8),T(0,29.4,-8,ry=22.5),g); look('Cap',cylm(.3,10,8,roof,8),T(0,34,-8,ry=22.5),g); look('Bobble',ballm(1.1,s.mat((.98,.78,.1)),12),T(0,38.6,-8),g)
s.n('TowerBody','StaticBody3D',g,transform=T(0,21,-8)); s.n('Shape','CollisionShape3D',g+'/TowerBody',shape=s.r('CylinderShape3D',height=17.0,radius=10.0))
for i,(wx,wy) in enumerate(((-4.4,24.8),(4.4,24.8))): look(f'Window{i}',box_mesh((2.4,3,.4),beam),T(wx,wy,1.1-.2,rx=-16),g); look(f'Glass{i}',box_mesh((1.8,2.4,.5),s.r('StandardMaterial3D',shading_mode=0,albedo_color='Color(1.3, 1.0, 0.5, 1)')),T(wx,wy,1.1-.2,rx=-16),g)
s.n('Blades','Node3D',g,transform=T(0,16.5,4.6)); bl=g+'/Blades'; look('Hub',ballm(1.7,s.mat((.98,.78,.1)),16),T(0,0,0),bl); look('Axle',cylm(.8,.8,6,beam,10),T(0,0,-2.8,rx=90),bl)
sail=s.r('StandardMaterial3D',albedo_color='Color(0.88, 0.2, 0.14, 1)',roughness=0.85); sail2=s.r('StandardMaterial3D',albedo_color='Color(0.95, 0.92, 0.85, 1)',roughness=0.85)
for i in range(4):
    b=f'Blade{i}'; s.n(b,'Node3D',bl,transform=T(0,0,0,rz=i*90)); b=bl+'/'+b
    look('Spar',box_mesh((16.4,.5,.4),beam),T(8.2,0,0),b)
    for j in range(4): look(f'Sail{j}',box_mesh((3.0,3.6,.16),sail if j%2 else sail2),T(4.9+j*3.1,0,.1),b)
    for j in(-1,1): look(f'Rim{j+1}',box_mesh((12.8,.28,.34),beam),T(9.7,j*1.85,.05),b)
# the two holes
s.n('Pipes','Node3D'); pipe=s.r('StandardMaterial3D',albedo_color='Color(0.95, 0.95, 0.92, 1)',roughness=0.35,cull_mode=2); pipe_in=s.r('StandardMaterial3D',shading_mode=0,albedo_color='Color(0.03, 0.04, 0.04, 1)',cull_mode=1)
def exit_pipe(n_,d,band):
    (x,y,z),r=on(d,0,4.6); g='Pipes/'+n_; s.n(n_,'Node3D','Pipes',transform=T(x,y,z,ry=r))
    look('Tube',cylm(2.1,2.1,9,pipe,28,cap_top='false',cap_bottom='false'),T(0,0,4.6,rx=90),g); look('Inside',cylm(2.02,2.02,8.9,pipe_in,28,cap_top='false',cap_bottom='true'),T(0,0,4.6,rx=-90),g)
    look('Lip',s.r('TorusMesh',material=band,inner_radius=1.95,outer_radius=2.55,rings=28,ring_segments=10),T(0,0,.1,rx=90),g)
    for j in range(3): look(f'Ring{j}',cylm(2.16,2.16,.9,band,28),T(0,0,2.2+j*2.6,rx=90),g)
    look('Elbow',ballm(2.1,pipe,24),T(0,0,9.1),g); look('Down',cylm(2.1,2.1,14,pipe,24),T(7.0,0,9.1,rz=90),g); look('Elbow2',ballm(2.1,pipe,24),T(14,0,9.1),g); h=y-GY+.5; look('Drop',cylm(2.1,2.1,h,pipe,24),T(14,-h/2,9.1),g)
    for sx in(-1,1): look(f'Leg{sx+1}',box_mesh((.5,round(y-on(d,0)[0][1]+.6,2),.5),beam),T(sx*9.6,-2.2,2),g)
    look('Cross',box_mesh((19.7,.5,.5),beam),T(0,-2.35,2),g); return g
green_=s.mat((.1,.62,.2),0,.5); red_=s.mat((.82,.12,.1),0,.5)
CUP=1565; e1=exit_pipe('Ahead',1775,green_); e2=exit_pipe('Behind',1425,red_)
s.nodes.append('[node name="Cups" type="Node3D" parent="." node_paths=PackedStringArray("road", "cups", "exits")]\n'+f'script = {s.e("Script","res://golf/cups.gd")}\nroad = NodePath("../Road")\ncups = [NodePath("Left"), NodePath("Right")]\nexits = [NodePath("../Pipes/Ahead"), NodePath("../Pipes/Behind")]\n')
holem=s.r('ShaderMaterial',shader=s.e('Shader','res://golf/hole.gdshader')); hole_mesh=cylm(1,1,.001,holem,40,cap_bottom='false'); lip=s.r('TorusMesh',material=s.mat((.95,.95,.92),0,.4),inner_radius=1.72,outer_radius=1.96,rings=40,ring_segments=8)
for n_,sd in(('Left',-4.1),('Right',4.1)):
    (x,y,z),r=on(CUP,sd); s.n(n_,'Node3D','Cups',transform=Tt(x,y,z,slope(CUP),r)); g='Cups/'+n_
    s.n('Hole','MeshInstance3D',g,transform='Transform3D(1.8, 0, 0, 0, 1.8, 0, 0, 0, 1.8, 0, 0.03, 0)',mesh=hole_mesh,cast_shadow=0); look('Lip',lip,T(0,.02,0),g,cast_shadow=0)
    s.n('Pole','Node3D',g,transform=T(0,0,-1.9)); look('Stick',cylm(.09,.09,8.4,s.mat((.95,.95,.92)),8),T(0,4.2,0),g+'/Pole')
    look('Flag',box_mesh((4.3,1.9,.06),s.r('StandardMaterial3D',albedo_color='Color(0.1, 0.75, 0.2, 1)',roughness=0.9,resource_local_to_scene='true')),T(2.2,7.3,0),g+'/Pole')
    text('Text','AHEAD',T(0,0,.05),64,g+'/Pole/Flag',out=14); text('TextBehind','AHEAD',T(0,0,-.05,ry=180),64,g+'/Pole/Flag',out=14)
# signs over the road
s.n('Gantries','Node3D'); cream='Color(1, 0.95, 0.82, 1)'
for i,(d,t1,t2) in enumerate(((0,'MINI GOLF','THE FLOOR IS FELT'),(385,'HOLE 4','PAR 2. GRAVITY OPTIONAL'),(690,'HOLE 7','MIND THE BLADES'),(1060,'HOLE 9','UPHILL. WE CHECKED'),(1500,'HOLE 12','PICK A HOLE. ANY HOLE'),(JF-50,'HOLE 17','NO SWIMMING'),(2300,'HOLE 18','PLEASE RETURN YOUR PUTTER'))):
    (x,y,z),r=on(d,0); g=f'Gantry{i}'; s.n(g,'Node3D','Gantries',transform=T(x,y,z,ry=r)); g='Gantries/'+g
    for q_,sx in(('L',-10.9),('R',10.9)): look('Post'+q_,box_mesh((.9,9,.9),beam),T(sx,4,0),g); look('Knob'+q_,ballm(.8,ball_mat,16),T(sx,9.1,0),g)
    look('Beam',box_mesh((22.6,2.9,.6),redwood),T(0,7.1,0),g); text('Title',t1,T(0,7.62,.33),84,g,cream,out=16); text('What',t2,T(0,6.35,.33),40,g,cream,out=10)
# arrow boards on sharp corners
def bend(d): return (on(d+15,0)[1]-on(d-15,0)[1]+180)%360-180
s.n('Arrows','Node3D'); ab=0; d=60
while d<LEN-30:
    if LF-40<d<LT+30: d+=3; continue
    b=bend(d)
    if abs(b)>30 and all(abs(bend(d+e))<=abs(b)+.01 for e in range(-24,25,3)):
        for e in(-14,0,14):
            if any(abs(d+e-q_)<8 for q_,_,_ in BALLS): continue
            side=(1 if b>0 else -1)*10.25; (x,y,z),r=on(d+e,side,2.0); q_=f'Board{ab}'; ab+=1
            s.n(q_,'Node3D','Arrows',transform=T(x,y,z,ry=r+(1 if b>0 else -1)*-38)); look('Back',box_mesh((3.4,1.4,.14),redwood),T(0,0,0),'Arrows/'+q_); text('Text','<<<' if b>0 else '>>>',T(0,.05,.1),110,'Arrows/'+q_,cream)
        d+=40
    d+=3
# legs holding the loop up
s.n('LoopLegs','Node3D'); top=max(ts.LP,key=lambda p:p[1])
for i,sz_ in enumerate((-1,1)):
    zz=top[2]+sz_*15.8; look(f'Leg{i}',cylm(.9,1.3,top[1]+2,white,12),T(top[0],top[1]/2,zz+0),'LoopLegs'); look(f'Knob{i}',ballm(2.4,ball_mat,24),T(top[0],top[1]+3,zz),'LoopLegs'); s.n(f'LegBody{i}','StaticBody3D','LoopLegs',transform=T(top[0],10,zz)); s.n('Shape','CollisionShape3D',f'LoopLegs/LegBody{i}',shape=s.r('CylinderShape3D',height=20.0,radius=1.3))
look('Bar',box_mesh((1.4,1.4,31.6),beam),T(top[0],top[1]+1.6,top[2]),'LoopLegs')
# giant things lying about, well away from the road
s.n('Clutter','Node3D'); flat=[(a[0],a[2]) for a in S[::4]]+[(on(d,sd)[0][0],on(d,sd)[0][2]) for d,_,_ in BALLS for sd in(-32,-24,-16,16,24,32)]+[(on(c_,sd)[0][0],on(c_,sd)[0][2]) for c_ in(1766,1416,WM+8) for sd in(-14,14)]
used=[(px,pz,42)]
def free(x,z,r_): return abs(x)<X1-8-r_*.4 and abs(z)<Z1-8-r_*.4 and all(hypot(x-a,z-b)>r_+13.5 for a,b in flat) and all(hypot(x-a,z-b)>r_+q_ for a,b,q_ in used) and not(x>240 and z>70)
def place(r_,far=200):
    for _ in range(4000):
        x,z=rnd.uniform(X0+8,X1-8),rnd.uniform(Z0+8,Z1-8)
        if free(x,z,r_) and min(hypot(x-a,z-b) for a,b in flat)<far: used.append((x,z,r_)); return x,z
    raise SystemExit('no room')
def solid_cyl(par,at,r_,h): s.n('Body','StaticBody3D',par,transform=T(*at)); s.n('Shape','CollisionShape3D',par+'/Body',shape=s.r('CylinderShape3D',height=float(h),radius=float(r_)))
steel=s.mat((.75,.77,.8),.7,.25); rubber=s.mat((.09,.09,.1),0,.8)
skin=s.mat((.93,.67,.52)); red=s.mat((.82,.1,.08),0,.6); blue=s.mat((.12,.25,.62),0,.7); beard=s.mat((.95,.95,.93),0,.9); eye=s.mat((.02,.02,.02),0,.2); boot=s.mat((.25,.14,.08),0,.6)
def gnome(i,x,z,ry,k_=1.0):
    g=f'Gnome{i}'; s.n(g,'Node3D','Clutter',transform=T(x,GY,z,ry=ry)); g='Clutter/'+g
    for sx in(-1,1): look(f'Boot{sx+1}',box_mesh((2.2,1.6,3.4),boot),T(sx*1.5,.8,.6),g); look(f'Arm{sx+1}',s.r('CapsuleMesh',material=blue,radius=.9,height=5.0,radial_segments=12,rings=4),T(sx*3.3,5.8,.6,rx=-25,rz=sx*22),g); look(f'Hand{sx+1}',ballm(1,skin,12),T(sx*4.0,3.9,1.7),g); look(f'Eye{sx+1}',ballm(.28,eye,8),T(sx*.85,11.1,2.35),g)
    look('Body',cylm(2.2,3.7,7,blue,18),T(0,4.8,0),g); look('Belt',cylm(3.3,3.4,.9,rubber,18),T(0,4,0),g); look('Head',ballm(2.6,skin,18),T(0,10.4,0),g); look('Nose',ballm(.75,skin,10),T(0,10.4,2.7),g)
    look('Beard',cylm(2.2,.1,6,beard,12),T(0,7.4,1.5,rx=14),g); look('Hat',cylm(.1,3.0,7.5,red,18),T(0,15.6,-.2,rx=-7),g); solid_cyl(g,(0,7,0),3.6,14)
petals=[s.mat(c_,0,.8) for c_ in((.95,.3,.35),(.98,.75,.15),(.6,.35,.85),(.98,.98,.95),(.98,.5,.15))]; stem=s.mat((.16,.42,.1),0,.8); mid=s.mat((.95,.7,.1),0,.9)
petm=[ballm(1,p_,10) for p_ in petals]; stemm=cylm(.32,.42,1,stem,8); midm=ballm(1.5,mid,14); leafm=ballm(1,stem,8)
def flower(i,x,z,h,c_):
    g=f'Flower{i}'; s.n(g,'Node3D','Clutter',transform=T(x,GY,z,ry=rnd.uniform(0,360),rx=rnd.uniform(-6,6))); g='Clutter/'+g
    s.n('Stem','MeshInstance3D',g,transform=f'Transform3D(1, 0, 0, 0, {h:g}, 0, 0, 0, 1, 0, {h/2:g}, 0)',mesh=stemm); s.n('Head','Node3D',g,transform=T(0,h,0,rx=rnd.uniform(25,60))); look('Mid',midm,T(0,.2,0),g+'/Head')
    for j in range(7):
        a=2*pi*j/7; c1,s1=cos(a),sin(a); s.n(f'Petal{j}','MeshInstance3D',g+'/Head',transform='Transform3D(%.3g, 0, %.3g, 0, 0.35, 0, %.3g, 0, %.3g, %.3g, 0, %.3g)'%(1.9*c1,-1.15*s1,1.9*s1,1.15*c1,2.7*c1,2.7*s1),mesh=petm[c_])
    for j,sg in enumerate((-1,1)): s.n(f'Leaf{j}','MeshInstance3D',g,transform=f'Transform3D(2.4, 0, 0, {sg*.9:g}, 0.25, 0, 0, 0, 0.8, {sg*2.1:g}, {h*(.3+.12*j):g}, 0)',mesh=leafm)
    solid_cyl(g,(0,h/2,0),.6,h)
capm=[ballm(1,s.mat(c_,0,.6),20) for c_ in((.85,.14,.1),(.8,.5,.25))]; spot=ballm(1,s.mat((.97,.96,.92)),8); stalk=s.mat((.93,.89,.8),0,.8)
def mushroom(i,x,z,k_):
    g=f'Mushroom{i}'; s.n(g,'Node3D','Clutter',transform=T(x,GY,z)); g='Clutter/'+g; look('Stalk',cylm(.8*k_,1.1*k_,3.4*k_,stalk,12),T(0,1.7*k_,0),g)
    s.n('Cap','MeshInstance3D',g,transform='Transform3D(%g, 0, 0, 0, %g, 0, 0, 0, %g, 0, %g, 0)'%(3*k_,1.7*k_,3*k_,3.5*k_),mesh=capm[i%2]); 
    for j in range(6): a=j*1.05+.3; e=.75 if j%2 else .35; s.n(f'Spot{j}','MeshInstance3D',g,transform=T(3*k_*sin(e)*cos(a),3.5*k_+1.7*k_*cos(e),3*k_*sin(e)*sin(a)).replace('Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1','Transform3D(%g, 0, 0, 0, %g, 0, 0, 0, %g'%(.42*k_,.2*k_,.42*k_)),mesh=spot)
    solid_cyl(g,(0,2.2*k_,0),1.6*k_,4.4*k_)
def putter(i,x,z,ry,lean): # standing on its head
    g=f'Putter{i}'; s.n(g,'Node3D','Clutter',transform=T(x,GY,z,ry=ry)); g='Clutter/'+g; look('Head',box_mesh((11,2.6,3),steel),T(3,1.3,0),g); s.n('Shaft','Node3D',g,transform=T(0,2,0,rz=lean)); look('Rod',cylm(.42,.42,52,steel,10),T(0,26,0),g+'/Shaft'); look('Grip',cylm(.95,.7,14,rubber,12),T(0,54,0),g+'/Shaft'); block('Body',(11,2.6,3),(3,1.3,0),None,parent=g,mesh=False)
def wrap(n,file,r1,r2,h,wide,at,par,c='Color(0.95, 0.93, 0.84, 1)',turn=0.0,both=False,scene=None):
    # words that follow something round and upright: a slightly bigger copy of it that only shows the letters
    from PIL import Image
    q_=scene or s; im=Image.open(file+'.png'); m=q_.r('ShaderMaterial',shader=q_.e('Shader','res://looks/wrapped_words.gdshader'),**{'shader_parameter/words':q_.e('Texture2D',f'res://{file}.png'),'shader_parameter/paint':c,'shader_parameter/radius':(r1+r2)/2,'shader_parameter/size':f'Vector2({wide}, {wide*im.height/im.width:.4f})','shader_parameter/turn':float(turn),'shader_parameter/is_on_both_sides':'true' if both else 'false'})
    q_.n(n,'MeshInstance3D',par,transform=at,cast_shadow=0,mesh=q_.r('CylinderMesh',material=m,top_radius=float(r1),bottom_radius=float(r2),height=float(h),radial_segments=28,rings=1,cap_top='false',cap_bottom='false'))
def cup(i,x,z): # a paper cup of soda
    g=f'Soda{i}'; s.n(g,'Node3D','Clutter',transform=T(x,GY,z,ry=rnd.uniform(0,360))); g='Clutter/'+g; look('Cup',cylm(7,5.2,17,s.mat((.93,.93,.9),0,.7),28),T(0,8.5,0),g); look('Band',cylm(6.55,5.9,6,red,28),T(0,9.4,0),g); look('Lid',cylm(7.2,7.4,1.1,s.mat((.97,.97,.97),0,.3),28),T(0,17.4,0),g); look('Straw',cylm(.6,.6,16,red,10),T(1.5,24,0,rz=-14),g); solid_cyl(g,(0,9,0),6.8,18)
    wrap('Label','golf/oil_cola',6.6,5.95,6,13,T(0,9.4,0),g,both=True)
def card(i,x,z,ry): # a score card and a stubby pencil
    g=f'Card{i}'; s.n(g,'Node3D','Clutter',transform=T(x,GY,z,ry=ry)); g='Clutter/'+g; block('Paper',(24,.5,15),(0,.25,0),s.mat((.96,.95,.88),0,.9),parent=g); text('Scores','SCORE CARD\\nME   ||||  ||||  |||\\nYOU  ||||  ||||  ||||  ||||\\nGRANDMA   3',T(0,.53,0,rx=-90),120,g,'Color(0.12, 0.16, 0.3, 1)',px=.018)
    s.n('Pencil','Node3D',g,transform=T(4,1.6,9.6,rz=90,ry=14)); look('Wood',cylm(1.1,1.1,17,s.mat((.98,.72,.1),0,.5),6),T(0,0,0),g+'/Pencil'); look('Tip',cylm(.15,1.1,3,s.mat((.88,.7,.5)),6),T(0,10,0),g+'/Pencil'); solid=s.n('Body','StaticBody3D',g+'/Pencil'); s.n('Shape','CollisionShape3D',g+'/Pencil/Body',shape=s.r('CylinderShape3D',height=20.0,radius=1.1))
for i,(r_,) in enumerate([(7,)]*5):
    x,z=place(r_,32); a,b=min(flat,key=lambda f:hypot(x-f[0],z-f[1])); gnome(i,x,z,atan2(a-x,b-z)*180/pi)
for i in range(3): x,z=place(9,60); putter(i,x,z,rnd.uniform(0,360),rnd.uniform(6,14))
for i in range(2): x,z=place(10,45); cup(i,x,z)
for i in range(2): x,z=place(17,80); card(i,x,z,rnd.uniform(0,360))
for i in range(16): x,z=place(4.5,34); mushroom(i,x,z,rnd.uniform(1,2.4))
for i in range(34): x,z=place(4,60); flower(i,x,z,round(rnd.uniform(9,19),1),i%5)
for i in range(26):
    x,z=place(5,60); 
    for j in range(rnd.choice((1,2,3))): rock(f'Rock{i}_{j}',(x+rnd.uniform(-4,4),GY+.2,z+rnd.uniform(-4,4)),rnd.uniform(1.6,4.4),'Clutter',sq=.8)
# strings of lights along the fence
bulbs=[]
for ax in range(int(W/11)): bulbs+=[(X0+ax*11,Z0+3),(X0+ax*11,Z1-3)]
for az in range(int(D/11)): bulbs+=[(X0+3,Z0+az*11),(X1-3,Z0+az*11)]
buf=[]
for i,(x,z) in enumerate(bulbs): buf+=[1,0,0,x,0,1,0,20.6-1.6*abs(sin(((x if abs(z)>260 else z)+300)*pi/44)),0,0,1,z]
s.n('Bulbs','MultiMeshInstance3D',multimesh=s.r('MultiMesh',transform_format=1,instance_count=len(bulbs),mesh=ballm(.75,s.r('StandardMaterial3D',shading_mode=0,albedo_color='Color(1.6, 1.25, 0.6, 1)'),8),buffer='PackedFloat32Array(%s)'%', '.join(f'{v:.4g}' for v in buf)),cast_shadow=0)
for n_,t_,tr,sz,c_ in(('Sign1','PUTT-PUTT PLANET',T(-60,14,Z0+1.4),620,'Color(0.95, 0.9, 0.75, 1)'),('Sign2','CLOSED FOR THE SEASON',T(60,14,Z1-1.4,ry=180),480,'Color(0.95, 0.9, 0.75, 1)'),('Sign3','NO DUMMIES',T(X0+1.4,14,20,ry=90),560,'Color(0.8, 0.12, 0.08, 1)'),('Sign4','LOST BALLS ARE OURS NOW',T(X1-1.4,14,-60,ry=-90),420,'Color(0.95, 0.9, 0.75, 1)')): text(n_,t_,tr,sz,'.',c_,out=40)
# golfers and staff, each at a crossing
s.nodes.append('[node name="Crowd" type="Node3D" parent="." node_paths=PackedStringArray("road", "race")]\n'+f'script = {s.e("Script","res://people/crowd.gd")}\nroad = NodePath("../Road")\nrace = NodePath("../Race")\n')
WK=[s.e('PackedScene',f'res://people/{q_}.tscn') for q_ in('golfer','inspector','subject_zero')]; q=0; coats=((.95,.55,.6),(.55,.75,.95),(.98,.85,.45),(.6,.85,.6),(.8,.65,.95),(.95,.7,.45),(.9,.9,.85),(.45,.75,.75))
stripe=box_mesh((.9,.02,3.6),s.mat((.88,.88,.84),0,.8)); s.n('Crossings','Node3D')
def person(kind,d,sd,c_=None):
    global q
    (x,y,z),r=on(d,sd,.16); s.n(f'Person{q}',None,'Crowd',inst=WK[kind],transform=T(x,y,z,ry=r+(90 if sd>0 else -90)),**({'paint':col(c_)} if c_ else {})); q+=1
for ci,(d,many) in enumerate(((40,3),(255,2),(360,2),(785,3),(960,2),(1150,3),(1330,2),(1525,3),(1680,2),(1835,2),(2150,3),(2360,2),(2215,0))):
    for i in range(8): (x,y,z),r=on(d,-6.3+i*1.8,.012); s.n(f'Stripe{ci}_{i}','MeshInstance3D','Crossings',transform=Tt(x,y,z,slope(d,3),r),mesh=stripe,cast_shadow=0)
    for i in range(many): person(0,d+(i-(many-1)/2)*1.6,8.7*(-1)**i,coats[(ci*3+i)%8])
for d,sd in((130,8.7),(830,-8.7),(1255,8.7),(2010,-8.7)): person(1,d,sd)
person(2,2215,6)
tail=G_[G_.index("s.n('Karts','Node3D')"):G_.index("s.save('levels/lab_track.tscn')")]; exec(tail)
s.nodes=[q_.replace('camera = NodePath("../RaceCamera")','track_name = "Mini Golf"\ncamera = NodePath("../RaceCamera")') for q_ in s.nodes]
# ads
s.n('Ads','Node3D')
for i,(d,sd,f) in enumerate(((255,-1,'brickwell'),(800,1,'ohmy'),(1540,-1,'dentissimo'))):
    (x,y,z),r=on(d,sd*19); s.n(f'Ad{i}',None,'Ads',inst=s.e('PackedScene',f'res://ads/billboard_{f}.tscn'),transform=T(x,y-.5,z,ry=r-sd*14))
s.save('golf/golf_track.tscn')
# a big tee to knock over, and a ball that isn't giant
s=Scene(); o=s.mat((.95,.35,.2),0,.5)
def body(n_,mass): s.n(n_,'RigidBody3D',None,script=s.e('Script','res://levels/loose_thing.gd'),collision_layer=32,collision_mask=63,mass=mass); s.nodes[-1]=s.nodes[-1].replace('type="RigidBody3D"]','type="RigidBody3D" groups=["props"]]')
body('Tee',2.5); s.cyl('Foot',.24,.3,.08,(0,.04,0),o); s.cyl('Stem',.09,.12,.75,(0,.42,0),o); s.cyl('Cup',.3,.1,.26,(0,.92,0),o)
s.n('Shape','CollisionShape3D',transform=T(0,.04,0),shape=s.r('CylinderShape3D',height=.08,radius=.3)); s.n('StemShape','CollisionShape3D',transform=T(0,.55,0),shape=s.r('CylinderShape3D',height=1.0,radius=.16)); sound(s,'Knock','grab',far=40); s.save('golf/tee.tscn')
s=Scene(); body('LooseBall',2.0); s.nodes[-1]=s.nodes[-1].rstrip()+'\nangular_damp = 0.6\nphysics_material_override = '+s.r('PhysicsMaterial',bounce=.55,friction=.6)+'\n'
s.n('Body','MeshInstance3D',transform=T(0,.6,0),mesh=s.r('SphereMesh',material=s.e('Material','res://golf/ball.tres'),radius=.6,height=1.2,radial_segments=20,rings=10)); s.n('Shape','CollisionShape3D',transform=T(0,.6,0),shape=s.r('SphereShape3D',radius=.6)); sound(s,'Knock','pool',far=40); s.save('golf/loose_ball.tscn')
