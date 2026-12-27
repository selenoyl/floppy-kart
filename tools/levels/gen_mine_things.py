# Everything in the mine besides rock, road, timber and rails. Run by gen_mine.py.
def wav(n): return s.e('AudioStream',f'res://mine/{n}.wav')
planks_=s.mat((.4,.28,.18),0,.95); iron=s.mat((.27,.28,.32),.3,.6); rust=s.mat((.45,.24,.14),.1,.9); dark=s.mat((.1,.1,.12),0,.9); warmglow=glow((1.5,1.05,.5)); hazard_=s.r('ShaderMaterial',shader=s.e('Shader','res://levels/hazard.gdshader')); cream='Color(1, 0.9, 0.7, 1)'
def ground(x,y,z,far=60): # the floor of the cave below there
    p=np.array([(x,y-i*.1,z) for i in range(int(far*10))]); f=inrock(p); i=np.where(f>0)[0]; return p[i[0]][1] if len(i) and i[0]>0 else None
def beside(d,side,room=2.0,high=4.0): # a spot on the floor there, with some air around it
    q=on(d,side,1.5)[0]; y=ground(*q,far=9)
    if y is None: return None
    ring=np.array([(q[0]+cos(a)*r_,y+h,q[2]+sin(a)*r_) for a in np.arange(0,6.3,.8) for r_ in(0,room) for h in(.9+room*.2,high)])
    if np.any(inrock(ring)>-.1): return None
    h_=np.hypot(flat[:,0]-q[0],flat[:,2]-q[2]); near=(h_<room+11.4)&(np.abs(flat[:,1]-y)<8)
    return None if near.any() else (q[0],y,q[2])
# the drop
s.n('Shaft','Node3D',script=s.e('Script','res://mine/mine_drop.gd')); refs('road = NodePath("../Road")\ncushion = NodePath("Cushion")','road','cushion')
rubber=s.r('ShaderMaterial',shader=s.e('Shader','res://mine/rubber.gdshader'))
s.n('Cushion','MeshInstance3D','Shaft',transform=T(0,-.5,7),cast_shadow=0,extra_cull_margin=8.0,mesh=s.r('SphereMesh',material=rubber,radius=17.0,height=11.0,radial_segments=72,rings=36))
s.n('Neck','MeshInstance3D','Shaft',transform=T(0,1.2,-13.2,rx=-78),mesh=s.r('CylinderMesh',material=s.mat((.86,.27,.4),0,.4),top_radius=3.6,bottom_radius=2.2,height=9.0,radial_segments=24,rings=1,cap_top='false',cap_bottom='false'))
s.n('Mouth','MeshInstance3D','Shaft',transform=T(0,2.1,-17.6,rx=-78),mesh=s.r('TorusMesh',material=s.mat((.75,.2,.33),0,.4),inner_radius=2.9,outer_radius=3.9,rings=28,ring_segments=8))
s.n('Wind','AudioStreamPlayer','Shaft',stream=wav('shaft_wind'),volume_db=-60.0)
s.n('Raspberry','AudioStreamPlayer3D','Shaft',transform=T(0,3,7),stream=wav('raspberry'),volume_db=5.0,unit_size=26.0,max_distance=260.0,max_polyphony=5)
puff(s,'Gas','Shaft',(.75,.85,.45),26,1.3,1.5,5,13,24,(0,1.5,0),one_shot='true',explosiveness=.7,transform=T(0,2.3,-18,rx=-72))
s.n('Streaks','CPUParticles3D','Shaft',emitting='false',cast_shadow=0,amount=46,lifetime=.55,local_coords='true',mesh=s.r('BoxMesh',size=V(.05,3.2,.05),material=s.r('StandardMaterial3D',shading_mode=0,transparency=1,albedo_color='Color(0.85, 0.9, 1, 0.3)')),emission_shape=3,emission_box_extents=V(9,3,9),direction=V(0,1,0),spread=0.0,gravity=V(0,0,0),initial_velocity_min=48.0,initial_velocity_max=60.0)
# ore carts on their rails, and the lamps that warn for them
s.n('Warnings','Node3D'); red_=glow((2.4,.25,.12)); lampsw=[[],[]]
for i,q_ in enumerate((*mr.MOUTHS1,*mr.MOUTHS2)):
    d,g=q_[2],q_[3]; way=-1 if True else 1
    c,yaw=on(d-7.5,g*11.0,0); s.n(f'Post{i}','Node3D','Warnings',transform=T(*c,ry=yaw)); par=f'Warnings/Post{i}'
    plate('Pole',(.28,6.4,.28),(0,.3,0),iron,par); plate('Board',(1.7,1.0,.16),(0,3.1,0),dark,par); look('Lamp',ballm(.33,red_,10),T(0,3.1,.12),par); lampsw[0 if i<len(mr.MOUTHS1) else 1].append(f'NodePath("../Warnings/Post{i}/Lamp")')
def carts(n,pts,lamps__,**k):
    s.n(n,'Node3D',script=s.e('Script','res://mine/mine_carts.gd'),points='PackedVector3Array(%s)'%', '.join(f'{v:.6g}' for p in pts for v in p),**k); refs('warnings = [%s]'%', '.join(lamps__),'warnings')
    s.n('Roll','AudioStreamPlayer3D',n,stream=wav('cart_roll'),volume_db=2.0,unit_size=9.0,max_distance=90.0)
carts('Runaways',mr.RAIL1,lampsw[0],speed=17.0,seconds_between=12.0,in_a_row=2); carts('Runaways2',mr.RAIL2,lampsw[1],speed=15.0,seconds_between=9.0,in_a_row=3)
# the stamp mill, over the road
SM=884; (x,y,z),r=on(SM); s.n('Stamps','Node3D',transform=Tt(x,y,z,slope(SM),r),script=s.e('Script','res://mine/mine_stamps.gd')); refs('heads = [NodePath("Head0"), NodePath("Head1"), NodePath("Head2")]','heads')
for i,x_ in enumerate((-4.9,0,4.9)):
    s.n(f'Head{i}','Node3D','Stamps',transform=T(x_,5.4,0)); q_=f'Stamps/Head{i}'
    plate('Block',(4.2,1.5,3.2),(0,.95,0),iron,q_); plate('Stripes',(4.24,.4,3.24),(0,.24,0),hazard_,q_); look('Rod',cylm(.42,.42,8.0,rust,12),T(0,5.6,0),q_)
    s.n('Thump','AudioStreamPlayer3D',q_,stream=wav('stamp'),volume_db=3.0,unit_size=9.0,max_distance=110.0,pitch_scale=(.92,1.0,1.1)[i]); puff(s,'Dust',q_,(.55,.45,.38),12,.5,.4,3,6,85,(0,-3,0),one_shot='true',explosiveness=1.0)
for g in(-1,1):
    for z_ in(-1.9,1.9): plate(f'Leg{g}{z_}',(.8,15,.8),(g*11.3,6.2,z_),planks_,'Stamps')
for z_ in(-1.9,1.9): plate(f'Top{z_}',(24,1.1,.8),(0,9.2,z_),planks_,'Stamps')
plate('Lid',(24,.5,5.2),(0,13.4,0),planks_,'Stamps')
for g in(-1,0,1): plate(f'Guide{g}',(1.6,1.4,2.8),(g*4.9,9.2,0),rust,'Stamps')
# belts in the road, one for you and one against
def belt_look(sp,c): return s.r('ShaderMaterial',shader=s.e('Shader','res://mine/belt.gdshader'),**{'shader_parameter/speed':float(sp),'shader_parameter/paint':col(c)})
s.n('Belts','Node3D'); fwd,back=belt_look(9,(.3,.95,.4)),belt_look(-7,(1,.25,.15))
for i,(a_,b_,sd,sp,m_) in enumerate(((1066,1112,-4.2,9,fwd),(1066,1112,4.2,-7,back),(1136,1184,4.2,9,fwd),(1136,1184,-4.2,-7,back))): s.n(f'Belt{i}','Node3D','Belts',script=s.e('Script','res://mine/mine_belt.gd'),**{'from':float(a_),'to':float(b_)},side=sd,speed=float(sp),material=m_); refs('road = NodePath("../../Road")','road')
# bats
batm=s.r('ShaderMaterial',shader=s.e('Shader','res://mine/bat.gdshader'))
for i,(d,h_) in enumerate(((168,8),(1885,13))):
    p=on(d)[0]; top=hit(p+(0,3,0),(0,1,0),60,.2); q_=np.minimum(top[1]-1.2,p[1]+24); a_,b_=on(d-24)[0],p; w_=(a_-b_); w_/=np.linalg.norm(w_)
    s.n(f'Bats{i}','MultiMeshInstance3D',transform=T(p[0],q_,p[2]),script=s.e('Script','res://mine/mine_bats.gd'),way=V(*w_),drop=float(q_-p[1]-4.2),material_override=batm,cast_shadow=0); s.n('Squeak','AudioStreamPlayer3D',f'Bats{i}',stream=wav('bats'),volume_db=2.0,unit_size=14.0,max_distance=90.0)
s.n('Headlight','SpotLight3D',light_color='Color(1, 0.9, 0.72, 1)',light_energy=1.6,light_specular=.2,spot_range=46.0,spot_attenuation=.8,spot_angle=34.0,spot_angle_attenuation=.7,shadow_enabled='false')
# the crusher at the end of the second rails, and belts that carry off what comes out
spin=s.e('Script','res://army/spinner.gd'); cx,cy,cz=172,54.2,2; gy=ground(cx,cy,cz) or 48
s.n('Crusher','Node3D',transform=T(cx-4,gy,cz)); h_=cy-gy
plate('Hopper',(9,3.4,11),(0,h_-2.6,0),rust,'Crusher'); plate('Inside',(7.6,.2,9.6),(0,h_-.85,0),dark,'Crusher'); plate('Stripes',(9.2,.5,11.2),(0,h_-1.1,0),hazard_,'Crusher')
for g in(-1,1):
    s.n(f'Drum{g}','Node3D','Crusher',transform=T(g*1.9,h_-.9,0),script=spin,axis=V(0,0,1),speed=-g*.35); look('Roll',cylm(1.7,1.7,9.2,iron,12),T(0,0,0,rx=90),f'Crusher/Drum{g}')
    for j in range(8): plate(f'Tooth{j}',(.5,.5,9.0),(1.75*cos(j*pi/4),1.75*sin(j*pi/4),0),rust,f'Crusher/Drum{g}',rz=j*45)
    for z_ in(-4.6,4.6): plate(f'Leg{g}{z_}',(.8,max(h_-4,1),.8),(g*3.8,max(h_-4,1)/2-.3,z_),iron,'Crusher')
block('CrusherBody',(9,max(h_,2),11),(cx-4,gy+h_/2-.6,cz),None,mesh=False)
ore=s.r('SphereMesh',material=s.r('ShaderMaterial',shader=s.e('Shader','res://mine/lumps.gdshader'),**{'shader_parameter/speed':3.0,'shader_parameter/far':40.0}),radius=.5,height=.8,radial_segments=6,rings=3)
def conveyor(n,a,b): # an endless belt with ore on it, on its own trestle
    a,b=np.array(a,float),np.array(b,float); l=np.linalg.norm(b-a); w_=(b-a)/l; yaw=atan2(-w_[0],-w_[2])*180/pi; pitch=asin(w_[1])*180/pi; mid=(a+b)/2
    s.n(n,'Node3D'); plate('Bed',(2.6,.35,l),mid,iron,n,ry=yaw,rx=pitch); plate('Rubber',(2.1,.08,l-.4),mid+(0,.22,0),belt_look(-3,(.2,.2,.22)) if False else dark,n,ry=yaw,rx=pitch); side=np.cross((0,1,0),w_); side/=np.linalg.norm(side)
    for j in range(1,int(l//8)+1):
        p=a+w_*(j*8-3)
        for g in(-1,1):
            f_=ground(*(p+side*g*1.1-(0,.5,0)))
            if f_ is not None and clear_of_road(p-(0,.8,0),np.array((p[0],f_,p[2])),12.5): beam(p+side*g*1.1-(0,.2,0),(p[0]+side[0]*g*1.8,f_-.4,p[2]+side[2]*g*1.8),.4,.4,WOOD)
    rows=[]; u=w_*.5+.5
    for j in range(26): k_=rnd.uniform(.5,1); rows.append((np.array([[k_,0,0,a[0]+side[0]*rnd.uniform(-.5,.5)],[0,k_,0,a[1]+.5],[0,0,k_,a[2]+side[2]*rnd.uniform(-.5,.5)]]),((.3,.85,1) if j%7==3 else (.5,.38,.32))+(1,),(j/26,*u)))
    ore_=s.r('SphereMesh',material=s.r('ShaderMaterial',shader=s.e('Shader','res://mine/lumps.gdshader'),**{'shader_parameter/speed':3.0,'shader_parameter/far':float(round(l,2))}),radius=.5,height=.8,radial_segments=6,rings=3)
    multi('Ore',ore_,rows,n,cast_shadow=0,custom_aabb='AABB(%g, %g, %g, %g, %g, %g)'%(*(np.minimum(a,b)-2),*(np.abs(b-a)+4)))
def heap(n,x,y,z,r_,h,c): look(n,s.r('CylinderMesh',material=s.mat(c,0,1.0),top_radius=r_*.12,bottom_radius=float(r_),height=float(h),radial_segments=9,rings=1),T(x,y+h/2-.3,z,ry=rnd.uniform(0,40)),'Heaps'); s.n(n+'Body','StaticBody3D','Heaps',transform=T(x,y+h/2-.3,z)); s.n('Shape','CollisionShape3D',f'Heaps/{n}Body',shape=s.r('CylinderShape3D',height=float(h),radius=float(r_*.6)))
s.n('Heaps','Node3D')
g1=ground(208,60,-52) or 50; conveyor('Conveyor0',(164,gy+1.2,-2),(206,gy+15,-34)); heap('Ore0',207,ground(207,gy+10,-35) or gy,-35,8,7,(.42,.31,.26))
g2=ground(150,60,40); conveyor('Conveyor1',(166,gy+1.2,8),(196,gy+13,38)); heap('Ore1',197,ground(197,gy+9,39) or gy,39,7,6,(.36,.34,.42))
# item crates, pads, ramps
s.n('ItemCrates','Node3D'); ic=s.e('PackedScene','res://items/item_crate.tscn'); q=0
for d in(150,350,560,800,1030,1240,1450,1660,1870,2310,2420):
    for sd in(-5.4,-1.8,1.8,5.4): (x,y,z),_r=on(d,sd); s.n(f'Crate{q}',None,'ItemCrates',inst=ic,transform=T(x,y,z)); q+=1
for u in(.35,.65): p=mr.RAIL1[3]+(np.array(mr.RAIL1[2])-mr.RAIL1[3])*u; s.n(f'Crate{q}',None,'ItemCrates',inst=ic,transform=T(p[0],p[1]+.1,p[2])); q+=1
RAMPS=((285,-3.2),(1350,3.2),(1600,-3.2),(1760,0))
s.n('Bumps','Node3D'); rmp=s.e('PackedScene','res://levels/ramp.tscn')
for i,(d,sd) in enumerate(RAMPS):
    (x,y,z),r=on(d,sd); s.n(f'Ramp{i}',None,'Bumps',inst=rmp,transform=Tt(x,y,z,slope(d+3,6),r))
    for x_ in(-1.2,1.2): (a,b,c),_=on(d+15,sd+x_,2.3); s.n(f'Crate{q}',None,'ItemCrates',inst=ic,transform=T(a,b,c)); q+=1
s.n('BoostPads','Node3D')
for i,(d,sd) in enumerate(((60,-3.4),(60,3.4),(200,-3),(395,3.2),(520,-3.2),(640,3.2),(760,-3),(850,3.2),(960,-3),(1220,-3),(1300,3.2),(1420,-3.2),(1540,3.2),(1690,3),(1830,-3.2),(1950,3.2),(2030,-3.2),(JF-36,-4),(JF-36,0),(JF-36,4),(2360,3),(2460,-3))): (x,y,z),r=on(d,sd,.01); s.n(f'Pad{i}',None,'BoostPads',inst=bp,transform=Tt(x,y,z,slope(d),r))
# things to plow through
s.n('Props','Node3D'); bar=s.e('PackedScene','res://west/barrel.tscn'); box__=s.e('PackedScene','res://mine/mine_crate.tscn'); k=0
def prop(at,ry=0,what=None):
    global k; s.n(f'Prop{k}',None,'Props',inst=what or (box__ if k%3==1 else bar),transform=T(*at,ry=ry)); k+=1
for d,m_ in((95,4),(250,4),(375,3),(595,4),(930,4),(1210,3),(1395,4),(1505,3),(1720,4),(1910,4),(2000,3),(2340,4),(2390,4),(2475,3)):
    sg=(-1)**k
    for i in range(m_): p_,yw=on(d+i*3.4,sg*(4.8-(i%2)*1.5),.03); prop(p_,yw+i*20)
ws=s.e('Script','res://items/weapon_spot.gd'); s.n('Weapons','Node3D')
for q_,(k_,d,sd) in enumerate(((15,110,8.4),(18,330,-8.4),(16,620,8.4),(19,1015,-8.4),(18,1330,8.4),(21,1640,8.4),(15,1840,-8.4),(18,2330,8.4),(21,2440,-8.4))): s.n(f'Spot{q_}','Marker3D','Weapons',transform=T(*on(d,sd,.5)[0]),script=ws,kind=k_,seconds=25.0)
# boards over the road
s.n('Gantries','Node3D')
for i,(g,d,t1) in enumerate((('Start',0,'CRUMPLE MINE'),('Carts',436,'CARTS CROSSING'),('Works',835,'STAMP MILL'),('Belts',1050,'CONVEYORS'),('Lip',JF-46,'WAY DOWN'),('Yard',2272,'MIND THE NOISE'))):
    (x,y,z),r=on(d,0); s.n(g,'Node3D','Gantries',transform=T(x,y,z,ry=r)); g='Gantries/'+g
    for q_,sx in(('L',-10.9),('R',10.9)): plate('Post'+q_,(.74,9.6,.46),(sx,3.7,0),planks_,g)
    plate('Beam',(22.6,2.5,.5),(0,7.1,0),s.mat((.2,.13,.09),0,.9),g); plate('Edge',(23.4,.4,.7),(0,8.5,0),planks_,g); plate('Low',(23.4,.3,.7),(0,5.75,0),planks_,g); text('Title',t1,T(0,7.1,.28),100,g,cream,out=0,shaded='false')
    for sx in(-8.6,8.6): look(f'Bulb{sx}',ballm(.34,warmglow,8),T(sx,7.1,.42),g)
s.n('Arrows','Node3D'); ab=0; d=60; board=s.mat((.6,.16,.08),0,.8)
stay=[q_[2] for q_ in(*mr.MOUTHS1,*mr.MOUTHS2)]+[SM]
while d<LEN-30:
    b=bend(d) if not JF-40<d<JT+30 else 0
    if abs(b)>30 and all(abs(bend(d+e))<=abs(b)+.01 for e in range(-24,25,3)):
        for e in(-14,0,14):
            if any(abs(d+e-q_)<13 for q_ in stay): continue
            side=(1 if b>0 else -1)*10.25; (x,y,z),r=on(d+e,side,2.0); q_=f'Board{ab}'; ab+=1
            s.n(q_,'Node3D','Arrows',transform=T(x,y,z,ry=r+(1 if b>0 else -1)*-38)); plate('Back',(3.4,1.4,.14),(0,0,0),board,'Arrows/'+q_); plate('Pole',(.16,2.8,.16),(0,-.85,-.13),planks_,'Arrows/'+q_); text('Text','<<<' if b>0 else '>>>',T(0,.05,.1),110,'Arrows/'+q_,cream)
        d+=40
    d+=3
# the yard, and whatever is left lying about along the way
s.n('Yard','Node3D'); shed_n=0; used=[]
def free_spot(d,side,room,high=4.0):
    p=beside(d,side,room,high)
    if p is None or any(hypot(p[0]-a,p[2]-b)<room+c for a,b,c in used): return None
    used.append((p[0],p[2],room)); return p
def shed(d,side):
    global shed_n
    p=free_spot(d,side,5.2,7.0)
    if p is None: return False
    r=on(d)[1]+(90 if side>0 else -90); n=f'Shed{shed_n}'; shed_n+=1; s.n(n,'Node3D','Yard',transform=T(p[0],p[1]-.2,p[2],ry=r)); n='Yard/'+n # its front, +z, to the road
    plate('Walls',(7,4,5),(0,2,0),planks_,n)
    for g in(-1,1): plate(f'Roof{g}',(8,.25,3.4),(0,4.75,g*1.5),rust,n,rx=g*26); look(f'Gable{g}',s.r('PrismMesh',material=planks_,size=V(5.0,1.4,.2)),T(g*3.4,4.68,0,ry=90),n)
    plate('Door',(1.3,2.5,.12),(-1.8,1.28,2.53),dark,n); plate('Frame',(2.0,1.6,.1),(1.5,2.3,2.52),s.mat((.2,.13,.09),0,.9),n); plate('Window',(1.6,1.2,.12),(1.5,2.3,2.54),warmglow,n); plate('BarA',(.1,1.2,.14),(1.5,2.3,2.56),dark,n); plate('BarB',(1.6,.1,.14),(1.5,2.3,2.56),dark,n)
    look('Chimney',cylm(.22,.22,1.8,iron,8),T(2.2,5.9,-.9),n); q_=n[5:]; s.n(q_+'Body','StaticBody3D','Yard',transform=T(p[0],p[1]+2.2,p[2],ry=r)); s.n('Shape','CollisionShape3D',f'Yard/{q_}Body',shape=box_shape((7,5,5))); return True
got=sum(shed(d,sd) for d,sd in((28,19),(2440,19),(2380,-19),(2380,21),(2415,21),(70,19),(2330,19),(2330,-19),(870,-20),(990,21),(235,20)))
s.n('Parked','MultiMeshInstance3D',script=s.e('Script','res://mine/mine_parked.gd'),places='placeholder'); at_=len(s.nodes)-1; places=[]; piles=0; logs=[]
for d in np.arange(4,LEN,9.0):
    if JF-20<d<JT+10 or any(abs(d-c_[0])<24 for c_ in CROSS): continue
    for g in(-1,1):
        w_=rnd.random(); side=g*(14+rnd.uniform(0,9))
        if w_<.3:
            p=free_spot(float(d),side,1.8,3)
            if p: r=on(float(d))[1]+rnd.uniform(-60,60); places+=[*p,r]; block(f'Cart{len(places)//4}',(2.2,1.7,3.0),(p[0],p[1]+.85,p[2]),None,ry=r,parent='Yard',mesh=False)
        elif w_<.5:
            p=free_spot(float(d),side,3.4,4)
            if p: heap(f'Pile{piles}',*p,rnd.uniform(2.4,3.6),rnd.uniform(1.7,2.8),rnd.choice(((.42,.31,.26),(.36,.34,.42),(.5,.36,.22)))); piles+=1
        elif w_<.7:
            p=free_spot(float(d),side,2.8,3)
            if p:
                r=(on(float(d))[1]+rnd.uniform(-25,25))*pi/180; w0=np.array((-sin(r),0,-cos(r))); s0=np.array((cos(r),0,-sin(r)))
                for row_,cnt in enumerate((4,3,2)):
                    for j in range(cnt): c0=np.array(p)+s0*(j-(cnt-1)/2)*.56+(0,.24+row_*.5,0); beam(c0-w0*2.4,c0+w0*2.4,.5,.5,PALE if (j+row_)%2 else WOOD)
                block(f'Logs{len(logs)}',(2.4,1.5,4.8),(p[0],p[1]+.75,p[2]),None,ry=r*180/pi,parent='Yard',mesh=False); logs.append(p)
# all that fell down the shaft before
for i in range(26):
    a_=i*2.399; r_=30+(i*7.3)%30; x,z=r_*cos(a_),7+r_*sin(a_)
    if z>40 or z<-52 or hypot(x,z)>64 or abs(x)<9 and z>0: continue
    y=ground(x,14,z)
    if y is None or y>3: continue
    if i%3==0: heap(f'Fallen{i}',x,y,z,rnd.uniform(3,5.5),rnd.uniform(2.2,4.2),((.42,.31,.26),(.36,.34,.42),(.5,.36,.22))[i//3%3])
    elif i%3==1: places+=[x,y+.02,z,rnd.uniform(0,360)]
    else:
        for j in range(5): b_=rnd.uniform(0,6.28); c0=np.array((x+rnd.uniform(-2,2),y+.25+j*.3,z+rnd.uniform(-2,2))); w0=np.array((cos(b_)*2.6,rnd.uniform(-.25,.35),sin(b_)*2.6)); beam(c0-w0,c0+w0,.45,.45,PALE if j%2 else WOOD)
s.nodes[at_]=s.nodes[at_].replace('"placeholder"','P_').replace('placeholder','PackedVector4Array(%s)'%', '.join(f'{v:.5g}' for v in places))
print('sheds',got,'parked',len(places)//4,'piles',piles,'logs',len(logs))
# people
s.nodes.append('[node name="Crowd" type="Node3D" parent="." node_paths=PackedStringArray("road", "race")]\n'+f'script = {s.e("Script","res://people/crowd.gd")}\nroad = NodePath("../Road")\nrace = NodePath("../Race")\n')
WK=[s.e('PackedScene',f'res://{q_}.tscn') for q_ in('mine/miner','people/inspector','people/subject_zero')]; pq=0; coats=((.85,.7,.5),(.6,.42,.3),(.92,.8,.62),(.45,.32,.24),(.8,.6,.45),(.7,.5,.36))
def person(kind,d,sd,c_=None):
    global pq
    (x,y,z),r=on(d,sd,.16); s.n(f'Person{pq}',None,'Crowd',inst=WK[kind],transform=T(x,y,z,ry=r+(90 if sd>0 else -90)),**({'paint':col(c_)} if c_ else {})); pq+=1
stripe=box_mesh((.9,.02,3.6),s.mat((.85,.8,.7),0,.9)); stripes=[]
for ci,(d,many_) in enumerate(((30,4),(2425,3),(2350,3),(130,2),(270,3),(500,2),(660,2),(900,3),(985,2),(1200,2),(1375,2),(1630,3),(1800,3),(1980,2),(82,0))):
    for i in range(8): (x,y,z),r=on(d,-6.3+i*1.8,.012); stripes.append((x,y,z,1,r,slope(d,3)))
    for i in range(many_): person(0,d+(i-(many_-1)/2)*1.6,8.7*(-1)**i,coats[(ci*3+i)%6])
for d,sd in((160,8.7),(1100,-8.7),(1545,8.7),(2040,-8.7)): person(1,d,sd)
person(2,82,6); many('Boards',stripe,stripes,cast_shadow=0)
# --- scenes of their own: a wooden box to knock about, and the miners
def small_scenes():
    global s
    s=Scene(); s.n('Crate','RigidBody3D',None,script=s.e('Script','res://levels/loose_thing.gd'),collision_layer=32,collision_mask=63,mass=5.0); s.nodes[-1]=s.nodes[-1].replace('type="RigidBody3D"]','type="RigidBody3D" groups=["props"]]')
    a_,b_=s.mat((.6,.42,.26),0,.9),s.mat((.36,.23,.14),0,.9); s.n('Box','MeshInstance3D',transform=T(0,.45,0),mesh=s.r('BoxMesh',material=a_,size=V(.86,.86,.86)))
    for i,(x,z) in enumerate(((-1,-1),(1,-1),(-1,1),(1,1))): s.n(f'Edge{i}','MeshInstance3D',transform=T(x*.42,.45,z*.42),mesh=s.r('BoxMesh',material=b_,size=V(.12,.92,.12)))
    for i,(x,z,y) in enumerate(((0,-1,.05),(0,1,.05),(0,-1,.85),(0,1,.85))): s.n(f'Slat{i}','MeshInstance3D',transform=T(0,y,z*.42),mesh=s.r('BoxMesh',material=b_,size=V(.92,.12,.1)))
    s.n('Shape','CollisionShape3D',transform=T(0,.45,0),shape=s.r('BoxShape3D',size=V(.92,.92,.92))); sound(s,'Knock','grab',far=40); s.save('mine/mine_crate.tscn')
    t=open('people/recruit.tscn').read()
    t=t.replace('albedo_color = Color(0.31, 0.36, 0.19, 1)','albedo_color = Color(0.2, 0.3, 0.5, 1)').replace('albedo_color = Color(0.22, 0.26, 0.13, 1)','albedo_color = Color(0.42, 0.26, 0.15, 1)')
    t=t.replace('[sub_resource type="SphereMesh" id="s30"]\nmaterial = SubResource("s9")','[sub_resource type="StandardMaterial3D" id="hat"]\nalbedo_color = Color(1, 0.72, 0.08, 1)\nroughness = 0.4\n\n[sub_resource type="StandardMaterial3D" id="lit"]\nshading_mode = 0\nalbedo_color = Color(2.2, 1.8, 1.1, 1)\n\n[sub_resource type="CylinderMesh" id="lamp"]\nmaterial = SubResource("lit")\ntop_radius = 0.055\nbottom_radius = 0.055\nheight = 0.05\nradial_segments = 12\nrings = 1\n\n[sub_resource type="SphereMesh" id="s30"]\nmaterial = SubResource("hat")',1).replace('[sub_resource type="CylinderMesh" id="s31"]\nmaterial = SubResource("s9")\ntop_radius = 0.236\nbottom_radius = 0.245\nheight = 0.05','[sub_resource type="CylinderMesh" id="s31"]\nmaterial = SubResource("hat")\ntop_radius = 0.236\nbottom_radius = 0.285\nheight = 0.03',1)
    i=t.index('[node name="Strap" '); t=t[:i]+'[node name="Lamp" type="MeshInstance3D" parent="Parts/Head"]\ntransform = %s\nmesh = SubResource("lamp")\n\n'%T(0,.155,-.235,rx=75)+t[i:]
    assert 'id="hat"' in t and t.count('SubResource("hat")')==2; open('mine/miner.tscn','w').write(t)
