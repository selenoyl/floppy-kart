# second half: more of the works, the two ships of the launcher, loose things, people
flat=[(a[0],a[2],a[1]) for a in S[::4]]
def road_gap(x,z): return min(hypot(x-a,z-b) for a,b,_ in flat)
# launching ship
g=group('Thrower'); p0=on(JF-RAIL-34,0)[0]; p1=on(JF,0)[0]; w_=p1[0]-p0[0]; mx=(p0[0]+p1[0])/2
block('Hull',(w_-4,9,30),(mx-3,43,239),hullb,parent=g); plate('Belt',(w_-3.4,1.3,30.4),(mx-3,45.2,239),hullo,g); plate('Belly',(w_-24,5,20),(mx-3,37,239),hulld,g); plate('Bow',(9,6,24),(mx+w_/2-3,42,239),hulld,g)
for j,d in enumerate(range(int(JF-RAIL-26),int(JF),11)):
    (x,y,z),r=on(d,0)
    for sz in(-7,7): plate(f'Leg{j}{sz}',(1.0,y-47.6,1.0),(x,(y+46.6)/2-.4,z+sz),darks,g)
for j,sz in enumerate((-1,1)):
    look(f'Engine{j}',cylm(4.2,4.6,16,hulld,18),T(mx-w_/2-4,42,239+sz*11,rz=90),g); look(f'Bell{j}',cylm(5.4,3.8,4,darks,18),T(mx-w_/2-13.5,42,239+sz*11,rz=90),g)
    look(f'EngineGlow{j}',cylm(3.6,3.6,.3,cyan,18),T(mx-w_/2-14.4,42,239+sz*11,rz=90),g); look(f'Flame{j}',cylm(.4,4.0,20,flame,14,cap_top='false',cap_bottom='false'),T(mx-w_/2-25,42,239+sz*11,rz=90),g,cast_shadow=0)
    for i in range(4): x_=p1[0]-60+i*15; q=f'Cap{j}{i}'; look(q,cylm(2.0,2.0,7,hullw if i%2 else hullo,16),T(x_,51,239+sz*13),g); look(q+'Top',cylm(1.5,1.5,.5,cyan,16),T(x_,54.7,239+sz*13),g); rope((x_,54.6,239+sz*13),on(JF-52+i*15,sz*11.6,3)[0],.13)
block('Cabin',(12,9,8),(p0[0]+14,51.5,250.5),hullw,parent=g); plate('CabinGlass',(12.3,1.8,6),(p0[0]+14,54,250.3),window,g); plate('CabinRoof',(13,.6,9),(p0[0]+14,56.2,250.5),hulld,g)
NR=8
for i in range(NR):
    d=JF-RAIL+3+i*(RAIL-6)/(NR-1); q,r=on(d,0); k_=group(f'Coil{i}',q,r,g,rx=slope(d)); m=hullo if i%2 else hullw
    for t_,sx in(('L',-1),('R',1)): plate('Post'+t_,(1.4,10.6,1.8),(sx*11.7,3.6,0),m,k_); plate('Foot'+t_,(1.4,.6,1.7),(sx*11.0,-1.0,0),m,k_); plate('Glow'+t_,(.25,8,.7),(sx*10.95,4.4,0),cyan,k_); plate('Corner'+t_,(1.4,4.6,1.8),(sx*10.2,9.6,0),m,k_,rz=sx*42)
    plate('Top',(17.6,1.4,1.8),(0,11.2,0),m,k_); plate('GlowTop',(15,.25,.7),(0,10.45,0),cyan,k_)
s.n('Launcher','Node3D',script=s.e('Script','res://space/launcher.gd'),reach=RAIL); refs('road = NodePath("../Road")','road'); sound(s,'Whoosh','rocket','Launcher',2,260,40); s.nodes[-1]=s.nodes[-1].rstrip()+f'\nposition = {V(*on(JF,0,2)[0])}\n'
# catching ship
g=group('Catcher'); q0=on(JT,0)[0]; block('Hull',(104,10,40),(q0[0]+54,42.9,239),hullb,parent=g); plate('Belt',(104.6,1.4,40.4),(q0[0]+54,45.6,239),hullo,g); plate('Belly',(80,6,26),(q0[0]+54,35.4,239),hulld,g); plate('Nose',(10,7,30),(q0[0]+108,42,239),hulld,g); block('Pad',(26,3.0,21.6),(q0[0]+13.2,46.9,239),hulld,parent=g)
for i,sz in enumerate((-1,1)): plate(f'Edge{i}',(104,.4,.8),(q0[0]+54,48.0,239+sz*19.64),hazard,g)
block('House',(20,13,9),(q0[0]+58,54.4,254),hullw,parent=g); plate('HouseGlass',(20.4,2.0,7),(q0[0]+58,58.4,253.6),window,g); plate('HouseRoof',(22,.7,11),(q0[0]+58,61.2,254),hulld,g); plate('HouseUp',(9,4,6),(q0[0]+60,63.4,254.6),hullo,g); look('Mast',cylm(.12,.3,12,steel,8),T(q0[0]+62,71,255),g); look('MastLamp',ballm(.5,beacon,10),T(q0[0]+62,77.2,255),g); look('Dish',cylm(2.8,.5,1.1,white,16),T(q0[0]+54,64.4,254,rx=30,rz=25),g)
for i,(x,z,ry,m) in enumerate(((q0[0]+36,255,0,hullo),(q0[0]+43,255,0,red),(q0[0]+40,223.4,0,hullb),(q0[0]+47,223.2,0,hullo),(q0[0]+36,252,0,white))): crate_stack(x,47.9,z,ry,m,g,i)
crate_stack(q0[0]+43,50.7,223.3,3,white,g,'t')
for i in range(5): # arms with lamps that show where to land
    (x,y,z),r=on(JT+4+i*9,0); k_=group(f'Guide{i}',(x,y,z),r,g)
    for t_,sx in(('L',-1),('R',1)): plate('Arm'+t_,(.7,7-i*.8,.7),(sx*(13.5-i*.3),2.4-i*.4,0),darks,k_,rz=-sx*24); plate('Foot'+t_,(2.8,.5,.9),(sx*11.6,-.7,0),darks,k_); look('Lamp'+t_,ballm(.55,beacon,10),T(sx*(15.0-i*.45),5.8-i*.8,0),k_)
# things about the rock: derricks, huts, crystals and loose stones
MET=json.load(open('tools/levels/space_road.json')); s.n('Site','Node3D'); g='Site'
heights=json.load(open('tools/levels/space_heights.json')) if os.path.exists('tools/levels/space_heights.json') else None
def ground(x,z):
    if not heights: return 72.0
    n_=heights['n']; c=heights['cell']; i=int(round((x+n_*c/2)/c)); j=int(round((z+n_*c/2)/c)); return heights['y'][max(0,min(n_-1,j))*n_+max(0,min(n_-1,i))]
def steep(x,z,r_=2.5): h=[ground(x+a,z+b) for a in(-r_,0,r_) for b in(-r_,0,r_)]; return max(h)-min(h)
def derrick(i,x,z,k_=1.0):
    y=ground(x,z)-.6; q=group(f'Derrick{i}',(x,y,z),i*37,g); h_=17*k_
    for a in range(4):
        sx,sz=a%2*2-1,a//2*2-1; beam(f'Leg{a}',(sx*3.2*k_,0,sz*3.2*k_),(sx*.8*k_,h_,sz*.8*k_),.45,yellow,q)
    for j in range(3): w=6.0*k_*(1-.24*(j+1)); y_=h_*(j+1)/4; [plate(f'Bar{j}{e}',(w,.28,.28),(0,y_,e*w/2),yellow,q) for e in(-1,1)]; [plate(f'Bar{j}{e}z',(.28,.28,w),(e*w/2,y_,0),yellow,q) for e in(-1,1)]
    plate('Head',(2.4,1.6,2.4),(0,h_+.5,0),darks,q); look('Pipe',cylm(.35,.35,h_,steel,10),T(0,h_/2,0),q); look('Lamp',ballm(.4,beacon,8),T(0,h_+1.8,0),q); s.n('Body','StaticBody3D',q); s.n('Shape','CollisionShape3D',q+'/Body',transform=T(0,4,0),shape=box_shape((round(6.0*k_,1),8,round(6.0*k_,1))))
spots=[]
def clear(x,z,r_): return road_gap(x,z)>r_+12.5 and all(hypot(x-a,z-b)>r_+c for a,b,c in spots)
for i,(x,z,k_) in enumerate(((-38,-91,1.1),(88,-46,1.0),(40,92,1.15),(-84,52,.9),(96,38,.8))): derrick(i,x,z,k_); spots.append((x,z,5))
def hut(i,x,z,ry,m): # half a drum on the ground
    y=ground(x,z)+.2; q=group(f'Hut{i}',(x,y,z),ry,g); s.n('Body','StaticBody3D',q); look('Shell',cylm(3.2,3.2,9,m,18),T(0,0,0,rx=90),q); [look(f'Hoop{j}',cylm(3.32,3.32,.4,darks,18),T(0,0,j*3.6,rx=90),q) for j in(-1,0,1)]; plate('Door',(1.7,2.3,.3),(0,.9,4.45),orange,q); plate('Glass',(.9,.7,.2),(1.5,1.6,4.45),window,q); s.n('Shape','CollisionShape3D',q+'/Body',transform=T(0,1,0),shape=box_shape((5.6,4.4,9.2))); spots.append((x,z,6))
for i,(x,z,ry,m) in enumerate(((-80,-62,60,hullw),(-72,-72,60,hullb),(66,64,200,hullw),(16,-94,20,hullo),(-28,92,170,hullw))): hut(i,x,z,ry,m)
clusters=[]; stones=[[],[],[]]; stone_shapes=[]; s.n('Ore','StaticBody3D',g)
def ore(x,z,k_,num=6):
    y=ground(x,z)
    for j in range(num): a=j*2.4+x; r_=(.2+.32*j)*k_*.8; h_=k_*(3.0-.3*j)*rnd.uniform(.75,1.15); clusters.append((x+r_*cos(a),y+h_*.42-.3,z+r_*sin(a),(k_*.62,h_,k_*.62),rnd.uniform(0,90),-24*sin(a)*min(j,2)*.5,24*cos(a)*-min(j,2)*.5))
    s.n(f'Lump{len(stone_shapes)}','CollisionShape3D',g+'/Ore',transform=T(x,y+.6*k_,z),shape=s.r('CylinderShape3D',height=round(2.6*k_,2),radius=round(.9*k_,2))); stone_shapes.append(1); spots.append((x,z,1.6*k_))
for x,z,k_ in((14,2,1.7),(-22,8,1.3),(20,-26,1.2),(2,22,1.5),(-32,-22,1.1),(34,12,1.4)): ore(x,z,k_)
t=0
while len(clusters)<300 and t<4000:
    t+=1; a=rnd.uniform(0,6.28); r_=rnd.uniform(24,98); x,z=r_*cos(a),r_*sin(a); k_=rnd.uniform(.5,1.35)
    if clear(x,z,2.0) and steep(x,z)<4.5 and hypot(x+34,z+7)>10: ore(x,z,k_,rnd.choice((4,5,6)))
many('Crystals',cylm(.16,1.0,1.0,crystal,5),clusters,g)
def stone(x,z,k_,solid=True):
    i=rnd.randrange(3); y=ground(x,z)+k_*.25; stones[i].append((x,y,z,k_,rnd.uniform(0,360),rnd.uniform(-25,25),rnd.uniform(-25,25)))
    if solid: s.n(f'Lump{len(stone_shapes)}','CollisionShape3D',g+'/Ore',transform=T(x,y,z),shape=s.r('SphereShape3D',radius=round(k_*.8,2))); stone_shapes.append(1)
t=0
while sum(map(len,stones))<120 and t<6000:
    t+=1; a=rnd.uniform(0,6.28); r_=rnd.uniform(20,103); x,z=r_*cos(a),r_*sin(a); k_=rnd.choice((.5,.7,.9,1.4,2.2))
    if clear(x,z,k_) and hypot(x+34,z+7)>12: stone(x,z,k_,k_>.6)
for i in range(3): many(f'Stones{i}',s.r('ArrayMesh') if 0 else bm[i],stones[i],g,material_override=rockp)
# floodlights on the terrace
fl=[]
for d in range(1078,1400,26):
    for sd in((1,) if d<1290 else (1,)):
        if abs(d-DRILL)<9 or any(abs(d-q)<7 for q in LASERS): continue
        p,r=on(d,sd*11.3); fl.append((p,r))
many('FloodPosts',cylm(.12,.16,6,darks,8),[(p[0],p[1]+2.4,p[2],1,0) for p,r in fl],g); many('FloodArms',box_mesh((2.2,.16,.16),darks),[(on(0,0)[0][0]*0+p[0]-cos(r*pi/180)*1.0,p[1]+5.4,p[2]+sin(r*pi/180)*1.0,1,r) for p,r in fl],g); many('FloodLamps',box_mesh((.9,.25,1.5),lampw),[(p[0]-cos(r*pi/180)*2.0,p[1]+5.25,p[2]+sin(r*pi/180)*2.0,1,r) for p,r in fl],g,cast_shadow=0)
# captured rocks in tow beside the road, and loose ones all round
s.n('Space','Node3D'); g='Space'; far=[[],[],[]]; solid=[]
def tow(i,d,sd,out,up,k_):
    p,r=on(d,sd*out,up); far[i%3].append((*p,k_,i*50,i*20,0)); s.n(f'Tow{i}','StaticBody3D',g,transform=T(*p)); s.n('Shape','CollisionShape3D',f'{g}/Tow{i}',shape=s.r('SphereShape3D',radius=round(k_*.85,1)))
    for e in(-9,9): rope((p[0],p[1]-k_*.3,p[2]),on(d+e,sd*10.5,0)[0],.12)
    look(f'Band{i}',s.r('TorusMesh',material=hullo,inner_radius=round(k_*.98,2),outer_radius=round(k_*1.1,2),rings=24,ring_segments=5),T(*p,rx=90,ry=r),g)
for i,(d,sd,out,up,k_) in enumerate(((206,1,30,2,8),(276,-1,32,-6,9),(738,1,31,-3,9),(878,1,30,4,8),(1540,1,33,3,10),(1612,-1,34,-2,11),(1690,1,32,2,9),(2124,-1,32,4,9),(2180,1,28,3,7))): tow(i,d,sd,out,up,k_)
def near_road(x,y,z,r_): return min(dist((x,y,z),a) for a in S[::8])<r_+24
t=0
while sum(map(len,far))<230 and t<9000:
    t+=1; a=rnd.uniform(0,6.28); r_=rnd.choice((rnd.uniform(130,290),rnd.uniform(130,290),rnd.uniform(300,520))); x,z=r_*cos(a),r_*sin(a); y=rnd.choice((rnd.uniform(-60,25),rnd.uniform(-10,150),rnd.uniform(105,190))); k_=rnd.choice((.8,1.2,1.8,2.6,4,6,9,14))
    # Nothing that could be mistaken for something in the way.
    if not near_road(x,y,z,k_*1.3) and not(80>y>-60 and hypot(x,z)<135+k_) and not(x>60 and abs(z-239)<34 and y>30 and y<110) and not(-40<x<90 and abs(z-239)<30): far[rnd.randrange(3)].append((x,y,z,k_,rnd.uniform(0,360),rnd.uniform(0,360),rnd.uniform(0,360)))
for i in range(3): many(f'Boulders{i}',bm[i],far[i],g,material_override=rockp,cast_shadow=0)
# a station far off, and traffic
q=group('Wheel',(-330,150,-470),20,g,rx=62); look('Ring',s.r('TorusMesh',material=hullw,inner_radius=74.0,outer_radius=88.0,rings=40,ring_segments=8),T(0,0,0),q); look('Lights',s.r('TorusMesh',material=window,inner_radius=86.0,outer_radius=88.8,rings=40,ring_segments=4),T(0,0,0),q); look('Hub',cylm(12,12,34,hullb,16),T(0,0,0),q); [plate(f'Spoke{j}',(152,4,6),(0,0,0),hulld,q,ry=j*60) for j in range(3)]
q=group('Convoy',(470,-60,-240),-30,g)
for j in range(3): plate(f'Ship{j}',(24,16,80),(j*70,j*18,j*50),(hullb,hullo,hullw)[j],q); plate(f'Bridge{j}',(16,12,12),(j*70,j*18+13,j*50+28),hullw,q); plate(f'Glow{j}',(16,8,1),(j*70,j*18,j*50+40.4),cyan,q)
sh=s.e('Script','res://space/shuttle.gd')
for i,(mid,rad,sp,dl,m) in enumerate((((0,112,0),(150,120),19,0,hullo),((60,96,-60),(150,95),-15,4,hullw),((-40,30,30),(170,150),13,11,hullb))):
    q=f'Shuttle{i}'; s.n(q,'Node3D',script=sh,middle=V(*mid),radius=f'Vector2({rad[0]}, {rad[1]})',speed=float(sp),delay=float(dl)); plate('Body',(5,3.6,11),(0,0,0),m,q); plate('Nose',(3.8,2.4,3),(0,-.3,-6.6),hullw,q); plate('Glass',(3.4,.9,.3),(0,.5,-8.0),window,q); plate('Load',(4.4,2,6),(0,-2.6,1),darks,q); [look(f'Pod{e}',cylm(1.2,1.2,5,steel,12),T(e*3.6,0,3,rx=90),q) for e in(-1,1)]; [look(f'Flame{e}',cylm(1.0,.1,8,flame,10,cap_top='false',cap_bottom='false'),T(e*3.6,0,9.4,rx=-90),q,cast_shadow=0) for e in(-1,1)]
    if sp<0: s.nodes=[a_.replace('speed = %s'%float(sp),'speed = %s'%float(-sp)) for a_ in s.nodes]
many('Cables',cylm(1.0,1.0,1.0,cable,5),cables,cast_shadow=0)
# start board and the few other signs, all of them flat
s.n('Gantries','Node3D')
for i,(n_,d,t1) in enumerate((('Start',0,'NOWHERE ROCK'),('Launch',JF-RAIL-34,'ORE EXPRESS'))):
    (x,y,z),r=on(d,0); s.n(n_,'Node3D','Gantries',transform=T(x,y,z,ry=r)); g='Gantries/'+n_
    for q_,sx in(('L',-11.3),('R',11.3)): plate('Post'+q_,(1.1,10.4,1.1),(sx,4.0,0),hullo,g); plate('Foot'+q_,(1.5,1.2,1.5),(sx,-.2,0),darks,g); look('Lamp'+q_,ballm(.42,beacon,10),T(sx,9.7,0),g)
    plate('Beam',(23.6,2.7,.7),(0,7.6,0),hulld,g); plate('Edge',(24,.35,.9),(0,9.1,0),hazard,g); plate('EdgeLow',(24,.35,.9),(0,6.1,0),hazard,g); text('Title',t1,T(0,7.6,.37),120,g,'Color(1.3, 0.95, 0.45, 1)',px=.0165,out=0)
s.n('Arrows','Node3D'); ab=0; d=60; board=hulld
while d<LEN-30:
    b=bend(d)
    if abs(b)>15 and not(BAY0-10<d<CB+30) and not(TUN[0]-10<d<TUN[1]+6) and not(JF-60<d<JT+60):
        side=(1 if b>0 else -1)
        if not is_open(d,side): (x,y,z),r=on(d,side*10.25,2.75); q_=f'Board{ab}'; ab+=1; s.n(q_,'Node3D','Arrows',transform=T(x,y,z,ry=r+side*-38)); plate('Back',(3.2,1.4,.14),(0,0,0),board,'Arrows/'+q_); plate('Pole',(.16,2.6,.16),(0,-1.7,-.1),darks,'Arrows/'+q_); text('Text','<<<' if b>0 else '>>>',T(0,.05,.09),110,'Arrows/'+q_,'Color(1.3, 0.85, 0.2, 1)'); d+=13
    d+=3
print('arrow boards',ab)
# crates, pads and coins
s.n('ItemCrates','Node3D'); ic=s.e('PackedScene','res://items/item_crate.tscn'); q=0
for d in(190,350,640,870,1085,1262,1490,1700,2036,2214):
    for sd in(-5.4,-1.8,1.8,5.4): (x,y,z),_r=on(d,sd); s.n(f'Crate{q}',None,'ItemCrates',inst=ic,transform=T(x,y,z)); q+=1
for x,z in((-10,-36),(-14,-40)): s.n(f'Crate{q}',None,'ItemCrates',inst=ic,transform=T(x,ground(x,z)+.1,z)); q+=1
s.n('Bumps','Node3D'); rmp=s.e('PackedScene','res://levels/ramp.tscn')
for i,(d,sd) in enumerate(((92,3.2),(1662,-3))):
    (x,y,z),r=on(d,sd); s.n(f'Ramp{i}',None,'Bumps',inst=rmp,transform=Tt(x,y,z,slope(d+3,6),r))
    for x_ in(-1.2,1.2): (a,b,c),_=on(d+19,sd+x_,3.4); s.n(f'Crate{q}',None,'ItemCrates',inst=ic,transform=T(a,b,c)); q+=1
s.n('BoostPads','Node3D')
for i,(d,sd) in enumerate(((46,-3.4),(140,3),(262,-3),(358,0),(504,0),(674,3),(770,-3),(946,2.8),(1062,-2.8),(1232,3),(1300,-2.6),(1440,0),(1536,-3),(1600,3),(1734,-2.4),(1734,2.4),(2070,3),(2170,-3),(2236,3))): (x,y,z),r=on(d,sd,.01); s.n(f'Pad{i}',None,'BoostPads',inst=bp,transform=Tt(x,y,z,slope(d),r))
s.n('Props','Node3D'); can=s.e('PackedScene','res://space/canister.tscn'); cone=s.e('PackedScene','res://levels/cone.tscn'); k=0
def prop(at,what=None,ry=0):
    global k; s.n(f'Prop{k}',None,'Props',inst=what or can,transform=T(*at,ry=ry)); k+=1
for d,m_,w_ in((70,4,can),(226,3,can),(330,3,can),(986,4,can),(1100,3,cone),(1252,4,can),(1318,3,can),(1524,3,can),(1652,4,can),(2050,4,can),(2100,3,can),(2250,4,cone)):
    sg=(-1)**k
    for i in range(m_): prop(on(d+i*3.4,sg*(4.8-(i%2)*1.5),.03)[0],w_)
for x,z in((268,44),(269.4,46),(267.6,66),(234,82),(233,84),(235.4,83)): prop((x,61.65,z))
for d,sd in((BAY0+14,13),(BAY0+38,-13),(BAY0+63,13.4),(BAY0+90,-13)): [prop(on(d+i*1.4,sd,.2)[0]) for i in range(2)]
ws=s.e('Script','res://items/weapon_spot.gd'); s.n('Weapons','Node3D')
for q_,(k_,at) in enumerate(((21,(272,62.1,96)),(19,on(BAY0+58,14,.6)[0]),(18,on(980,8.4,.5)[0]),(15,(14,ground(14,-8)+.5,-8)),(21,on(1590,8.4,.5)[0]),(19,(q0[0]+66,48.4,224)),(18,on(2222,-8.4,.5)[0]))): s.n(f'Spot{q_}','Marker3D','Weapons',transform=T(*at),script=ws,kind=k_,seconds=25.0)
# the crew, near where the road has walls
s.nodes.append('[node name="Crowd" type="Node3D" parent="." node_paths=PackedStringArray("road", "race")]\n'+f'script = {s.e("Script","res://people/crowd.gd")}\nroad = NodePath("../Road")\nrace = NodePath("../Race")\n')
WK=[s.e('PackedScene',q_) for q_ in('res://space/bowl_head.tscn','res://space/bucket_head.tscn','res://people/inspector.tscn','res://people/subject_zero.tscn')]; q=0; coats=((.98,.78,.1),(.85,.45,.3),(.5,.7,.85),(.6,.75,.45),(.8,.6,.85),(.9,.85,.75))
def person(kind,d,sd,c_=None):
    global q
    (x,y,z),r=on(d,sd,.16); s.n(f'Person{q}',None,'Crowd',inst=WK[kind],transform=T(x,y,z,ry=r+(90 if sd>0 else -90)),**({'paint':col(c_)} if c_ else {})); q+=1
stripes=[]
for ci,(d,many_) in enumerate(((14,4),(2262,3),(BAY0+12,2),(BAY1-10,2),(1000,3),(1092,2),(1218,3),(1310,3),(2030,3),(2052,2))):
    for i in range(8): (x,y,z),r=on(d,-6.3+i*1.8,.012); stripes.append((x,y,z,1,r,slope(d,3)))
    for i in range(many_): person((i+ci)%2,d+(i-(many_-1)/2)*1.6,8.7*(-1)**i,coats[(ci*3+i)%6])
for d,sd in((1016,8.7),(2024,-8.7)): person(2,d,sd)
person(3,2236,9); many('Boards',box_mesh((.9,.02,3.6),s.mat((.62,.6,.55),0,.8)),stripes,cast_shadow=0)
tail=G_[G_.index("s.n('Karts','Node3D')"):G_.index("s.save('levels/lab_track.tscn')")]; exec(tail)
s.nodes=[q_.replace('camera = NodePath("../RaceCamera")','track_name = "Nowhere Rock"\ncamera = NodePath("../RaceCamera")').replace('far = 750.0','far = 900.0') for q_ in s.nodes]
s.n('Adrift','Camera3D',script=s.e('Script','res://space/adrift.gd'),far=900.0)
s.save('space/space_track.tscn')
# a gas canister to knock about. No writing on it
s=Scene(); s.n('Canister','RigidBody3D',None,script=s.e('Script','res://levels/loose_thing.gd'),collision_layer=32,collision_mask=63,mass=5.0); s.nodes[-1]=s.nodes[-1].replace('type="RigidBody3D"]','type="RigidBody3D" groups=["props"]]')
o=s.mat((.8,.36,.08),.1,.5); h=s.mat((.2,.21,.23),.4,.5); w=s.mat((.85,.84,.8),0,.5); s.cyl('Body',.36,.36,.84,(0,.5,0),o); s.cyl('Band',.368,.368,.16,(0,.5,0),w); s.cyl('Foot',.38,.38,.1,(0,.05,0),h); s.cyl('Shoulder',.16,.36,.14,(0,.99,0),o); s.cyl('Valve',.09,.12,.16,(0,1.12,0),h)
s.n('Shape','CollisionShape3D',transform=T(0,.56,0),shape=s.r('CylinderShape3D',height=1.12,radius=.38)); sound(s,'Knock','clang',far=40,db=-8); s.save('space/canister.tscn')
# the crew: dummies in whatever kept the air in
i0=G_.index("def cap(n,m,rad"); exec(G_[i0:G_.index("def body(sk)")]); exec(G_[G_.index('def hips()'):G_.index("hips(); cap('PaintHips'")]); exec(G_[G_.index('def joint(n,a'):G_.index("joint('Torso','Hips',*WAIST)")]); exec(G_[G_.index('def walker(path'):G_.index('def golfer(p')])
def suited(p,x=0):
    global suit,tape
    bystander(p,x); suit=s.mat((.78,.76,.7),0,.95); tape=s.mat((.6,.62,.65),.6,.4); glove=s.mat((.95,.75,.1),0,.6); boot=s.mat((.2,.36,.24),0,.7)
    if p=='Torso':
        cylr('Suit',suit,.222,.24,.42,(0,.02,.0)); cylr('Tape',tape,.236,.238,.05,(0,-.06,0)); cylr('Tape2',tape,.226,.23,.04,(0,.14,0)); cylr('Collar',tape,.17,.2,.07,(0,.27,0)); [cylr(f'Bottle{e}',s.mat((.5,.12,.08) if e<0 else (.16,.4,.24),0,.25),.085,.09,.36,(e*.105,.05,.3)) for e in(-1,1)]; [cylr(f'Neck{e}',s.mat((.95,.93,.88),0,.5),.03,.075,.12,(e*.105,.28,.3)) for e in(-1,1)]; bxr('Strap',s.mat((.12,.12,.13)),(.34,.05,.06),(0,.1,.24))
    elif p=='Hips': cylr('Pants',suit,.225,.2,.2,(0,-.12,0))
    elif p=='Arm': cap('Sleeve',suit,.088,.32,T(0,.0,0)); cylr('Tape',tape,.09,.09,.04,(0,-.06,0))
    elif p=='Forearm': cap('Sleeve',suit,.083,.27,T(0,.03,0)); ball('Glove',glove,.098,(0,-.14,0)); cylr('Cuff',glove,.09,.075,.07,(0,-.07,0))
    elif p=='Thigh': cap('Leg',suit,.1,.34)
    elif p=='Shin': cap('Leg',suit,.09,.26,T(0,.05,0)); cylr('Boot',boot,.1,.095,.16,(0,-.09,0)); bxr('BootToe',boot,(.16,.1,.3),(0,-.12,-.055))
def bowl(p,x=0):
    suited(p,x)
    if p=='Head': bub=s.r('StandardMaterial3D',transparency=1,albedo_color='Color(0.75, 0.92, 1, 0.16)',roughness=0.05,rim_enabled='true',rim=1.0); s.n('Bowl','MeshInstance3D',P,transform=T(0,.02,0),mesh=s.r('SphereMesh',material=bub,radius=.33,height=.62,radial_segments=18,rings=9),cast_shadow=0); cylr('Rim',s.mat((.7,.85,.9),.1,.2),.2,.2,.035,(0,-.24,0))
def bucket(p,x=0):
    suited(p,x); tin=s.mat((.55,.57,.6),.7,.4)
    if p=='Head': cylr('Bucket',tin,.19,.26,.3,(0,.24,.01)); cylr('BucketRim',tin,.272,.272,.03,(0,.095,.01)); cylr('BucketBand',s.mat((.7,.14,.08),0,.6),.222,.234,.05,(0,.23,.01)); s.n('Handle','MeshInstance3D',P,transform=T(0,.12,.05,rx=62),mesh=s.r('TorusMesh',material=s.mat((.12,.12,.13)),inner_radius=.268,outer_radius=.284,rings=18,ring_segments=5))
walker('space/bowl_head.tscn',0,bowl,'Color(0.98, 0.78, 0.1, 1)',YP,SQ,'grumble',dict(hit_cost=14.0)); walker('space/bucket_head.tscn',0,bucket,'Color(0.85, 0.45, 0.3, 1)',YP,SQ,'grumble',dict(hit_cost=14.0))
if os.environ.get('BENDS'):
    for d_ in range(0,2270,20): print(d_,'%+.0f'%bend(d_),'L' if is_open(d_,-1) else '-','R' if is_open(d_,1) else '-','%.2f'%tan(slope(d_)*pi/180),end=' | ')
