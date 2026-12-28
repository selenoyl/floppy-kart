# Generates tropics/tropic_track.tscn. Run from the repo: python3 tools/levels/gen_bay.py "$PWD"
import os,sys,random,bisect
from math import *
here=os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0,here)
G_=open(here+'/gen.py').read(); exec(G_[G_.index('import os,sys'):G_.index('def steering')])
import bayshape as ts
s=Scene(); sc=s.e('Script','res://tropics/tropic_track.gd'); rs=s.e('Script','res://tropics/bay_road.gd'); rc=s.e('Script','res://levels/race.gd'); pd=s.e('Script','res://dummies/player_input.gd'); cc=s.e('Script','res://levels/follow_camera.gd'); dm=s.e('PackedScene','res://dummies/dummy.tscn'); hd=s.e('PackedScene','res://levels/hud.tscn')
bp=s.e('PackedScene','res://levels/boost_pad.tscn'); ks=s.e('Script','res://karts/kart_stats.gd'); lil0=s.e('FontFile','res://menu/fonts/lilita_one.woff2')
G=[s.e('Resource',f'res://karts/stats/{f}.tres') for f in('office_chair','bathtub','shopping_trolley')]
s.n('TropicTrack','Node3D',None,script=sc,garage=f'Array[{ks}]([{", ".join(G)}])')
specks=s.e('Texture2D','res://levels/noise.png'); shaders={}
def shader(name,look='noise',**k):
    if name not in shaders: shaders[name]=s.e('Shader',f'res://{name}.gdshader')
    return s.r('ShaderMaterial',shader=shaders[name],**{'shader_parameter/'+look:specks},**{'shader_parameter/'+a:b for a,b in k.items()})
def col(c): return 'Color(%s, 1)'%', '.join(map(str,c))
def glow(c): return s.r('StandardMaterial3D',shading_mode=0,albedo_color=col(c))
def v2(*a): return 'Vector2(%s)'%', '.join(f'{x:g}' for x in a)
def spans(l): return 'Array[Vector2]([%s])'%', '.join(v2(*x) for x in l)
sky=s.r('Sky',sky_material=shader('tropics/sky','specks'),radiance_size=1,process_mode=1)
env=s.r('Environment',background_mode=2,sky=sky,ambient_light_source=2,ambient_light_color='Color(0.7, 0.84, 0.95, 1)',ambient_light_energy=0.62,tonemap_mode=2,tonemap_exposure=1.05,tonemap_white=4.0,glow_enabled='true',glow_intensity=0.5,glow_strength=1.0,glow_bloom=0.0,glow_hdr_threshold=1.1,adjustment_enabled='true',adjustment_contrast=1.05,adjustment_saturation=1.12,fog_enabled='true',fog_light_color='Color(0.68, 0.88, 0.95, 1)',fog_density=0.0009,fog_sky_affect=0.0)
s.n('Environment','WorldEnvironment',environment=env)
s.n('Lights','DirectionalLight3D',transform=T(0,20,0,rx=-48,ry=205),light_color='Color(1, 0.95, 0.84, 1)',light_energy=1.45,shadow_enabled='true',shadow_blur=1.3,shadow_normal_bias=3.0,shadow_bias=.06,directional_shadow_mode=1,directional_shadow_max_distance=90.0); fill(s,20,.22,(.75,.88,1))
def planks(c,l=3.0): return shader('golf/timber','specks',wood=col(c),plank_length=l)
wood=planks((.7,.5,.3)); dark=planks((.36,.23,.13),5.0); lamp=glow((1.9,1.0,.35)); stone=s.mat((.3,.27,.26),0,.95)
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
JF,JT=round(where(820,880,ts.RIVER_Z-10.8),1),round(where(820,900,ts.RIVER_Z+10.8),1); PA,PB=ts.PIER
CUT_UP=1086.0; CUT_DOWN=1262.0
LEFT_OPEN=[(0,205),(345,392),(425,484),(CUT_UP-4,CUT_UP+4),(CUT_DOWN-9,CUT_DOWN+9),(1448,1560),(LEN-66,LEN+1)]; RIGHT_OPEN=[(62,232),(322,352),(396,452)]
print('length',LEN,'jump',JF,JT,'short cut',on(CUT_UP,0)[0],on(CUT_DOWN,0)[0])
MAT=dict(peak=v2(*ts.PEAK)); land=shader('tropics/ground',**MAT)
zones=dict(pier=v2(PA,PB),jungle_to=700.0,rock_to=960.0,dirt_to=1235.0)
s.n('Road','Path3D',curve=cv,script=rs,pier=v2(PA,PB),road_material=shader('tropics/road',**zones),kerb_material=shader('tropics/road',is_kerb='true',**zones),sidewalk_material=wood,bank_material=land,wall_material=shader('tropics/fence',rock=v2(700,960)),underside_material=dark,led_material=lamp,jump_from=JF,jump_to=JT,ramp_height=2.6,
    left_openings=spans(LEFT_OPEN),right_openings=spans(RIGHT_OPEN))
# the ground
xs,zs,GH=ts.grid()
def gy(x,z): return float(ts.ground(x,z))
line=[(float(x),float(y),float(ts.river_z(x))) for x,y in zip(ts.LAVA_X,ts.LAVA_Y)]; print('lava',[(round(a),round(b,1)) for a,b,c in line])
s.n('Ground','Node3D',script=s.e('Script','res://tropics/bay_ground.gd'),heights='PackedFloat32Array(%s)'%', '.join(f'{v:.2f}' for v in GH.ravel()),columns=len(xs),step=ts.STEP,**{'from':v2(ts.X0,ts.Z0)},peak=v2(*ts.PEAK),crater_level=ts.TOP-8.0,crater_radius=16.0,paint=land,lava_line='PackedVector3Array(%s)'%', '.join(f'{v:.5g}' for p in line for v in p),lava_half=ts.RIVER_HALF+2.2)
# what throws people back out
nets=s.e('Script','res://tropics/sea_net.gd')
s.n('Water','Area3D',transform=T(0,-2.2,0),collision_layer=0,collision_mask=14,script=nets,is_wet='true'); refs('road = NodePath("../Road")','road'); s.n('Shape','CollisionShape3D','Water',shape=s.r('BoxShape3D',size=V(1600,3.2,1600))); s.n('Net','MeshInstance3D','Water',visible='false'); sound(s,'Sound','splash','Water',far=2000,size=700)
s.n('Lava','Area3D',collision_layer=0,collision_mask=14,script=nets,is_lava='true'); refs('road = NodePath("../Road")','road')
for i in range(0,len(line)-2,2):
    a,b=line[i],line[i+2]; m=[(a[k]+b[k])/2 for k in range(3)]; l=dist(a,b); pitch=atan2(b[1]-a[1],hypot(b[0]-a[0],b[2]-a[2]))*180/pi; yaw=atan2(-(b[0]-a[0]),-(b[2]-a[2]))*180/pi
    s.n(f'Shape{i}','CollisionShape3D','Lava',transform=T(m[0],m[1]-1.0,m[2],rx=pitch,ry=yaw),shape=s.r('BoxShape3D',size=V(2*ts.RIVER_HALF+4,2.2,l+1)))
s.n('Crater','CollisionShape3D','Lava',transform=T(ts.PEAK[0],ts.TOP-10.0,ts.PEAK[1]),shape=s.r('CylinderShape3D',height=4.0,radius=15.0))
s.n('Net','MeshInstance3D','Lava',cast_shadow=0); sound(s,'Sound','blast','Lava',-4,2000,600)
# what gets in the way
s.n('Wave','Node3D',transform=T(-30,0,0),script=s.e('Script','res://tropics/big_wave.gd'))
LAMPS=[(64,1),(200,-1)]
refs('ground = NodePath("../Ground")\nlamps = [%s]'%', '.join(f'NodePath("../WaveSigns/Sign{i}/On{j}")' for i in range(len(LAMPS)) for j in(0,1)),'ground','lamps')
puff(s,'Spray','Wave',(.95,.99,1),90,.8,.5,2,6,60,(0,-9,-4),emission_shape=3,emission_box_extents=V(48,.4,1))
s.n('WaveSigns','Node3D'); red=s.mat((.86,.16,.12),0,.6); cream=s.mat((.97,.93,.82),0,.8); off=s.mat((.25,.03,.02),0,.4); redon=glow((3,.3,.15)); CREAM='Color(1, 0.95, 0.82, 1)'
for i,(d,sd) in enumerate(LAMPS):
    (x,y,z),r=on(d,sd*13.2); y=gy(x,z); q=f'WaveSigns/Sign{i}'; s.n(f'Sign{i}','Node3D','WaveSigns',transform=T(x,y,z,ry=r-28*sd)); look('Pole',cylm(.09,.09,4.9,cream,8),T(0,2.0,0),q); plate('Board',(2.9,1.3,.12),(0,3.35,.1),red,q); text('Text','BIG WAVES',T(0,3.35,.17),64,q,CREAM,px=.0085,out=8)
    for j,xx in enumerate((-.95,.95)): look(f'Lamp{j}',cylm(.24,.24,.14,off,14),T(xx,4.35,.05,rx=90),q); look(f'On{j}',cylm(.25,.25,.16,redon,14),T(xx,4.35,.06,rx=90),q,visible='false'); plate(f'Arm{j}',(1.0,.1,.1),(xx/2,4.35,0),cream,q)
s.n('Crabs','Node3D',script=s.e('Script','res://tropics/crabs.gd'),places='Array[float]([%s])'%', '.join(map(str,(1462.0,1484.0,1508.0,1534.0,276.0)))); refs('road = NodePath("../Road")','road')
s.n('Geysers','Node3D',script=s.e('Script','res://tropics/geysers.gd'),places=spans([(704,-3.6),(722,3.4),(741,-1.2),(760,4.2),(1000,-3.4)]),stone=stone); refs('road = NodePath("../Road")','road'); puff(s,'Steam','Geysers',(.93,.98,1),16,.8,.55,1.5,3.5,22,(0,1.5,0))
# the monkey
nut=s.r('SphereMesh',material=s.mat((.33,.2,.11),0,.9),radius=.8,height=1.6,radial_segments=12,rings=7); bomb=s.r('SphereMesh',material=glow((2.2,.62,.1)),radius=.8,height=1.6,radial_segments=7,rings=4)
MD=588.0; (mx,my,mz),mr=on(MD+18,14.9); my=gy(mx,mz)
s.n('Coconuts','Node3D',transform=T(mx,my,mz,ry=mr+70),script=s.e('Script','res://tropics/coconuts.gd'),zone=v2(MD-26,MD+34),acorn_mesh=nut,bomb=bomb,shadow_material=s.r('ShaderMaterial',shader=s.e('Shader','res://treehouse/acorn_shadow.gdshader'))); refs('road = NodePath("../Road")\nground = NodePath("../Ground")','road','ground')
fur=s.mat((.36,.22,.13),0,.95); skin_=s.mat((.86,.66,.48),0,.85); blk=s.mat((.05,.05,.06),0,.4); totem=[s.mat(c,0,.85) for c in((.13,.62,.64),(.96,.42,.36),(1,.78,.2))]
g='Coconuts'
for i in range(3): look(f'Totem{i}',cylm(1.0,1.15,2.0,totem[i],12),T(0,.5+i*2.0,0),g); [look(f'Eye{i}{j}',ballm(.24,cream,10),T(x_,.85+i*2.0,-1.0),g) for j,x_ in enumerate((-.4,.4))]; [look(f'Dot{i}{j}',ballm(.12,blk,8),T(x_,.85+i*2.0,-1.19),g) for j,x_ in enumerate((-.4,.4))]; plate(f'Mouth{i}',(.9,.22,.3),(0,.25+i*2.0,-.98),blk,g)
s.n('TotemBody','StaticBody3D',g); s.n('Shape','CollisionShape3D',g+'/TotemBody',transform=T(0,3,0),shape=s.r('CylinderShape3D',height=7.0,radius=1.15))
g='Coconuts/Thrower'; s.n('Thrower','Node3D','Coconuts',transform=T(0,5.45,0)); look('Body',s.r('CapsuleMesh',material=fur,radius=.62,height=1.9,radial_segments=14,rings=5),T(0,1.0,0),g); look('Belly',ballm(.5,skin_),T(0,.95,-.24),g)
for j,x_ in enumerate((-.45,.45)): look(f'Leg{j}',s.r('CapsuleMesh',material=fur,radius=.2,height=1.0,radial_segments=10,rings=3),T(x_,.25,-.35,rx=65),g); look(f'Foot{j}',ballm(.24,skin_,10),T(x_,.14,-.82),g)
look('ArmL',s.r('CapsuleMesh',material=fur,radius=.17,height=1.4,radial_segments=10,rings=3),T(-.75,.85,-.1,rz=-24),g)
s.n('Arm','Node3D',g,transform=T(.55,1.5,0)); look('Upper',s.r('CapsuleMesh',material=fur,radius=.17,height=1.7,radial_segments=10,rings=3),T(.15,.75,0,rz=-10),g+'/Arm'); look('Held',s.r('SphereMesh',material=s.mat((.33,.2,.11),0,.9),radius=.55,height=1.1,radial_segments=12,rings=7),T(.3,1.95,0),g+'/Arm')
s.n('Head','Node3D',g,transform=T(0,2.15,0)); h_=g+'/Head'; look('Skull',ballm(.62,fur),T(0,.1,0),h_); look('Face',ballm(.46,skin_),T(0,.02,-.25),h_); look('Muzzle',ballm(.32,skin_),'Transform3D(1.2, 0, 0, 0, 0.8, 0, 0, 0, 1, 0, -0.2, -0.55)',h_); plate('Grin',(.4,.07,.1),(0,-.25,-.84),blk,h_)
for j,x_ in enumerate((-1,1)): look(f'Ear{j}',ballm(.24,skin_,10),T(x_*.62,.12,0),h_); look(f'Eye{j}',ballm(.1,blk,8),T(x_*.2,.18,-.66),h_)
s.n('Tail','Node3D',g,transform=T(0,.35,.5)); 
for j,(y_,z_) in enumerate(((0,.1),(.1,.4),(.35,.65),(.7,.75),(1.05,.7),(1.3,.45),(1.3,.15))): look(f'Puff{j}',ballm(.13,fur,8),T(0,y_,z_),g+'/Tail')
for j,(a_,b_) in enumerate((((0,.1),(.1,.4)),((.1,.4),(.35,.65)),((.35,.65),(.7,.75)),((.7,.75),(1.05,.7)),((1.05,.7),(1.3,.45)),((1.3,.45),(1.3,.15)))): look(f'Bit{j}',cylm(.11,.11,hypot(b_[0]-a_[0],b_[1]-a_[1])+.05,fur,8),T(0,(a_[0]+b_[0])/2,(a_[1]+b_[1])/2,rx=atan2(b_[1]-a_[1],b_[0]-a_[0])*180/pi),g+'/Tail')
# out of the crater when it blows
puff(s,'Fountain','.',(1.8,.6,.12),70,3.4,2.6,16,30,24,(0,-14,0)); s.nodes[-1]=s.nodes[-1].rstrip()+f'\nposition = Vector3({ts.PEAK[0]}, {ts.TOP-4}, {ts.PEAK[1]})\n'
puff(s,'SeaSteam','.',(.95,.98,1),18,2.4,2.6,1.2,2.6,20,(0,1.2,0),emission_shape=3,emission_box_extents=V(2,.2,8)); s.nodes[-1]=s.nodes[-1].replace('emitting = false','emitting = true').rstrip()+'\nposition = Vector3(193, 0.2, -57)\n'
# drifted sand
s.n('SandTraps','Node3D'); st=s.e('Script','res://golf/sand_trap.gd'); sand=shader('golf/sand','specks')
for i,(d,sd,hw,hl) in enumerate(((252,-3.8,3.2,8),(1392,3.8,3.2,8),(1556,-3.6,3.2,9))): s.n(f'Trap{i}','Node3D','SandTraps',script=st,along=float(d),side=sd,half_width=float(hw),half_length=float(hl),material=sand); refs('road = NodePath("../../Road")','road')
puff(s,'Spray','.',(.95,.83,.58),14,.6,.32,2.5,5.5,38,(0,-9,0))
# crates, ramps, pads and things to knock about
s.n('ItemCrates','Node3D'); ic=s.e('PackedScene','res://items/item_crate.tscn'); q=0
for d in(222,372,560,672,962,1158,1352,1500):
    for sd in(-5.4,-1.8,1.8,5.4): (x,y,z),_r=on(d,sd); s.n(f'Crate{q}',None,'ItemCrates',inst=ic,transform=T(x,y,z)); q+=1
s.n('Bumps','Node3D'); rmp=s.e('PackedScene','res://levels/ramp.tscn')
for i,(d,sd) in enumerate(((132,-3.2),(408,2.8),(1318-54,-3.2))):
    (x,y,z),r=on(d,sd); s.n(f'Ramp{i}',None,'Bumps',inst=rmp,transform=Tt(x,y,z,slope(d+3,6),r))
    for x_ in(-1.2,1.2): (a,b,c),_=on(d+15,sd+x_,2.3); s.n(f'Crate{q}',None,'ItemCrates',inst=ic,transform=T(a,b,c)); q+=1
s.n('BoostPads','Node3D')
for i,(d,sd) in enumerate(((46,-3.4),(46,3.4),(184,3),(330,-3),(470,3),(620,-3.2),(JF-29,-4),(JF-29,0),(JF-29,4),(935,3),(1060,-3),(1196,3.4),(1300,3),(1424,-3.2),(1602,0))): (x,y,z),r=on(d,sd,.01); s.n(f'Pad{i}',None,'BoostPads',inst=bp,transform=Tt(x,y,z,slope(d),r))
s.n('Props','Node3D'); bb=s.e('PackedScene','res://tropics/beach_ball.tscn'); k=0
for d,sd in((78,-13.5),(96,-15),(110,-12.8),(150,-14),(170,14.5),(118,14),(186,-13),(212,4.8),(214,2.6),(300,-5.5),(302,5.5),(1440,-13),(1475,-13.4),(1498,-6),(1520,-13),(1548,5.4),(1575,-13.5),(1622,-13)):
    (x,y,z),_=on(d,sd); y=max(y+.14 if abs(sd)<10.5 else gy(x,z),0)+.75; s.n(f'Ball{k}',None,'Props',inst=bb,transform=T(x,y,z,ry=k*47,rx=k*31)); k+=1
ws=s.e('Script','res://items/weapon_spot.gd'); s.n('Weapons','Node3D')
for q_,(k_,(d,sd)) in enumerate(((21,(210,8.4)),(19,(520,-8.4)),(18,(690,8.4)),(16,(1010,8.4)),(19,(1220,-8.4)),(15,(1400,8.4)),(21,(1590,8.4)))): (x,y,z),_=on(d,sd,.5); s.n(f'Spot{q_}','Marker3D','Weapons',transform=T(x,y,z),script=ws,kind=k_,seconds=25.0)
# bamboo gates over the road
s.n('Gantries','Node3D'); cane=s.mat((.86,.7,.4),0,.8); rope=s.mat((.62,.46,.26),0,.95); straw=s.mat((.8,.62,.3),0,1.0)
for i,(g,d,t1) in enumerate((('Start',0,'WHIPLASH BAY'),('Pier',PA-6,'THE PIER'),('Jungle',540,'JUNGLE'),('Geysers',684,'GEYSERS'),('Lava',JF-56,'LAVA JUMP'),('Village',1236,'VILLAGE'),('Crabs',1436,'CRAB CROSSING'))):
    (x,y,z),r=on(d,0); s.n(g,'Node3D','Gantries',transform=T(x,y,z,ry=r)); g='Gantries/'+g
    for q_,sx in(('L',-11.35),('R',11.35)): look('Post'+q_,cylm(.3,.34,9.4,cane,12),T(sx,3.6,0),g); [look(f'Knot{q_}{j}',cylm(.38,.38,.16,rope,12),T(sx,1.8+j*2.2,0),g) for j in range(3)]; look('Bowl'+q_,cylm(.55,.3,.45,rope,12),T(sx,8.5,0),g); look('Fire'+q_,cylm(0,.4,1.0,lamp,9),T(sx,9.2,0),g)
    for j,y_ in enumerate((5.9,8.0)): look(f'Bar{j}',cylm(.17,.17,24.2,cane,10),T(0,y_,0,rz=90),g)
    plate('Board',(15.4,1.75,.3),(0,6.95,.12),wood,g); plate('Edge',(15.9,2.1,.2),(0,6.95,.04),dark,g); text('Title',t1,T(0,6.95,.285),100,g,CREAM,px=.0155,out=20)
s.n('Arrows','Node3D'); ab=0; d=60
while d<LEN-30:
    b=bend(d)
    if abs(b)>30 and all(abs(bend(d+e))<=abs(b)+.01 for e in range(-24,25,3)):
        for e in(-14,0,14):
            side=(1 if b>0 else -1)*10.25; (x,y,z),r=on(d+e,side,2.0)
            if any(a_-2<(d+e)%LEN<b_+2 for a_,b_ in(RIGHT_OPEN if side>0 else LEFT_OPEN)): continue
            q_=f'Board{ab}'; ab+=1
            s.n(q_,'Node3D','Arrows',transform=T(x,y,z,ry=r+(1 if b>0 else -1)*-38)); plate('Back',(3.4,1.4,.14),(0,0,0),red,'Arrows/'+q_); plate('Pole',(.16,2.8,.16),(0,-.85,-.13),dark,'Arrows/'+q_); text('Text','<<<' if b>0 else '>>>',T(0,.05,.1),110,'Arrows/'+q_,CREAM)
        d+=40
    d+=3
# tourists
s.nodes.append('[node name="Crowd" type="Node3D" parent="." node_paths=PackedStringArray("road", "race")]\n'+f'script = {s.e("Script","res://people/crowd.gd")}\nroad = NodePath("../Road")\nrace = NodePath("../Race")\n')
WK=[s.e('PackedScene',f'res://people/{q_}.tscn') for q_ in('bystander','inspector','subject_zero')]; q=0; tans=((.95,.72,.55),(.85,.56,.38),(1,.62,.5),(.62,.42,.3),(.98,.8,.62),(.95,.5,.42),(.75,.52,.36))
def person(kind,d,sd,c_=None):
    global q
    (x,y,z),r=on(d,sd,.16); s.n(f'Person{q}',None,'Crowd',inst=WK[kind],transform=T(x,y,z,ry=r+(90 if sd>0 else -90)),**({'paint':col(c_)} if c_ else {})); q+=1
rnd=random.Random(5)
for ci,(d,many_) in enumerate(((36,3),(74,2),(118,3),(165,2),(240,2),(1244,3),(1266,3),(1292,3),(1362,2),(1470,2),(1520,2),(1580,3),(650,2),(1100,1))):
    for i in range(many_): person(0,d+(i-(many_-1)/2)*1.9,8.7*(-1)**i,tans[(ci*3+i)%7])
person(1,1140,8.7); person(1,280,-8.7); person(2,1210,6)
tail=G_[G_.index("s.n('Karts','Node3D')"):G_.index("s.save('levels/lab_track.tscn')")]; exec(tail)
s.nodes=[q_.replace('camera = NodePath("../RaceCamera")','track_name = "Whiplash Bay"\ncamera = NodePath("../RaceCamera")').replace('far = 750.0','far = 900.0') for q_ in s.nodes]
s.save('tropics/tropic_track.tscn')
# a beach ball
s=Scene(); s.n('BeachBall','RigidBody3D',None,script=s.e('Script','res://tropics/beach_ball.gd'),collision_layer=32,collision_mask=63,mass=1.6,linear_damp=.25,angular_damp=.6,physics_material_override=s.r('PhysicsMaterial',friction=.6,bounce=.75)); s.nodes[-1]=s.nodes[-1].replace('type="RigidBody3D"]','type="RigidBody3D" groups=["props"]]')
s.n('Mesh','MeshInstance3D',mesh=s.r('SphereMesh',radius=.75,height=1.5,radial_segments=18,rings=10,material=s.r('ShaderMaterial',shader=s.e('Shader','res://tropics/beach_ball.gdshader')))); s.n('Shape','CollisionShape3D',shape=s.r('SphereShape3D',radius=.75)); sound(s,'Knock','boing',far=40); s.save('tropics/beach_ball.tscn')
