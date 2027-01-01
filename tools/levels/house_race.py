#region Crates, pads and things to knock over
s.n('ItemCrates','Node3D'); ic=s.e('PackedScene','res://items/item_crate.tscn'); q=0
CRATES=(150,265,K['sill']+75,K['hole']+22,K['bridge2']+26,K['door2']+58,K['basket']+75,K['bed1']-22,K['climb2']-45,K['shelf']+45,K['down2']+75)
for d in CRATES:
    for sd in(-5.4,-1.8,1.8,5.4): (x,y,z),_r=on(d,sd); s.n(f'Crate{q}',None,'ItemCrates',inst=ic,transform=T(x,y,z)); q+=1
for at in((-86,.1,70),(-81,.1,72),(168,.1,-84),(163,.1,-88),(186,35.2,206)): s.n(f'Crate{q}',None,'ItemCrates',inst=ic,transform=T(*at)); q+=1
s.n('BoostPads','Node3D')
PADS=((60,-3),(K['climb1']+58,-3.5),(K['climb1']+160,3.5),(K['sill']+150,3.4),(K['door2']+10,3.2),(K['basket']+60,-3.2),(K['bed1']+50,-3),(K['climb2']+64,3.4),(K['climb2']+176,-3.4),(K['shelf']+66,3.4),(222,3),(K['climb1']+8,-3),(K['climb1']+8,3),(K['climb1']+110,0),(K['sill']+40,-3),(K['hole']-52,3),(K['bridge1']-14,0),(K['bridge2']+14,-3.2),(K['floor2']-60,0),(K['door2']+40,-3),(K['basket']-10,3),(K['door3']+12,-3),(K['bed1']+4,2),(K['climb2']+8,-3),(K['climb2']+8,3),(K['climb2']+120,2),(JF-30,-3.6),(JF-30,0),(JF-30,3.6),(K['down2']+60,3),(K['door4']-40,-3))
for i,(d,sd) in enumerate(PADS): (x,y,z),r=on(d,sd,.02); s.n(f'Pad{i}',None,'BoostPads',inst=bp,transform=Tt(x,y,z,slope(d),r))
s.n('Props','Node3D'); PR={n_:s.e('PackedScene',f'res://house/house_{n_}.tscn') for n_ in('block','sugar','dust','cork')}; k=0
def prop(kind,at,ry=0):
    global k; s.n(f'Prop{k}',None,'Props',inst=PR[kind],transform=T(*at,ry=ry)); k+=1
def row(kind,d,n_,side): [prop(kind,on(d+i*3.3,side-(i%2)*1.5*copysign(1,side),.02)[0],U(0,90)) for i in range(n_)]
for d,n_,sd in((95,4,4.8),(180,3,-4.8),(K['bed1']-70,4,4.6),(K['climb2']-28,4,-4.8),(K['down2']+130,3,4.8),(LEN-34,4,-4.8)): row('block',d,n_,sd)
for d,n_,sd in((K['hole']+42,4,-4.8),(K['bridge2']+44,4,4.8),(K['bridge2']+10,3,-4.8)): row('sugar',d,n_,sd)
for d,n_,sd in((K['bed1']+8,5,4),(K['bed1']+36,5,-4.4),(K['bed1']+70,4,3)): row('dust',d,n_,sd)
for d,n_,sd in((K['sill']+110,4,4.8),(K['door2']+95,4,-4.8),(K['shelf']+80,3,-4.6)): row('cork',d,n_,sd)
(x,y,z),r=on(K['hole']+60,-8.4)
for i in range(6): prop('sugar',(x-4+(i%3)*1.1+(i//3)*.5,y+.06+(i//3)*1.02,z)) # a stack of sugar
ws=s.e('Script','res://items/weapon_spot.gd'); s.n('Weapons','Node3D')
for q_,(k_,at) in enumerate(((15,on(60,8.6,.5)[0]),(19,on(K['sill']+90,-8.5,.5)[0]),(18,on(K['bridge2']+30,-8.5,.5)[0]),(21,on(K['door2']+85,8.6,.5)[0]),(17,on(K['bed1']+40,8.6,.5)[0]),(20,on(K['shelf']+30,8.6,.5)[0]),(16,(204,38.8,206)))): s.n(f'Spot{q_}','Marker3D','Weapons',transform=T(*at),script=ws,kind=k_,seconds=25.0)
#endregion
#region The start, and which way to go
m=Mesh()
for e,c in((-1,YELLOW),(1,RED)): # a ruler on two pencils
    with m.push((e*11.6,0,0)): m.cyl(.75,.75,11,(0,7.4,0),c,.4,WOOD,6); m.cyl(.75,.12,1.9,(0,.95,0),(.86,.68,.44),.7,WOOD,6); m.cyl(.8,.8,.8,(0,13.2,0),BRASS,.3,METAL,12); m.cyl(.72,.75,1.1,(0,14.1,0),PINK,.8,PLAIN,12); m.box((3.2,.7,3.2),(0,.35,0),(.62,.42,.25),.9,r=.2)
m.box((27,2.6,.35),(0,10.9,.95),(.86,.66,.3),.4,WOOD); [m.box((.09,1.1 if i%5==0 else .6,.05),(-13+i*.5,12.2-(.55 if i%5==0 else .3),1.14),BLACK,.6) for i in range(53)]
for i in range(18): # flags on a string of cotton
    m.slab([(-.62,0),(.62,0),(0,-1.5)],.05,BLACK if i%2 else WHITE,.9,CLOTH,at=(-11+i*1.29,9.5-.6*sin(pi*i/17),1.2))
(x,y,z),r=on(0,0); thing('StartGate',m,(x,0,z),[((2.4,14,2.4),(e*11.6,7,0)) for e in(-1,1)],r,shade_=False)
card=Mesh(); card.box((4.6,2.5,.12),(0,1.25,0),YELLOW,.9)
for i in(-1,0,1): card.slab([(-.55+i*1.35,.45),(.05+i*1.35,.45),(.6+i*1.35,1.25),(.05+i*1.35,2.05),(-.55+i*1.35,2.05),(0+i*1.35,1.25)],.05,(.12,.12,.16),.9,at=(0,0,.11))
right_=card.resource(s,paint); L_=[];R_=[]; d=60
while d<LEN-30:
    b=bend(d)
    if abs(b)>26 and all(abs(bend(d+e))<=abs(b)+.01 for e in range(-20,21,2)):
        for e in(-13,0,13):
            if JF-6<d+e<JT+4: continue
            walled=K['climb1']-4<d+e<low1+10 or K['climb2']-4<d+e<K['floor3']+4; side=(1 if b>0 else -1)*(10.25 if walled else 12.2); (x,y,z),r=on(d+e,side,1.05 if walled else 0)
            if not walled: y=0
            yaw=r+(1 if b>0 else -1)*-34; (L_ if b>0 else R_).append((x,y,z,1,yaw))
        d+=30
    d+=2
left_=Mesh(); left_.box((4.6,2.5,.12),(0,1.25,0),YELLOW,.9)
for i in(-1,0,1): left_.slab([(-(a-1.35*0),b_) for a,b_ in((-.55+i*1.35,.45),(.05+i*1.35,.45),(.6+i*1.35,1.25),(.05+i*1.35,2.05),(-.55+i*1.35,2.05),(0+i*1.35,1.25))],.05,(.12,.12,.16),.9,at=(0,0,.11))
s.n('Arrows','Node3D'); many('Right',right_,R_,'Arrows'); many('Left',left_.resource(s,paint),L_,'Arrows'); print('arrows',len(L_),len(R_))
#endregion
#region Things that move
hz=lambda n_:s.e('Script',f'res://house/house_{n_}.gd'); s.n('Hazards','Node3D')
# the vacuum
m=Mesh(); vc=(.17,.18,.21)
m.lathe([(0,.5),(6.2,.5),(6.5,1),(6.5,2.6),(6.2,3.1),(0,3.3)],(0,0,0),[BLACK,BLACK,vc,shade(vc,1.5),shade(vc,1.25)],.3,PLAIN,36); m.lathe([(0,3.2),(2.1,3.2),(2.1,4.2),(1.9,4.4),(0,4.4)],(0,0,1.4),shade(vc,1.9),.25,PLAIN,24); m.ring(3.4,.14,(0,3.24,1.4),(.3,.95,1),.4,GLOW,30,6)
m.box((9.4,1.5,1.2),(0,1.1,-5.2),(.05,.05,.06),.9,r=.4)
for e in(-1,1): m.ball(.75,(e*1.7,2.4,-6.0),(.4,1,1),.3,GLOW,12,1,.5); m.box((1.9,.35,.4),(e*1.8,3.4,-5.9),vc,.4,rz=e*16)
m.slab([(cos(a*pi/14)*3.2,-sin(a*pi/14)*.9) for a in range(15)],.2,(.02,.02,.03),.9,at=(0,2.1,-6.35)); [m.cyl(1,1,.8,(e*4.6,.9,1.6),BLACK,.8,rz=90) for e in(-1,1)]
for i in range(5): m.ball(.5,(-2+i,1.0,-6),(.5,.48,.45),1,KNIT,6)
s.n('Vacuum','Node3D',script=hz('vacuum'),corners='PackedVector2Array(174, -168, 174, -76, 120, -76, 120, -168)',transform=T(174,0,-168)); look('Body',m.resource(s,paint),T(0,0,0),'Vacuum'); s.n('Brushes','Node3D','Vacuum')
br=Mesh(); br.cyl(.4,.4,.3,(0,.4,0),STEEL,.4); [br.box((2.4,.08,.3),(1.2*cos(a),.25,-1.2*sin(a)),(.9,.9,.85),.9,ry=a*57.3) for a in(0,2.09,4.19)]; brm=br.resource(s,paint)
for q_,x in(('L',-4.9),('R',4.9)): look(q_,brm,T(x,0,-4.9),'Vacuum/Brushes')
sound(s,'Hum','vacuum','Vacuum',-4,95,14); s.nodes[-1]+='autoplay = true\n'
# the cat, as far as anyone has seen it
fur=(.86,.5,.2); dk=(.7,.36,.13); pad=(.9,.55,.55)
def paw(m,L,r_=2.1): # reaches from -z to the tip at z=L, toes ahead
    m.tube([(0,0,-2),(0,.1,L*.3),(0,.2,L*.6),(0,.1,L-3.5)],[r_*1.05,r_*1.0,r_*.9,r_*.85],fur,.95,KNIT,14); [m.tube([(0,.1,L*f),(0,.1,L*f+1.3)],r_*1.02*(1.04-.18*f),dk,.95,KNIT,14) for f in(.12,.27,.42,.57)]
    m.ball(r_*1.3,(0,0,L-2.4),WHITE,.95,KNIT,16,.8,1.05)
    for i in range(4): x=(i-1.5)*r_*.62; m.ball(r_*.5,(x,-.05,L-.6-abs(i-1.5)*.5),WHITE,.95,KNIT,12,.85,1.1); m.lathe([(.2,0),(.13,.5),(0,1.2)],(x,.15,L+.2-abs(i-1.5)*.5),(.95,.92,.85),.3,PLAIN,8,rx=100)
s.n('Paw','Node3D','Hazards',script=hz('paw'),transform=T(sx,0,45),spread=24.0); s.n('Arm','Node3D','Hazards/Paw',transform=T(0,2.3,-2)); m=Mesh(); paw(m,28,1.75); look('Paw',m.resource(s,paint),T(0,0,-30),'Hazards/Paw/Arm')
# The rest of it lies under the sofa, which starts at z=-1 and hangs at 5.1. Only the face looks out. The arm comes out at x=0.
m=Mesh(); hx,hy,hz_=7.2,2.55,1.0
m.ball(7.0,(4,2.5,-11),fur,.95,KNIT,20,.35,1.25); m.ball(2.5,(0,2.4,-4),fur,.95,KNIT,16,.98,1.2); m.tube([(4.5,2.4,-7),(6.4,2.45,-3),(hx,hy,0)],[2.3,2.3,2.1],fur,.95,KNIT,14)
m.ball(4.0,(hx,hy,hz_),fur,.95,KNIT,22,.58,.8)
for e in(-1,1):
    m.ball(1.25,(hx+e*.95,hy-.95,hz_+2.75),WHITE,.95,KNIT,14,.72,.8)
    m.lathe([(0,0),(1.25,0),(.75,1.2),(0,2.3)],(hx+e*2.5,hy+1.35,hz_-.1),fur,.95,KNIT,14,rz=-e*58); m.lathe([(0,0),(.75,0),(.42,.8),(0,1.45)],(hx+e*2.75,hy+1.4,hz_+.55),pad,.95,KNIT,10,rz=-e*58)
    for i in range(3): m.tube([(hx+e*1.7,hy-.75-.15*i,hz_+3.2),(hx+e*4.9,hy-.35-.55*i,hz_+3.7)],[.06,.03],(.95,.93,.88),.5,PLAIN,5)
m.ball(.42,(hx,hy-.35,hz_+3.55),pad,.4,PLAIN,10,.75,.7)
for i in(-1,0,1): m.tube([(hx+i*.95,hy+2.2-.28*abs(i),hz_+.2),(hx+i*.8,hy+1.72-.2*abs(i),hz_+1.95)],[.24,.16],dk,.95,KNIT,6)
m.tube([(12.2,1.1,-6),(12.5,1.05,1.0)],[1.15,1.05],fur,.95,KNIT,12); m.ball(1.4,(12.5,1.1,2.3),WHITE,.95,KNIT,14,.78,1.05)
s.n('Cat','Node3D','Hazards/Paw'); look('Body',m.resource(s,paint),T(0,0,0),'Hazards/Paw/Cat')
m=Mesh()
for e in(-1,1): m.ball(1.0,(e*1.6,0,0),(.75,1,.3),.3,GLOW,16,.9,.8); m.box((.34,1.35,.2),(e*1.6,0,.75),(.02,.03,.02),.3,r=.08)
s.n('Eyes','Node3D','Hazards/Paw/Cat',transform=T(hx,hy+.45,hz_+2.3)); look('Pair',m.resource(s,paint),T(0,0,0),'Hazards/Paw/Cat/Eyes'); sound(s,'Swish','whoosh','Hazards/Paw',-2,70,10)
# marbles
s.n('Marbles','Node3D','Hazards',script=hz('marbles'),top=K['sill']-34,bottom=K['climb1']+2,gone=K['climb1']-34); refs('road = NodePath("../../Road")','road'); s.n('Marbles','Node3D','Hazards/Marbles')
for i in range(4):
    m=Mesh(); c,c2=BRIGHT[i],BRIGHT[(i+3)%8]; b_=len(m.v); m.ball(1.5,(0,0,0),c,.08,PLAIN,20); m.c=[c2 if abs(((atan2(v[2],v[0])+v[1]*.7)%(2*pi/3))-1)<.3 else shade(c,1.1) if v[1]>0 else c for v in m.v]; look(f'Marble{i}',m.resource(s,paint),T(0,0,0),'Hazards/Marbles/Marbles')
# dominoes
DO=K['door3']+34; GAP=6.5; N_=8; s.n('Dominoes','Node3D','Hazards',script=hz('dominoes'),gap=GAP); s.n('Tiles','Node3D','Hazards/Dominoes')
PIPS={0:(),1:((0,0),),2:((-1,-1),(1,1)),3:((-1,-1),(0,0),(1,1)),4:((-1,-1),(1,1),(-1,1),(1,-1)),5:((-1,-1),(1,1),(-1,1),(1,-1),(0,0)),6:((-1,-1),(1,1),(-1,1),(1,-1),(-1,0),(1,0))}
for i in range(N_):
    m=Mesh(); m.box((1.1,9,4.5),(0,4.5,0),(.93,.9,.82),.25,r=.3)
    for e in(-1,1):
        m.box((.1,.16,3.6),(e*.56,4.5,0),BLACK,.5)
        for h_,n_ in((2.4,(i*2+1)%7),(6.7,(i*3+4)%7)): [m.cyl(.42,.42,.1,(e*.55,h_+u*1.15,v*1.15),BLACK,.5,rz=90,seg=12) for v,u in PIPS[n_]]
    (x,y,z),r=on(DO+i*GAP,-10.6); s.n(f'Tile{i}','AnimatableBody3D','Hazards/Dominoes/Tiles',sync_to_physics='false',transform=T(x,.02,z,ry=r+32)); g=f'Hazards/Dominoes/Tiles/Tile{i}'; look('Mesh',m.resource(s,paint),T(0,0,0),g); s.n('Shape','CollisionShape3D',g,transform=T(0,4.5,0),shape=box_shape((1.1,9,4.5))); sound(s,'Clack','donk',g,-3,70,9)
# clockwork mice
m=Mesh(); gr=(.55,.58,.64); m.ball(1.9,(0,1.7,.2),gr,.3,METAL,18,.72,1.5); m.lathe([(1.15,0),(.35,1.6),(0,1.8)],(0,1.5,-1.9),gr,.3,METAL,14,rx=-90); m.ball(.28,(0,1.5,-3.8),PINK,.4); [m.ball(.72,(e*.95,2.9,-1.2),shade(gr,1.1),.3,METAL,12,1,.35) for e in(-1,1)]; [m.ball(.22,(e*.62,2.05,-2.5),BLACK,.1) for e in(-1,1)]; [m.cyl(.6,.6,.4,(e*1.3,.6,z_),RED,.4,rz=90,seg=14) for e in(-1,1) for z_ in(-.9,1.3)]; m.tube([(0,1.4,2.8),(.3,1.5,4),(-.4,1.6,5.2),(.3,1.9,6.2)],[.18,.16,.13,.06],PINK,.8,PLAIN,6); m.box((1.5,.12,3),(0,2.98,.6),RED,.4,r=.05); mouse=m.resource(s,paint)
m=Mesh(); m.tube([(.0,0,0),(1.5,0,0)],.16,BRASS,.3,METAL,8); [m.ring(.62,.16,(1.6,e*.72,0),BRASS,.3,METAL,14,6,rx=90) for e in(-1,1)]; key=m.resource(s,paint)
for i,(d,dl) in enumerate(((134,3.1),(188,5.2),(K['door2']+128,1.4),(K['bed1']-92,2.2))):
    (x,y,z),r=on(d,0); s.n(f'Mouse{i}','Node3D','Hazards',script=hz('windup'),transform=T(x,y,z,ry=r),reach=13.5,delay=float(dl)); g=f'Hazards/Mouse{i}'; s.n('Mouse','Node3D',g); s.n('Mesh','MeshInstance3D',g+'/Mouse',transform=T(0,0,0,ry=-90),mesh=mouse); s.n('Key','Node3D',g+'/Mouse',transform=T(0,2.2,1.2)); look('Mesh',key,T(0,0,0,ry=-90),g+'/Mouse/Key')
# what throws people about
def launcher(n_,at,size,goal,springs=(),**k_):
    s.n(n_,'Area3D',transform=T(*at),collision_layer=0,collision_mask=6,script=hz('launcher'),goal=V(*goal),**k_)
    if springs: refs('springs = [%s]'%', '.join(f'NodePath("../Rooms/{q_}")' for q_ in springs),'springs')
    s.n('Shape','CollisionShape3D',n_,shape=box_shape(size))
(x,y,z),_=on(JT+20,0,1); launcher('Mattress',(bm,24,-176.5),(BW-1,5.5,69),(x,y,z),seconds=2.45,feat='"bed_bounces"',springs=('Quilt',)); s.n('Middle','Marker3D','Mattress',transform=T(-9,1,-24.5))
(x,y,z),_=on(K['floor2']-22,0,1); launcher('ToastPopper',(204,39.4,206),(11.5,2.2,8),(x,y,z),seconds=4.1,delay=.45,pops=9.0,feat='"toasted"',springs=('Toaster/Toast0','Toaster/Toast1'))
(x,y,z),_=on(K['bridge1']-22,0,1); launcher('Sink',(122,23.4,190),(51,3.4,25),(x,y,z),seconds=2.9,delay=.5,event=35,exit_z=174.6)
sound(s,'Meow','meow',db=-2,flat=True)
#endregion
#region People with jobs around the house
s.nodes.append('[node name="Crowd" type="Node3D" parent="." node_paths=PackedStringArray("road", "race")]\n'+f'script = {s.e("Script","res://people/crowd.gd")}\nroad = NodePath("../Road")\nrace = NodePath("../Race")\n')
WK={q_:s.e('PackedScene',f'res://{q_}.tscn') for q_ in('house/house_chef','house/house_cleaner','house/house_soldier','house/house_sleeper','people/subject_zero')}; q=0; coats=((.9,.55,.5),(.55,.72,.85),(.95,.8,.5),(.65,.8,.6),(.8,.65,.85),(.85,.82,.78))
def person(kind,d,sd,c_=None):
    global q
    (x,y,z),r=on(d,sd,.1); s.n(f'Person{q}',None,'Crowd',inst=WK[kind],transform=T(x,y,z,ry=r+(90 if sd>0 else -90)),**({'paint':col(c_)} if c_ else {})); q+=1
def group(kind,d,n_): [person(kind,d+(i-(n_-1)/2)*1.7,8.7*(-1)**i,coats[(q+i)%6]) for i in range(n_)]
for kind,d,n_ in(('house/house_soldier',26,5),('house/house_soldier',-16,4),('house/house_cleaner',90,3),('house/house_cleaner',240,2),('house/house_cleaner',K['sill']+55,3),('house/house_cleaner',K['hole']-40,2),('house/house_chef',K['hole']+30,4),('house/house_chef',K['bridge2']+16,4),('house/house_cleaner',K['door2']+30,2),('house/house_cleaner',K['basket']+40,3),('house/house_soldier',K['door3']+90,3),('house/house_sleeper',K['bed1']+24,3),('house/house_sleeper',K['bed1']+62,2),('house/house_soldier',K['climb2']-60,3),('house/house_sleeper',K['shelf']+24,3),('house/house_sleeper',JT+34,3),('house/house_soldier',K['door4']+6,3)): group(kind,d,n_)
person('people/subject_zero',K['hole']+48,5.6)
#endregion
#region Intro flights, and what every race has
def fl(*q_): return ', '.join(V(a,b,c) for a,b,c in q_)
tail=G_[G_.index("s.n('Karts','Node3D')"):G_.index("s.save('levels/lab_track.tscn')")]; exec(tail)
FL=[*[(LEN-60,24,30),(20,14,22),(60,2,0),(160,2,0)],*[(JF-46,8,9),(JF-6,13,12),(JF+30,-14,0),(JT+10,0,0)],*[(K['bridge1']-34,7,-16),(K['bridge']-6,8,-22),(K['bridge'],0,0),(K['down1'],4,4)]]
s.nodes=[q_.replace('camera = NodePath("../RaceCamera")','track_name = "The Big House"\ncamera = NodePath("../RaceCamera")').replace('type="Node3D"]\nscript = '+sc,'type="Node3D"]\nscript = %s\nflights_from = PackedVector3Array(%s)'%(sc,', '.join(f'{v:.2f}' for f_ in FL for v in f_))) for q_ in s.nodes]
s.ext=[q_.replace('res://sounds/meow','res://house/meow').replace('res://sounds/vacuum','res://house/vacuum') for q_ in s.ext]
AO.filter(ImageFilter.GaussianBlur(5)).save('house/house_shade.png'); s.save('house/house_track.tscn')
#endregion
#region The cat and the vacuum, as sounds
import numpy as np,wave
import struct
def wav(name,w,loud=.8,loop=False):
    w=w/np.max(np.abs(w))*loud
    with wave.open(f'house/{name}.wav','wb') as f: f.setnchannels(1); f.setsampwidth(2); f.setframerate(32000); f.writeframes((w*32767).astype('<i2').tobytes())
    if loop: # tells the game to play it round and round
        b_=open(f'house/{name}.wav','rb').read(); b_+=b'smpl'+struct.pack('<I9I6I',60,0,0,0,60,0,0,0,1,0,0,0,0,len(w)-1,0,0); open(f'house/{name}.wav','wb').write(b_[:4]+struct.pack('<I',len(b_)-8)+b_[8:])
RATE=32000; ng=np.random.default_rng(4); t=np.arange(int(RATE*1.3))/RATE; u=t/1.3
pitch=320+330*np.sin(np.pi*u**.6)-120*u; ph=2*np.pi*np.cumsum(pitch)/RATE; vowel=900+1500*np.sin(np.pi*u**.8) # mee-ow
w=sum(np.sin(ph*k_)*(np.exp(-((pitch*k_-vowel)/650)**2)+.25/k_) for k_ in range(1,14)); wav('meow',w*np.clip(t*14,0,1)*np.clip((1.3-t)*3.4,0,1)*(1+.12*np.sin(2*np.pi*27*t)))
t=np.arange(RATE*2)/RATE; air=np.fft.irfft(np.fft.rfft(ng.standard_normal(RATE*2))*np.exp(-((np.fft.rfftfreq(RATE*2,1/RATE)-900)/700)**2),RATE*2); air/=np.max(np.abs(air))
wav('vacuum',air*.55+.3*np.sin(2*np.pi*118*t)+.18*np.sin(2*np.pi*236*t)+.1*np.sin(2*np.pi*590*t+.6*np.sin(2*np.pi*3*t)),.6,True)
#endregion
#region Scenes of their own
def loose(name,m,mass,shape,at,knock='box'):
    s=Scene(); s.n('Thing','RigidBody3D',None,script=s.e('Script','res://levels/loose_thing.gd'),collision_layer=32,collision_mask=63,mass=float(mass)); s.nodes[-1]=s.nodes[-1].replace('type="RigidBody3D"]','type="RigidBody3D" groups=["props"]]')
    s.n('Mesh','MeshInstance3D',mesh=m.resource(s,new_paint(s))); s.n('Shape','CollisionShape3D',transform=T(*at),shape=shape(s)); sound(s,'Knock',knock,far=40); s.save(f'house/house_{name}.tscn')
def new_paint(s): return s.r('ShaderMaterial',shader=s.e('Shader','res://house/house_paint.gdshader'),**{'shader_parameter/specks':s.e('Texture2D','res://levels/noise.png'),'shader_parameter/shade':s.e('Texture2D','res://house/house_shade.png')})
m=Mesh(); cube(m,(0,.65,0),RED,1.3); loose('block',m,4,lambda s:s.r('BoxShape3D',size=V(1.3,1.3,1.3)),(0,.65,0))
m=Mesh(); m.box((1,1,1),(0,.5,0),(.96,.95,.92),.95,r=.06); loose('sugar',m,2,lambda s:s.r('BoxShape3D',size=V(1,1,1)),(0,.5,0))
m=Mesh(); dr=random.Random(2); fz=(.56,.54,.52); m.ball(.5,(0,.58,0),fz,1,KNIT,10)
for _ in range(26): a,b_=dr.uniform(0,6.28),dr.uniform(-.9,1.5); m.ball(dr.uniform(.14,.26),(.46*cos(a)*cos(b_),.58+.42*sin(b_),.46*sin(a)*cos(b_)),shade(fz,dr.uniform(.8,1.2)),1,KNIT,6)
for _ in range(9): a,b_=dr.uniform(0,6.28),dr.uniform(-.2,1.5); m.tube([(.4*cos(a)*cos(b_),.58+.4*sin(b_),.4*sin(a)*cos(b_)),(.8*cos(a+.2)*cos(b_),.6+.7*sin(b_),.8*sin(a+.2)*cos(b_)),(.9*cos(a+.6)*cos(b_),.5+.8*sin(b_),.9*sin(a+.6)*cos(b_))],.018,shade(fz,.7),1,KNIT,4)
[m.ball(.11,(e*.17,.72,-.6),(.95,.94,.9),.2,PLAIN,8) for e in(-1,1)]; [m.ball(.06,(e*.17,.72,-.69),BLACK,.2,PLAIN,6) for e in(-1,1)]; loose('dust',m,.6,lambda s:s.r('SphereShape3D',radius=.6),(0,.55,0),'whoosh')
m=Mesh(); m.cyl(.5,.42,1.4,(0,.7,0),(.76,.56,.36),.95,seg=14); loose('cork',m,2,lambda s:s.r('CylinderShape3D',radius=.47,height=1.4),(0,.7,0))
s=Scene(); s.n('BigPaw','Node3D',None); s.n('Arm','Node3D'); m=Mesh(); paw(m,58,3.3); s.n('Mesh','MeshInstance3D','Arm',transform=T(0,57,0,rx=90),mesh=m.resource(s,new_paint(s)),cast_shadow=0)
grad=s.r('Gradient',offsets='PackedFloat32Array(0, 0.7, 1)',colors='PackedColorArray(0.02, 0.01, 0.03, 0.75, 0.02, 0.01, 0.03, 0.6, 0.02, 0.01, 0.03, 0)'); s.n('Shadow','MeshInstance3D',transform=T(0,.25,0),cast_shadow=0,mesh=s.r('PlaneMesh',size='Vector2(11, 11)',material=s.r('StandardMaterial3D',transparency=1,shading_mode=0,render_priority=1,albedo_texture=s.r('GradientTexture2D',gradient=grad,width=64,height=64,fill=1,fill_from='Vector2(0.5, 0.5)',fill_to='Vector2(0.5, 0)'))))
sound(s,'Slam','boom',db=-6,far=90,size=10); s.save('house/house_big_paw.tscn')
# the people, dressed the way gen.py does it
keep=Scene.save; Scene.save=lambda *_:None; exec(G_[G_.index("s=Scene(); sc=s.e('Script','res://dummies/dummy.gd')"):G_.index('# the leaderboard, small')]); Scene.save=keep
def chef(p,x=0):
    bystander(p,x); wh=s.mat((.96,.95,.92),0,.9)
    if p=='Head': cylr('Band',wh,.205,.205,.13,(0,.17,0)); [ball(f'Puff{i}',wh,.13,(.11*cos(i*1.26),.3,.11*sin(i*1.26))) for i in range(5)]; ball('Top',wh,.14,(0,.35,0)); bxr('Tache',s.mat((.1,.06,.04)),(.2,.03,.03),(0,-.04,-.195))
    elif p=='Torso': cylr('Jacket',wh,.214,.224,.36,(0,.04,.008)); [ball(f'Button{i}',s.mat((.75,.15,.12)),.018,(e*.06,.14-j*.09,-.215)) for i,(e,j) in enumerate((e,j) for e in(-1,1) for j in range(3))]; cylr('Scarf',s.mat((.75,.15,.12),0,.9),.12,.17,.07,(0,.27,0))
    elif p=='Forearm' and x>0: cylr('Handle',s.mat((.5,.32,.17)),.02,.02,.5,(0,-.36,0)); ball('Spoon',s.mat((.5,.32,.17)),.07,(0,-.64,0))
def cleaner(p,x=0):
    bystander(p,x); pk=s.mat((.95,.75,.2),0,.7); hk=s.mat((.8,.25,.3),0,.95)
    if p=='Head': s.n('Scarf','MeshInstance3D',P,transform=T(0,.03,.015),mesh=s.r('SphereMesh',material=hk,radius=.222,height=.23,is_hemisphere='true',radial_segments=16,rings=5)); ball('Knot',hk,.05,(0,.24,-.08)); [bxr(f'End{q_}',hk,(.13,.05,.03),(e*.08,.27,-.09),rz=e*28) for q_,e in(('L',-1),('R',1))]
    elif p=='Torso': bxr('Apron',s.mat((.9,.92,.95),0,.9),(.3,.36,.03),(0,.0,-.215))
    elif p=='Forearm':
        cylr('Glove',pk,.08,.075,.2,(0,-.1,0)); ball('Fist',pk,.098,(0,-.15,0))
        if x>0: cylr('Stick',s.mat((.7,.5,.3)),.016,.016,.7,(0,-.3,-.05)); [cylr(f'Duster{i}',s.mat(c_,0,1),.03,.13-.02*i,.16,(0,-.62-.1*i,-.05)) for i,c_ in enumerate(((.95,.6,.75),(.6,.8,.95),(.95,.85,.5)))]
def toy_soldier(p,x=0):
    bystander(p,x); rd=s.mat((.72,.12,.1),0,.35); gd=s.mat((.9,.7,.25),.4,.35); bk_=s.mat((.05,.05,.06),0,.8)
    if p=='Head': cylr('Hat',bk_,.17,.2,.3,(0,.28,0)); cylr('Peak',s.mat((.05,.05,.06),0,.2),.2,.23,.02,(0,.14,-.04)); ball('Badge',gd,.045,(0,.27,-.18)); cylr('Plume',s.mat((.95,.94,.9),0,1),.02,.045,.17,(0,.47,-.1))
    elif p=='Torso': cylr('Coat',rd,.214,.224,.38,(0,.03,.008)); bxr('Strap1',s.mat((.95,.94,.9)),(.05,.42,.02),(0,.03,-.22),rz=33); bxr('Strap2',s.mat((.95,.94,.9)),(.05,.42,.02),(0,.03,-.217),rz=-33); s.n('Key','MeshInstance3D',P,transform=T(0,.06,.34,rx=90),mesh=s.r('TorusMesh',material=gd,inner_radius=.05,outer_radius=.1,rings=12,ring_segments=6)); cylr('KeyStem',gd,.02,.02,.14,(0,.06,.26),rx=90)
    elif p=='Arm': cap('Sleeve',rd,.082,.3,T(0,.01,0)); cylr('Tassel',gd,.06,.1,.05,(0,.16,0))
def sleeper(p,x=0):
    bystander(p,x); st=s.mat((.45,.6,.82),0,.95); wt=s.mat((.94,.93,.9),0,.95)
    if p=='Head': cylr('Cuff',wt,.2,.212,.07,(0,.12,0)); cylr('Cap',st,.09,.19,.2,(0,.24,.03),rx=16); cylr('Tip',st,.02,.09,.24,(0,.36,.16),rx=70); ball('Pom',wt,.05,(0,.39,.28)); [bxr('Lid'+q_,y,(.1,.05,.03),(e*.075,.06,-.2)) for q_,e in(('L',-1),('R',1))]
    elif p=='Torso': cylr('Shirt',st,.214,.226,.4,(0,.02,.008)); [cylr(f'Stripe{i}',wt,.224,.226,.03,(0,.15-i*.12,.008)) for i in range(3)]
    elif p=='Hips': cylr('Hem',st,.22,.28,.26,(0,-.12,0))
    elif p=='Arm': cap('Sleeve',st,.082,.3,T(0,.01,0))
for name,fn,c_ in(('chef',chef,'Color(0.95, 0.72, 0.55, 1)'),('cleaner',cleaner,'Color(0.6, 0.75, 0.85, 1)'),('soldier',toy_soldier,'Color(0.95, 0.78, 0.6, 1)'),('sleeper',sleeper,'Color(0.85, 0.75, 0.6, 1)')): walker(f'house/house_{name}.tscn',0,fn,c_,YP,SQ,'grumble',dict(hit_cost=14.0))
#endregion
