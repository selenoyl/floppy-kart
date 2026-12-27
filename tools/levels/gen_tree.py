# Generates treehouse/treehouse_track.tscn. Run from the repo: python3 ../gen_tree.py "$PWD"
# It needs treeshape.py and the shared gen.py beside it.
import os,sys,random,bisect
from math import *
here=os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0,here)
G_=open(here+'/gen.py').read(); exec(G_[G_.index('import os,sys'):G_.index('def steering')])
import treeshape as ts
rnd=random.Random(5); F='res://treehouse/'
s=Scene(); sc=s.e('Script',F+'treehouse_track.gd'); rs=s.e('Script',F+'tree_road.gd'); rc=s.e('Script','res://levels/race.gd'); pd=s.e('Script','res://dummies/player_input.gd'); cc=s.e('Script','res://levels/follow_camera.gd'); dm=s.e('PackedScene','res://dummies/dummy.tscn'); hd=s.e('PackedScene','res://levels/hud.tscn')
bp=s.e('PackedScene','res://levels/boost_pad.tscn'); ks=s.e('Script','res://karts/kart_stats.gd'); lil0=s.e('FontFile','res://menu/fonts/lilita_one.woff2')
G=[s.e('Resource',f'res://karts/stats/{f}.tres') for f in('office_chair','bathtub','shopping_trolley')]
s.n('TreehouseTrack','Node3D',None,script=sc,garage=f'Array[{ks}]([{", ".join(G)}])')
specks=s.e('Texture2D',F+'noise.png')
def shader(name,**k): return s.r('ShaderMaterial',shader=s.e('Shader',f'res://{name}.gdshader'),**{'shader_parameter/specks':specks},**{'shader_parameter/'+a:b for a,b in k.items()})
def col(c): return 'Color(%s, 1)'%', '.join(map(str,c))
_gl={}
def glow(c):
    if c not in _gl: _gl[c]=s.r('StandardMaterial3D',shading_mode=0,albedo_color=col(c))
    return _gl[c]
sky=s.r('Sky',sky_material=shader('treehouse/sky'),radiance_size=1,process_mode=1)
env=s.r('Environment',background_mode=2,sky=sky,ambient_light_source=2,ambient_light_color='Color(0.62, 0.74, 0.86, 1)',ambient_light_energy=0.62,tonemap_mode=2,tonemap_exposure=1.08,tonemap_white=4.0,glow_enabled='true',glow_intensity=0.6,glow_strength=1.0,glow_bloom=0.02,glow_hdr_threshold=1.05,adjustment_enabled='true',adjustment_contrast=1.1,adjustment_saturation=1.05,fog_enabled='true',fog_light_color='Color(0.66, 0.78, 0.8, 1)',fog_density=0.0007,fog_sky_affect=0.0)
s.n('Environment','WorldEnvironment',environment=env)
s.n('Lights','DirectionalLight3D',transform=T(0,20,0,rx=-24,ry=-80),light_color='Color(1, 0.88, 0.7, 1)',light_energy=1.6,shadow_enabled='true',shadow_blur=1.3,shadow_normal_bias=3.0,shadow_bias=.06,directional_shadow_mode=1,directional_shadow_max_distance=70.0); fill(s,110,.35,(.7,.78,1))
def planks(c,l=3.0): return shader('golf/timber',wood=col(c),plank_length=l)
wood=planks((.62,.42,.25)); beam=planks((.36,.2,.1),5.0); pale=planks((.76,.62,.43)); red=planks((.62,.17,.1),4.0); mossy=planks((.36,.42,.2),4.0); blue=planks((.28,.42,.5),4.0); mustard=planks((.8,.58,.2),4.0)
bark=shader('treehouse/bark'); foliage=shader('treehouse/leaves'); lamp=glow((1.7,1.15,.45)); dark=glow((.03,.02,.015)); blk=s.mat((.06,.06,.07),0,.6); wht=s.mat((.93,.92,.88),0,.7); iron=s.mat((.35,.34,.36),.6,.45); hazard=s.e('Shader','res://levels/hazard.gdshader'); hz=s.r('ShaderMaterial',shader=hazard); rubber=s.mat((.075,.072,.075),0,.9); ropem=s.mat((.72,.55,.32),0,1)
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
def ballm(r,m,seg=16,h=None): return s.r('SphereMesh',material=m,radius=float(r),height=float(h or r*2),radial_segments=seg,rings=seg//2)
def cylm(r1,r2,h,m,seg=14,**k): return s.r('CylinderMesh',material=m,top_radius=float(r1),bottom_radius=float(r2),height=float(h),radial_segments=seg,rings=1,**k)
def text(n,t,tr,size,par,c='Color(1, 1, 1, 1)',px=.02,out=0,**k): s.n(n,'Label3D',par,transform=tr,text=f'"{t}"',font=lil0,font_size=size,pixel_size=px,modulate=c,outline_size=out,double_sided='false',**k)
def many12(n,mesh,rows,parent='.',**k): s.n(n,'MultiMeshInstance3D',parent,multimesh=s.r('MultiMesh',transform_format=1,instance_count=len(rows),mesh=mesh,buffer='PackedFloat32Array(%s)'%', '.join(f'{v:.5g}' for r_ in rows for v in r_)),**k)
def many(n,mesh,places,parent='.',**k): # places: (x,y,z,scale,ry[,rx,rz])
    rows=[]
    for q in places:
        x,y,z,k_,ry=q[:5]; m=[float(v) for v in T(0,0,0,ry=ry,rx=q[5] if len(q)>5 else 0,rz=q[6] if len(q)>6 else 0)[12:-1].split(',')]
        rows.append([m[0]*k_,m[1]*k_,m[2]*k_,x,m[3]*k_,m[4]*k_,m[5]*k_,y,m[6]*k_,m[7]*k_,m[8]*k_,z])
    many12(n,mesh,rows,parent,**k)
def rod(a,b,w=1.0): # a unit box from a to b, w thick
    d=[b[i]-a[i] for i in range(3)]; L=sqrt(sum(x*x for x in d)); d=[x/L for x in d]; r=[d[2],0,-d[0]]; h=hypot(r[0],r[2]) or 1; r=[1,0,0] if hypot(d[0],d[2])<1e-4 else [x/h for x in r]; u=[d[1]*r[2]-d[2]*r[1],d[2]*r[0]-d[0]*r[2],d[0]*r[1]-d[1]*r[0]]
    m=[(a[i]+b[i])/2 for i in range(3)]; return [v for i in range(3) for v in(r[i]*w,u[i]*w,d[i]*L,m[i])]
def refs(nodetext,*names): s.nodes[-1]=s.nodes[-1].replace(']\n',' node_paths=PackedStringArray(%s)]\n'%', '.join(f'"{q}"' for q in names),1).rstrip()+'\n'+nodetext+'\n'
def own_sound(n,f,parent='.',db=0,far=60,size=6,flat=False,auto=False): # one of the treehouse's own
    k={'stream':s.e('AudioStream',f'{F}sounds/{f}.wav'),'volume_db':float(db)}
    if auto: k['autoplay']='true'
    if flat: s.n(n,'AudioStreamPlayer',parent,**k)
    else: s.n(n,'AudioStreamPlayer3D',parent,unit_size=float(size),max_distance=float(far),**k)
# ---- the road
H=ts.handles(); P=ts.P; n=len(P); pts=[]
for i in list(range(n))+[0]: pts+=[*H[i][0],*H[i][1],*P[i]]
cv=s.r('Curve3D',bake_interval=1.0,_data='{\n"points": PackedVector3Array(%s),\n"tilts": PackedFloat32Array(%s)\n}'%(', '.join(f'{x:.5g}' for x in pts),', '.join(['0']*(n+1))),point_count=n+1)
S=ts.sample(); acc=[0]
for i in range(1,len(S)+1): acc.append(acc[-1]+dist(S[i-1],S[i%len(S)]))
LEN=acc[-1]; dof=lambda i:acc[i*40]
def on(d,side,up=0):
    d%=LEN; i=min(bisect.bisect_right(acc,d)-1,len(S)-1); a,b=S[i],S[(i+1)%len(S)]; f=(d-acc[i])/(acc[i+1]-acc[i]); p=[a[k]+(b[k]-a[k])*f for k in range(3)]
    dx,dz=b[0]-a[0],b[2]-a[2]; h=hypot(dx,dz); return (p[0]-dz/h*side,p[1]+up,p[2]+dx/h*side),atan2(-dx,-dz)*180/pi
def slope(d,l=4): return atan2(on(d+l/2,0)[0][1]-on(d-l/2,0)[0][1],l)*180/pi
def bend(d): return (on(d+15,0)[1]-on(d-15,0)[1]+180)%360-180
JF,JT=dof(31),dof(32); B1=(dof(8),dof(9)); B2=(dof(37),dof(38)); IN,OUT=dof(14),dof(16)
BR=[(110,B1[0]),(B1[1],680),(1480,JF),(JT,1760),(B2[1],2190)]; SL=(1760,1950)
LR=[(0,90),(262,330),(IN-18,OUT+8),(OUT+10,1120),(1470,1540),(1550,JF),(JT,1950),(B2[1],2130),(2262,LEN)]
RR=[(0,90),(225,B1[0]-6),(560,684),(IN-18,OUT+8),(1550,JF),(JT,1950),(2185,LEN)]
vec=lambda L:'Array[Vector2]([%s])'%', '.join(f'Vector2({a:.2f}, {b:.2f})' for a,b in L)
print('length',round(LEN),'jump',round(JF),round(JT),'bridges',B1,B2,'hollow',IN,OUT)
RB='[%s]'
zones=dict(branches='PackedVector2Array(%s)'%', '.join(f'{v:.1f}' for q in BR for v in q),slide='Vector2(%d, %d)'%SL)
s.n('Road','Path3D',curve=cv,script=rs,ground_height=200.0,wall_height=1.1,road_material=shader('treehouse/road',**zones),sidewalk_material=shader('treehouse/road',width=2.5,is_edge='true',**zones),kerb_material=beam,bank_material=beam,wall_material=shader('treehouse/logs'),underside_material=beam,led_material=lamp,jump_from=JF,jump_to=JT,ramp_height=0.0,branches=vec(BR),bridges=vec([B1,B2]),slide='Vector2(%d, %d)'%SL,left_rails=vec(LR),right_rails=vec(RR),bark=bark,rim=shader('treehouse/rope_edge'))
# ---- what may be where: nothing in the way of the road or the flight
SAMP=[(d,)+on(d,0)[0] for d in range(0,int(LEN),4)]
def in_way(p,r,above=9.5,below=.9,own=None):
    for d,x,y,z in SAMP:
        if own is not None and min(abs(d-own),LEN-abs(d-own))<36: continue
        if hypot(p[0]-x,p[2]-z)<10.9+r and y-below-r<p[1]<y+above+r: return d
    for k in range(20): # the flight over the gap
        t=k/19; a,b=on(JF,0)[0],on(JT+17,0)[0]; q=[a[i]+(b[i]-a[i])*t for i in range(3)]; q[1]+=4*17*t*(1-t)+1
        if dist(q,p)<r+7: return JF
    return None
def trunk(h,a,out=0): r=54+(max(70-h,0)/90)**2.2*40-max(h-120,0)*.2+out; return (r*cos(a),h,r*sin(a))
def between(P_,t): # along a bent limb of (x,y,z,r)
    k=t*(len(P_)-1); i=min(int(k),len(P_)-2); f=k-i; return [P_[i][j]+(P_[i+1][j]-P_[i][j])*f for j in range(4)]
LIMBS=[];TWIGS=[];CL=[]
# ---- what a branch can grow out of: the trunk, the road's own branches, and other limbs
def in_road(p,slack=0):
    for a,b in BR:
        for d in range(int(a),int(b),3):
            x,y,z=on(d,0)[0]
            if hypot(p[0]-x,p[2]-z)>12: continue
            e=min(d-a,b-d); dep=8.5*.8*sqrt(max(1-(1-min(max(e/14,0),1))**2,0)); side=hypot(p[0]-x,p[2]-z)
            if side<9.6+slack and y-dep*sqrt(max(1-(side/(9.6+slack))**2,0))-slack<p[1]<y+.5: return True
    return False
def to_limb(p,but=None): # how far outside the nearest limb, and where the middle of that is
    best=(999,None)
    for L in LIMBS:
        if L is but: continue
        for i in range(49):
            q=between(L,i/48); g=dist(q[:3],p[:3])-q[3]
            if g<best[0]: best=(g,q)
    return best
def grows(pts):
    p=pts[0]; r=p[3]
    return hypot(p[0],p[2])<hypot(*trunk(p[1],0)[::2])+r*.5 or p[1]<-20 or in_road(p[:3],r*.5) or to_limb(p,pts)[0]<r*.5
def root(d,side): # where something beside the road can start
    if any(a+9<d<b-9 for a,b in BR): return on(d,side*5.5,-3.2)[0]
    p=on(d,side*12,-5)[0]; g,q=to_limb(p); return q[:3] if g<34 and q[3]>1.4 else None
def limb(pts,twig=False,check=True,own=None,**k):
    bad={in_way(q[:3],q[3],own=own,**k) for q in(between(pts,i/24) for i in range(25))}-{None} if check else 0
    if bad and not twig: print('limb in the way at',sorted(bad),[tuple(round(v) for v in p) for p in pts])
    if bad and twig: return False
    (TWIGS if twig else LIMBS).append(pts); return True
def clump(x,y,z,r):
    if in_way((x,y,z),r*.92,above=8): return False
    CL.append((x,y,z,r)); return True
def under(d,side=0,down=7.5): return on(d,side,-down)[0]
def bearer(d,h0,r0,r1,a=None,side=0,down=8.6,sag=6):
    p=under(d,side,down); a=atan2(p[2],p[0]) if a is None else a; q=trunk(h0,a,-6); m=[(q[i]*.45+p[i]*.55) for i in range(3)]; m[1]-=sag; limb([(*q,r0),(*m,(r0+r1)/2),(*p,r1)],below=.9,own=d)
# big limbs that carry the branches
for q in((175,58,13,6.5,.35),(300,60,15,7.5,-.12),(395,62,13,6.5,-.55),(560,64,13,6.5,-1.15),(660,66,11,6,-1.45),(2100,52,11,6,2.75)): bearer(*q)
for q in((1515,119,8,5.2,1.25),(1585,124,8,5.4,1.62)): bearer(*q,sag=-1.5)
for q in((15,55,9,4.2,1.55),(75,56,9,4.2,1.12),(2275,54,9,4.2,2.05)): bearer(*q,down=4.6)
# a second stem holds up the slide
SX,SZ=-212,72
LIMBS.append([(SX-10,-30,SZ+8,26),(SX-5,25,SZ+2,20),(SX,70,SZ,16),(SX+3,110,SZ-4,13),(SX+10,150,SZ,10),(SX+2,196,SZ-14,4)])
for d,h in((1712,78),(1755,74),(1800,68),(1845,64),(1890,60),(1935,56)):
    p=under(d,0,8.4 if d<1760 else 3.8); w=5.5 if d<1760 else 3.4; L_=hypot(p[0]-SX,p[2]-SZ); m=(SX+(p[0]-SX)*.6,h+(p[1]-h)*.42-4,SZ+(p[2]-SZ)*.6); limb([(SX+(p[0]-SX)/L_*8,h,SZ+(p[2]-SZ)/L_*8,8),(*m,w+1),(*p,w)],own=d)
limb([(*trunk(134,2.62,-6),10),(-105,131,48,8.5),(-165,124,66,8),(SX+4,114,SZ,8)])
# the crown
def bunch(x,y,z,k,spread,r0,r1,flat=.5):
    c=0
    for i in range(k):
        a=rnd.uniform(0,2*pi); q=spread*sqrt(rnd.random()); c+=clump(x+q*cos(a),y+rnd.uniform(-flat,flat)*spread,z+q*sin(a),rnd.uniform(r0,r1))
    return c
for i in range(15):
    a=2*pi*i/15+rnd.uniform(-.12,.12); h=[142,158,176][i%3]; R=[165,135,100][i%3]*rnd.uniform(.88,1.1); p=trunk(h,a,-7); e=(R*cos(a+.15),h+rnd.uniform(22,42),R*sin(a+.15)); m=((p[0]+e[0])*.5,(p[1]+e[1])*.5+3,(p[2]+e[2])*.5); r0=[8,7,6][i%3]
    limb([(*p,r0),(*m,r0*.72),(*e,r0*.3)]); 
    for t,k in((.45,3),(.66,5),(.84,7),(1,8)):
        q=between([(*p,1),(*m,1),(*e,1)],t); bunch(q[0],q[1]+6,q[2],k,17,8,14)
    for j in(-1,1):
        b=a+j*.32; q=between([(*p,1),(*m,1),(*e,1)],.55); f=(q[0]+48*cos(b+.5*j),q[1]+rnd.uniform(4,18),q[2]+48*sin(b+.5*j)); limb([(q[0],q[1],q[2],3),((q[0]+f[0])/2,(q[1]+f[1])/2+4,(q[2]+f[2])/2,2),(*f,.8)],twig=True); bunch(f[0],f[1]+3,f[2],7,14,7,12)
bunch(0,232,0,26,48,11,17,.3); bunch(SX,186,SZ,20,34,8,13,.35); bunch(SX+6,152,SZ,12,26,7,10,.3)
# boughs beside the road, some over it
def bough(d,side,up=0,reach=12):
    a=root(d,side); b,_=on(d+rnd.uniform(-5,5),side*(11+reach*.5),up-2); c,_=on(d+rnd.uniform(-8,8),side*(11+reach),up+2)
    if a is None or not limb([(*a,1.3),(*b,.85),(*c,.35)],twig=True,own=d if in_road(a) else None,below=-3.0): return 0
    k=sum(clump(c[0]+rnd.uniform(-5,5),c[1]+rnd.uniform(-2,4),c[2]+rnd.uniform(-5,5),rnd.uniform(3,5.6)) for _ in range(4)); return k
def arch(d,side): # from beside the road up and over it
    a=root(d,side); b,_=on(d,side*15,7); c,_=on(d+3,side*9,16); e,_=on(d+5,-side*4,18.5); g_,_=on(d,side*13.5,-2.5)
    if a is None or not limb([(*a,1.7),(*g_,1.55),(*b,1.3),(*c,1.0),(*e,.4)],twig=True,above=11,below=-3.5): return
    for q,k in((c,3),(e,4),(b,2)): [clump(q[0]+rnd.uniform(-5,5),q[1]+rnd.uniform(1,6),q[2]+rnd.uniform(-5,5),rnd.uniform(3.4,6)) for _ in range(k)]
KEEP=[] # stretches where something else stands beside the road: (from, to, side or 0 for both)
KEEP+=[(IN-26,OUT+14,0),(B1[0]-10,B1[1]+8,0),(B2[0]-10,B2[1]+8,0),(JF-46,JT+34,0),(LEN-70,LEN,1),(0,20,1),(160,440,-1),(1318,1394,0),(585,640,0)]
CABINS=[(28,-1,0,red,8,'start'),(62,1,20,blue,7,''),(536,-1,-1,mustard,9,''),(548,1,1,red,8,''),(660,-1,0,blue,8,''),(676,1,1,mossy,7,''),(706,-1,0,red,8,''),(930,1,1,mustard,8,''),(1010,1,2,mossy,7,''),(1090,1,1,red,8,''),(1165,-1,1,blue,7,''),(1235,-1,0,mustard,8,''),(1290,-1,1,red,7,''),(1455,-1,1,blue,8,''),(1500,1,0,mossy,8,''),(2075,1,0,red,8,''),(2110,1,1,mustard,7,''),(2150,-1,1,blue,8,''),(2215,-1,1,red,8,''),(2250,-1,0,mossy,7,'')]
for q in CABINS: KEEP.append((q[0]-11,q[0]+11,q[1]))
def kept(d,side): return any(a<=d<=b and k in(0,side) for a,b,k in KEEP)
for d in range(96,int(LEN)-60,17):
    for side in(-1,1):
        q=d+rnd.uniform(-5,5)
        if kept(q,side) or rnd.random()<.28: continue
        arch(q,side) if rnd.random()<.3 and q<IN-60 or q>1430 and rnd.random()<.25 else bough(q,side,rnd.uniform(-5,3),rnd.uniform(7,14))
# the way across the inside of the long bend: a fallen trunk with planks nailed on, and nothing to hold on to
CA,_=on(168,-9.2,.16); CB,_=on(431,-9.2,.16); CUT=dist(CA,CB); cry=atan2(-(CB[0]-CA[0]),-(CB[2]-CA[2]))*180/pi; crx=atan2(CB[1]-CA[1],hypot(CB[0]-CA[0],CB[2]-CA[2]))*180/pi; cut=lambda t,up=0,side=0:(CA[0]+(CB[0]-CA[0])*t+side*cos(cry*pi/180),CA[1]+(CB[1]-CA[1])*t+up,CA[2]+(CB[2]-CA[2])*t-side*sin(cry*pi/180))
print('cut',round(CUT),'instead of',431-168,'heading',round(cry),'roads',round(on(168,0)[1]),round(on(431,0)[1]),'pitch',round(crx,1))
limb([(*cut(.045,-3.6),1.5),(*cut(.3,-3.4,.6),2.7),(*cut(.6,-3.5,-.5),2.9),(*cut(.955,-3.6),1.7)],check=False)
m_=cut(.42,-5); a_=atan2(m_[2],m_[0]); limb([(*trunk(62,a_,-6),11),(*[(trunk(62,a_)[i]*.5+m_[i]*.5)-(7 if i==1 else 0) for i in range(3)],7),(*m_,3.2)])
QS=cut(.5,2.2,-11); limb([(*cut(.42,-9,-2),3.2),(QS[0],QS[1]-4.5,QS[2],2.6),(QS[0],QS[1]-.1,QS[2],2.2)],check=False) # the squirrel's stump
TK=[]; TIRES=(1331,1356,1381)
for d in TIRES: # one limb from the trunk for each tire
    p,r=on(d,0,18.6); a_=atan2(p[2],p[0]); e,_=on(d,9*(1 if hypot(*[on(d,9)[0][i] for i in(0,2)])>hypot(p[0],p[2]) else -1),20.5); limb([(*trunk(p[1]-7,a_,-5),3.4),(p[0]*.8,p[1]+1.6,p[2]*.8,2.4),(p[0],p[1]+1.2,p[2],1.7),(*e,.8)],below=-9); TK.append((d,p,r)); bunch(e[0]*1.06,e[1]+4,e[2]*1.06,5,7,4,6)
a_=-1.05; PQ=trunk(127,a_,11); limb([(*trunk(121,a_,-6),4.5),(*trunk(124,a_,5),3.4),(PQ[0],PQ[1]-1.6,PQ[2],2.0),(*trunk(128.5,a_,19),.9)]) # the owl's
for w_,L_ in(('limb',LIMBS),('twig',TWIGS)):
    for q in L_:
        if not grows(q): print('loose',w_,[tuple(round(v,1) for v in p) for p in q])
print('limbs',len(LIMBS),'twigs',len(TWIGS),'clumps',len(CL))
arr=lambda L:'Array[PackedFloat32Array]([%s])'%', '.join('PackedFloat32Array(%s)'%', '.join(f'{v:.4g}' for p in q for v in p) for q in L)
s.n('Trunk','StaticBody3D',script=s.e('Script',F+'tree_trunk.gd'),enters=IN,leaves=OUT,bark=bark,inside=shader('treehouse/inside')); refs('road = NodePath("../Road")','road')
tl=s.e('Script',F+'tree_limbs.gd')
s.n('Limbs','StaticBody3D',script=tl,limbs=arr(LIMBS),sides=14,bark=bark); s.n('Twigs','StaticBody3D',script=tl,limbs=arr(TWIGS),sides=6,bark=bark,is_solid='false',collision_layer=0)
s.n('Leaves','Node3D',script=s.e('Script',F+'tree_leaves.gd'),clumps='PackedFloat32Array(%s)'%', '.join(f'{v:.4g}' for c in CL for v in c),material=foliage,leaves=54,has_shadow='true')
s.n('Forest','Node3D',script=s.e('Script',F+'tree_forest.gd'),material=shader('treehouse/forest'),hills=s.r('StandardMaterial3D',shading_mode=0,cull_mode=2,disable_fog='true',albedo_color='Color(0.42, 0.56, 0.6, 1)'))
air=s.r('ShaderMaterial',shader=s.e('Shader',F+'air.gdshader')); s.n('Air','MultiMeshInstance3D',script=s.e('Script',F+'tree_air.gd'),material_override=air)
own_sound('Wind','wind',db=-15,flat=True,auto=True)
puff(s,'Poof','.',(.36,.5,.12),46,2.2,1.5,7,17,62,(0,-9,0),one_shot='true',explosiveness=.95); own_sound('Rustle','rustle','Poof',6,400,60)
# struts from the trunk up to the decks around it
struts=[]
for d in range(900,1480,13):
    for sd in(-6,6):
        a,_=on(d,sd,-1.7); R_=hypot(a[0],a[2]); an=atan2(a[2],a[0]); q=trunk(a[1]-15-(R_-54)*.12,an,-1)
        if R_<112 and not any(in_way([q[i]+(a[i]-q[i])*t for i in range(3)],.4,below=1.5) for t in(.1,.3,.5,.7,.85)): struts.append(rod(q,a,1.0))
for d in range(690,735,15):
    for sd in(-6,6): a,_=on(d,sd,-1.7); struts.append(rod(trunk(a[1]-16,atan2(a[2],a[0]),-1),a,1.0))
s.n('Struts','Node3D'); 
for i in range(4): many12(f'Struts{i}',s.r('BoxMesh',material=beam,size=V(1,1,1)),[q for q in struts if (atan2(q[11],q[3])/(2*pi)%1)*4//1==i],'Struts')
print('struts',len(struts))
# ---- bridges and catapult
mast=planks((.42,.26,.14),6.0); brm=s.r('ShaderMaterial',shader=s.e('Shader',F+'bridge.gdshader'),**{'shader_parameter/specks':specks})
for i,sd in enumerate((1.0,-1.0)): s.n(f'RopeBridge{i}','Node3D',script=s.e('Script',F+'tree_bridge.gd'),number=i,missing_side=sd,wood=brm,mast=mast); refs('road = NodePath("../Road")','road')
s.n('Catapult','Node3D',script=s.e('Script',F+'tree_catapult.gd'),bark=bark,rope=ropem); refs('road = NodePath("../Road")','road'); own_sound('Twang','twang','Catapult',7,240,26)
puff(s,'Chips','Catapult',(.55,.4,.2),40,1.4,.45,5,13,50,(0,-14,0),one_shot='true',explosiveness=.95)
g='Catapult/Arms'; s.n('Arms','Node3D','Catapult',transform=T(0,.0,9.0))
for j in range(9): plate(f'Slat{j}',(17.4,.3,1.02),(0,.05,-10.1+j*1.1),(wood,pale)[j%2],g)
for x in(-6,0,6): plate(f'Bearer{x+6}',(.7,.6,10.4),(x,-.4,-5.2),beam,g)
for x in(-6.9,6.9): plate(f'Hz{int(x)}',(1.6,.05,9.6),(x,.24,-5.6),hz,g)
# ---- treehouses
nb=0; s.n('Village','Node3D'); LP=[]; roofs=(beam,mossy,red)
def lantern(x,y,z): LP.append((x,y,z,1,0))
def cabin(d,side,lift,m,w,kind=''):
    """A house on a platform of its own beside the road, held up by struts from the road's own beams or branch."""
    global nb
    base,r=on(d,side*(10.9+w/2+1.2),-.1+lift*2.2); g=f'Cabin{nb}'; ry=r-90*side
    if in_way((base[0],base[1]+3,base[2]),w*.45,above=4,below=5) is not None and lift*0==0:
        bad=in_way((base[0],base[1]+3,base[2]),w*.45,above=4,below=5); 
        if min(abs(bad-d),LEN-abs(bad-d))>40: print('cabin',d,'over road at',bad)
    s.n(g,'Node3D','Village',transform=T(*base,ry=ry)); g='Village/'+g; h=4.2+(nb%3)*.7; dp=w*.8; t=roofs[nb%3]; pw=w+4
    block('Deck',(pw,.45,w+2.4),(0,-.23,0),wood,parent=g); block('Room',(w,h,dp),(0,h/2,-.7),m,parent=g)
    look('Roof',s.r('PrismMesh',material=t,size=V(w+2.2,w*.42,dp+2.4)),T(0,h+w*.21-.1,-.5),g)
    f=dp/2-.7; plate('Door',(1.5,2.5,.16),(-w*.22,1.25,f+.05),dark if nb%4==1 else beam,g); plate('Frame',(1.9,2.8,.1),(-w*.22,1.4,f+.03),pale,g)
    for j,(x,y) in enumerate(((w*.22,2.0),(-w*.22,h-.6)) if h>5 else ((w*.22,2.0),)): plate(f'Window{j}',(1.5,1.3,.14),(x,y,f+.05),lamp,g); plate(f'Rim{j}',(1.9,1.7,.08),(x,y,f+.03),pale,g); plate(f'BarA{j}',(.12,1.3,.2),(x,y,f+.06),beam,g); plate(f'BarB{j}',(1.5,.12,.2),(x,y,f+.06),beam,g)
    for sx in(-1,1): plate(f'Side{sx+1}',(.14,1.3,1.5),(sx*(w/2+.02),2.0,-.7),lamp,g); plate(f'Corner{sx+1}',(.5,h,.5),(sx*w/2,h/2,f-.1),beam,g)
    # what the house is patched up with
    k=nb%5
    if k==0: plate('Patch',(2.2,1.4,.1),(w*.18,h-.55,f+.08),hz,g,rz=7)
    if k==1: look('Pipe',cylm(.35,.35,3.4,iron,10),T(w*.28,h+w*.25+.6,-1.4),g); look('Cap',cylm(.1,.6,.4,iron,10),T(w*.28,h+w*.25+2.4,-1.4),g)
    if k==2: look('Dish',ballm(1.1,wht,14,.7),T(-w*.3,h+w*.3,.2,rx=60),g); plate('DishPole',(.14,1.4,.14),(-w*.3,h+w*.12,-.1),iron,g)
    if k==3: look('Tire',s.r('TorusMesh',material=rubber,inner_radius=.45,outer_radius=.9,rings=14,ring_segments=7),T(w*.22,h-.9,f+.2,rx=90),g)
    if k==4: plate('Panel',(2.4,1.6,.1),(-w*.05,h-.75,f+.08),wht,g,rz=-5); plate('PanelStripe',(2.4,.3,.12),(-w*.05,h-.75,f+.09),s.mat((.85,.3,.1),0,.7),g,rz=-5)
    # rail around the back and sides of the platform
    for j,(sz,at) in enumerate((((pw,.2,.24),(0,1.0,-w/2-1.05)),((.24,.2,w+2),(-pw/2+.12,1.0,0)),((.24,.2,w+2),(pw/2-.12,1.0,0)))): plate(f'Rail{j}',sz,at,pale,g)
    many('Posts',box_mesh((.26,1.1,.26),pale),[(x,.55,-w/2-1.05,1,0) for x in(-pw/2+.12,-pw/6,pw/6,pw/2-.12)]+[(sx*(pw/2-.12),.55,z,1,0) for sx in(-1,1) for z in(0,w/2+1)],g)
    # struts: down and back under the road, which is towards +z
    many12('Struts',s.r('BoxMesh',material=beam,size=V(1,1,1)),[rod((x,-.4,-w*.35),(x*.8,-7.0-lift*2.2,w/2+5.2),.55) for x in(-w*.38,w*.38)]+[rod((x,-.7,-w/2-.7),(x,-.7,w/2+3.2),.6) for x in(-w*.38,w*.38)],g)
    lx,ly,lz=pw/2-.4,2.6,w/2+.8; plate('LampPost',(.2,3.0,.2),(lx,1.5,lz),beam,g); look('Lamp',ballm(.32,lamp,8),T(lx,3.1,lz),g)
    if lift: # a ladder down to the road
        L_=abs(lift)*2.2+.4; plate('LadderA',(.14,L_+1,.14),(-.5,-lift*1.1+.3,w/2+1.35),pale,g); plate('LadderB',(.14,L_+1,.14),(.5,-lift*1.1+.3,w/2+1.35),pale,g); many('Rungs',box_mesh((1.1,.1,.12),pale),[(0,-(lift*2.2) *(j+.5)/max(int(L_/.5),1)+.2,w/2+1.4,1,0) for j in range(max(int(L_/.5),1))],g)
    nb+=1
for d,side,lift,m,w,kind in CABINS: 
    if kind!='start' and abs(lift)<10: cabin(d,side,lift,m,float(w))
# houses that the road goes through
def hall(name,d,L_,m,rm,board):
    (x,y,z),r=on(d,0); g=name; s.n(g,'Node3D',transform=Tt(x,y,z,slope(d,L_),r)); W_=12.0
    print(name,'bends',round(bend(d),1),'drift',[round(max(abs(-(q[0]-x)*cos(r*pi/180)+(q[2]-z)*sin(r*pi/180)) for q in(on(d+e,0)[0],)),1) for e in(-L_/2,L_/2)])
    for q,sx in(('L',-1),('R',1)):
        for j,z_ in enumerate((-L_/3,0,L_/3)):
            if j==1: block(f'Sill{q}',(.6,2.4,L_/3),(sx*W_,.4,z_),m,parent=g); plate(f'Top{q}',(.6,2.6,L_/3),(sx*W_,7.7,z_),m,g); plate(f'Bar{q}',(.3,4.8,.3),(sx*W_,4,z_),beam,g)
            else: block(f'Wall{q}{j}',(.6,9.8,L_/3),(sx*W_,4.1,z_),m,parent=g); plate(f'Pane{q}{j}',(.8,1.7,2.0),(sx*W_,4.6,z_),lamp,g); plate(f'PaneRim{q}{j}',(.7,2.1,2.4),(sx*W_,4.6,z_),pale,g)
        for e in(-1,1): plate(f'Post{q}{e+1}',(1.1,10.6,1.1),(sx*(W_-.1),3.7,e*L_/2),beam,g)
        plate(f'Foot{q}',(.9,1.0,L_),(sx*(W_-.4),-1.2,0),beam,g)
    look('Roof',s.r('PrismMesh',material=rm,size=V(2*W_+4,6.5,L_+3)),T(0,12.2,0),g); plate('Ceiling',(2*W_,.3,L_),(0,8.95,0),beam,g)
    for e in(-1,1): plate(f'Tie{e+1}',(2*W_+2,1.0,.8),(0,8.6,e*(L_/2)),beam,g)
    for j in range(3): x_=(j-1)*6.4; plate(f'Cord{j}',(.06,1.5,.06),(x_,8.2,0),blk,g); look(f'Bulb{j}',ballm(.45,lamp,10),T(x_,7.3,0),g)
    if board: plate('Board',(9.6,2.0,.3),(0,10.6,L_/2+1.64),pale,g); text('Name',board,T(0,10.6,L_/2+1.81),130,g,'Color(0.3, 0.13, 0.05, 1)',px=.0125)
    return g
def flat(a,b): return min(range(a,b),key=lambda q:abs(bend(q))+abs(on(q+12,0)[1]-on(q-12,0)[1]))
V1,V2=flat(596,634),flat(1405,1436)
g=hall('Clubhouse',V1,20,red,mossy,'CLUBHOUSE'); hall('Workshop',V2,18,blue,beam,'')
# ---- the start: an arch of two trunks and a sign, and a platform for everybody's karts
s.n('Camp','Node3D'); (x,y,z),r=on(0,0)
for q,sx in(('L',-1),('R',1)): (a,b,c),_=on(3,sx*11.6); look('Pole'+q,cylm(.55,.8,15,bark,10),T(a,b+4.5,c),'Camp')
(a,b,c),r0=on(3,0); s.n('Arch','Node3D','Camp',transform=T(a,b,c,ry=r0)); g='Camp/Arch'; plate('Beam',(26,.9,.9),(0,11.4,0),beam,g); plate('Board',(17,3.0,.4),(0,9.2,.2),pale,g); plate('Edge',(17.6,.35,.6),(0,10.75,.2),red,g); plate('Edge2',(17.6,.35,.6),(0,7.65,.2),red,g); text('Title','THE TREEHOUSE',T(0,9.2,.42),150,g,'Color(0.3, 0.13, 0.05, 1)',px=.0135)
[plate(f'Hang{j}',(.12,1.0,.12),(x_,10.9,.2),ropem,g) for j,x_ in enumerate((-6,6))]
CX,CY,CZ=-24.0,80.0,142.7; block('Floor',(70,.6,15.6),(CX,CY-.35,CZ),wood,parent='Camp'); block('Fence',(70,1.1,.4),(CX,CY+.5,CZ+7.7),pale,parent='Camp'); [block(f'FenceEnd{j}',(.4,1.1,15.6),(CX+sx*34.8,CY+.5,CZ),pale,parent='Camp') for j,sx in enumerate((-1,1))]
many12('CampStruts',s.r('BoxMesh',material=beam,size=V(1,1,1)),[rod((CX+e,CY-.7,CZ+6.5),(CX+e,CY-8.5,CZ-14),.8) for e in range(-32,33,8)]+[rod((CX-34,CY-1,CZ+q),(CX+34,CY-1,CZ+q),.8) for q in(-4,5)],'Camp')
# ---- pads, crates, loose things
s.n('ItemCrates','Node3D'); ic=s.e('PackedScene','res://items/item_crate.tscn'); q=0
for d in(195,400,650,905,1140,1300,1520,1745,1960,2170):
    for sd in(-5.4,-1.8,1.8,5.4): (x,y,z),_r=on(d,sd); s.n(f'Crate{q}',None,'ItemCrates',inst=ic,transform=T(x,y,z)); q+=1
s.n('BoostPads','Node3D')
for i,(d,sd) in enumerate(((52,-3.2),(330,3.4),(B1[0]-14,0),(700,3),(IN+20,-3.5),(IN+20,3.5),(985,-3),(1110,3),(1262,-3.2),(1412,0),(JF-34,-4),(JF-34,0),(JF-34,4),(1772,-3),(1772,3),(1850,0),(2060,3),(2235,-3))): (x,y,z),r=on(d,sd,.012); s.n(f'Pad{i}',None,'BoostPads',inst=bp,transform=Tt(x,y,z,slope(d),r))
s.n('Bumps','Node3D'); rmp=s.e('PackedScene','res://levels/ramp.tscn')
for i,(d,sd) in enumerate(((725,0),(1205,3.2),(1890,-2.8))):
    (x,y,z),r=on(d,sd); s.n(f'Ramp{i}',None,'Bumps',inst=rmp,transform=Tt(x,y,z,slope(d+3,6),r))
s.n('Props','Node3D'); ac=s.e('PackedScene',F+'acorn.tscn'); cn=s.e('PackedScene','res://levels/cone.tscn'); bx_=s.e('PackedScene','res://levels/cardboard_box.tscn'); k=0
def prop(at,inst=ac,ry=0):
    global k; s.n(f'Prop{k}',None,'Props',inst=inst,transform=T(*at,ry=ry)); k+=1
for d,m_ in((128,3),(215,3),(585,3),(690,3),(int(IN)+45,4),(960,3),(1075,3),(1180,3),(1345,2),(1440,3),(1730,3),(2020,2),(2095,3),(2200,3)):
    sg=(-1)**int(m_+d)
    for i in range(m_): prop(on(d+i*3.4,sg*(5.4-(i%2)*1.6),.03)[0],(ac,ac,bx_)[(i+m_)%3],i*40)
ws=s.e('Script','res://items/weapon_spot.gd'); s.n('Weapons','Node3D')
for q_,(k_,at) in enumerate(((21,on(118,-8.6,.4)[0]),(19,on(545,8.6,.4)[0]),(18,on(IN+56,-15,.1)[0]),(15,on(1130,-8.6,.4)[0]),(19,on(1450,8.6,.4)[0]),(21,on(2080,-8.6,.4)[0]))): s.n(f'Spot{q_}','Marker3D','Weapons',transform=T(*at),script=ws,kind=k_,seconds=25.0)
# arrows at the tight bends
s.n('Arrows','Node3D'); ab=0; d=60; cream='Color(1, 0.9, 0.7, 1)'
while d<LEN-30:
    b=bend(d)
    if abs(b)>34 and all(abs(bend(d+e))<=abs(b)+.01 for e in range(-24,25,3)):
        for e in(-14,0,14):
            q=d+e
            if any(a_-6<q<b_+6 for a_,b_ in(B1,B2,(IN,OUT),(JF-20,JT+30),(V1-14,V1+14),(V2-14,V2+14))): continue
            side=(1 if b>0 else -1)*10.2; (x,y,z),r=on(q,side,2.2); q_=f'Board{ab}'; ab+=1
            s.n(q_,'Node3D','Arrows',transform=T(x,y,z,ry=r+(1 if b>0 else -1)*-38)); plate('Post',(.24,2.6,.24),(0,-1.0,-.16),beam,'Arrows/'+q_); plate('Back',(3.2,1.3,.16),(0,0,0),red,'Arrows/'+q_); text('Text','<<<' if b>0 else '>>>',T(0,.05,.09),104,'Arrows/'+q_,cream)
        d+=40
    d+=3
# lanterns on the rails, one every sixteen metres
for L_,sd in((LR,-1),(RR,1)):
    for a,b in L_:
        if a>=SL[0]-70 and b<=SL[1]+1: continue
        for i in range(int((b-a)//16)+1):
            d=a+.3+i*(b-a-.6)/max(int((b-a)//16),1)
            if not IN-4<d<OUT+4: (x,y,z),_=on(d,sd*10.3,1.72); lantern(x,y,z)
# ---- the way across
block('ShortWay',(5.6,.5,CUT+3),cut(.5,-.24),pale,ry=cry,rx=crx); block('ShortWayBeams',(4.6,.9,CUT-8),cut(.5,-.9),beam,ry=cry,rx=crx,solid=False)
for t in(.22,.5,.78):
    for sd in(-1.4,1.4): s.n(f'Crate{q}',None,'ItemCrates',inst=ic,transform=T(*cut(t,.05,sd))); q+=1
s.n('CutPad',None,'BoostPads',inst=bp,transform=Tt(*cut(.36,.03),crx,cry))
# ---- the squirrel
fur=s.mat((.62,.3,.12),0,.95); cream_=s.mat((.93,.78,.55),0,.95); ink=s.mat((.02,.02,.025),0,.15); nut=s.mat((.6,.36,.13),0,.55); cap_=s.mat((.32,.19,.09),0,.95)
tp,_=on(320,0); s.n('Acorns','Node3D',transform=T(*QS,ry=atan2(-(tp[0]-QS[0]),-(tp[2]-QS[2]))*180/pi),script=s.e('Script',F+'tree_acorns.gd'),zone='Vector2(235, 405)',acorn_mesh=s.e('ArrayMesh',F+'acorn.res'),shadow_material=s.r('ShaderMaterial',shader=s.e('Shader',F+'acorn_shadow.gdshader'))); refs('road = NodePath("../Road")','road')
def ell(n,m,r,h,at,g,rx=0,rz=0,seg=14): look(n,ballm(r,m,seg,h),T(*at,rx=rx,rz=rz),g)
s.n('Squirrel','Node3D','Acorns'); g='Acorns/Squirrel'
ell('Body',fur,1.25,3.5,(0,1.7,.1),g,rx=-8); ell('Belly',cream_,.95,2.7,(0,1.6,-.42),g,rx=-8)
for sx in(-1,1): ell(f'Leg{sx+1}',fur,.75,1.5,(sx*.85,.75,-.1),g); ell(f'Foot{sx+1}',cream_,.38,.5,(sx*.85,.2,-.95),g,rx=0)
ell('ArmL',fur,.33,1.7,(-1.05,2.3,-.55),g,rx=50)
s.n('Arm','Node3D',g,transform=T(1.05,2.9,-.2)); ell('Upper',fur,.35,1.9,(0,.8,0),g+'/Arm'); look('Held',s.e('ArrayMesh',F+'acorn.res'),T(0,2.0,-.3),g+'/Arm')
s.n('Head','Node3D',g,transform=T(0,3.6,-.25)); h=g+'/Head'; ell('Skull',fur,.98,1.8,(0,.2,0),h); ell('Snout',cream_,.55,.8,(0,-.08,-.72),h); ell('Nose',ink,.16,.25,(0,.1,-1.25),h); plate('Teeth',(.3,.34,.1),(0,-.42,-1.12),wht,h)
for sx in(-1,1): ell(f'Eye{sx+1}',ink,.19,.42,(sx*.42,.42,-.78),h); ell(f'Glint{sx+1}',wht,.06,.12,(sx*.4,.52,-.95),h,seg=8); look(f'Ear{sx+1}',cylm(.04,.34,.9,fur,8),T(sx*.55,1.15,.1,rz=-sx*14),h); plate(f'Brow{sx+1}',(.5,.1,.1),(sx*.42,.76,-.86),ink,h,rz=sx*18)
s.n('Tail','Node3D',g,transform=T(0,.7,1.0)); h=g+'/Tail'
for j,(y_,z_,r_) in enumerate(((.3,.4,.6),(1.2,.95,.85),(2.3,1.15,1.0),(3.4,1.0,1.05),(4.4,.55,.9),(4.9,-.15,.6))): ell(f'Puff{j}',(fur,cream_)[j%3==2],r_,r_*2,(0,y_,z_),h,seg=12)
# ---- tire swings
s.n('Swings','Node3D',script=s.e('Script',F+'tree_swings.gd')); s.n('Tires','Node3D','Swings'); donut=s.r('TorusMesh',material=rubber,inner_radius=1.0,outer_radius=2.0,rings=22,ring_segments=10); lug=box_mesh((.5,.2,1.15),rubber)
for j,(d,p,r) in enumerate(TK):
    s.n(f'Tire{j}','Node3D','Swings/Tires',transform=T(*p,ry=r)); g=f'Swings/Tires/Tire{j}'; look('Rope',cylm(.13,.13,15.2,ropem,7),T(0,-7.6,0),g); look('Knot',ballm(.4,ropem,8),T(0,-15.0,0),g); look('Tire',donut,T(0,-17,0,rx=90),g); many('Lugs',lug,[(2.0*sin(a*pi/7),-17+2.0*cos(a*pi/7),0,1,0,0,-a*180/7) for a in range(14)],g)
# ---- the beehive hangs over the road from a pole
HD=652; (x,y,z),r=on(HD,-9.4); straw=s.mat((.88,.62,.2),0,.9); straw2=s.mat((.7,.44,.12),0,.9)
s.n('Hive','Node3D',transform=T(x,y,z,ry=r),script=s.e('Script',F+'tree_hive.gd'),bee_mesh=s.e('ArrayMesh',F+'bee.res')); block('Pole',(.5,7.4,.5),(-.3,3.0,0),beam,parent='Hive'); plate('Arm',(5.4,.42,.42),(2.2,6.5,0),beam,'Hive'); look('Prop','%s'%box_mesh((3.3,.3,.3),beam),T(.95,5.5,0,rz=42),'Hive')
s.n('Comb','Node3D','Hive',transform=T(4.2,6.3,0)); g='Hive/Comb'; look('Rope',cylm(.08,.08,1.2,ropem,6),T(0,-.6,0),g)
for j,(y_,r_) in enumerate(((-1.3,.7),(-1.75,1.05),(-2.25,1.25),(-2.75,1.3),(-3.25,1.15),(-3.7,.8))): look(f'Ring{j}',ballm(r_,(straw,straw2)[j%2],16,.85),T(0,y_,0),g)
look('Hole',cylm(.3,.3,.12,dark,12),T(0,-2.75,1.27,rx=90),g); own_sound('Buzz','buzz','Hive',0,70,9,auto=True)
# ---- the owl. It faces -z
fe=s.mat((.45,.3,.18),0,.95); fl=s.mat((.84,.7,.5),0,.95); fd=s.mat((.27,.17,.1),0,.95); beak=s.mat((.95,.6,.12),0,.5); eye=glow((1.9,1.2,.15))
q0=trunk(127,a_,24); s.n('Owl','Node3D',transform=T(PQ[0],PQ[1]+2.6,PQ[2],ry=atan2(-(q0[0]-PQ[0]),-(q0[2]-PQ[2]))*180/pi),script=s.e('Script',F+'tree_owl.gd'),swoop='Vector2(1300, 1085)'); refs('road = NodePath("../Road")','road'); g='Owl'
ell('Body',fe,1.7,4.6,(0,0,.1),g,rx=14); ell('Breast',fl,1.35,3.7,(0,-.15,-.55),g,rx=14); plate('TailA',(1.7,.25,2.6),(0,-1.7,1.9),fd,g,rx=-24); 
many('Flecks',s.r('PrismMesh',material=fe,size=V(.42,.4,.12)),[((c-(rw%2)*.5)*.62,.75-rw*.62,-1.78+abs(c-(rw%2)*.5)**2*.13-(0 if rw<2 else -.05*(rw-1)**2),1,0,14,180) for rw in range(4) for c in(-1,0,1)],g)
for sx in(-1,1): [plate(f'Claw{sx+1}{j}',(.17,.55,.3),(sx*.7+(j-1)*.28,-2.35,-.6),beak,g,rx=-25) for j in range(3)]
s.n('Head','Node3D',g,transform=T(0,2.35,-.25)); h='Owl/Head'; ell('Skull',fe,1.45,2.3,(0,.15,0),h)
for sx,q_ in((-1,'L'),(1,'R')): look('Disc'+q_,cylm(.75,.82,.18,fl,18),T(sx*.62,.2,-1.12,rx=90),h); look('Eye'+q_,cylm(.46,.46,.12,eye,18),T(sx*.6,.22,-1.24,rx=90),h); look('Pupil'+q_,cylm(.2,.2,.1,ink,12),T(sx*.55,.2,-1.31,rx=90),h); look('Tuft'+q_,cylm(.03,.34,1.2,fd,7),T(sx*.95,1.25,-.1,rz=-sx*28),h); plate('Brow'+q_,(1.25,.28,.5),(sx*.62,.72,-1.22),fd,h,rz=sx*22)
look('Beak',cylm(.02,.27,.75,beak,8),T(0,-.18,-1.4,rx=205),h)
for sx,q_ in((-1,'L'),(1,'R')):
    s.n('Wing'+q_,'Node3D',g,transform=T(sx*1.35,1.0,.1)); h='Owl/Wing'+q_; plate('Arm',(3.0,.36,1.5),(sx*1.5,0,0),fe,h); plate('Hand',(2.6,.26,1.35),(sx*4.1,.02,.1),fe,h,ry=-sx*9)
    for j in range(7): plate(f'Feather{j}',(.72,.12,2.3 if j<4 else 2.6),(sx*(.55+j*.78),-.05-.012*j,1.25+(.12*j if j>3 else 0)),(fd,fl)[j%2],h,ry=sx*(j*3.5))
own_sound('Hoot','hoot','Owl',8,420,70)
# ---- the lumberjack: a dummy as tall as the tree is thick. Only comes up for the malfunction
yel=s.mat((.98,.78,.1),0,.6); flannel=s.mat((.72,.12,.09),0,.95); check=s.mat((.12,.05,.05),0,.95); denim=s.mat((.2,.28,.42),0,.95); beard=s.mat((.4,.2,.09),0,1); steel=s.mat((.72,.74,.78),.8,.3); orange=s.mat((.95,.42,.06),0,.45)
LJ=(-112.0,0.0,-138.0); s.n('Lumberjack','Node3D',transform=T(*LJ,ry=atan2(LJ[0],LJ[2])*180/pi),visible='false'); g='Lumberjack' # -z towards the trunk
def capm(r,h,m,seg=20): return s.r('CapsuleMesh',material=m,radius=float(r),height=float(h),radial_segments=seg,rings=6)
look('Torso',capm(27,84,flannel),T(0,58,0),g); look('Hips',capm(26.5,60,denim),T(0,20,0),g); [look(f'Band{j}',cylm(27.3,27.3,3,check,24),T(0,y_,0),g) for j,y_ in enumerate((44,58,72))]
[plate(f'Strap{sx+1}',(5,46,3),(sx*12,58,-25.4),denim,g) for sx in(-1,1)]
look('Neck',cylm(9,11,12,blk,16),T(0,98,0),g); look('Head',ballm(23,yel,26),T(0,120,-2),g); [look(f'Eye{sx+1}',ballm(4.6,ink,14),T(sx*8.5,124,-21.5),g) for sx in(-1,1)]; [plate(f'Brow{sx+1}',(12,3,3),(sx*8.5,131.5,-22),beard,g,rz=sx*16) for sx in(-1,1)]
look('Beard',ballm(16,beard,14,30),T(0,108,-12),g); look('Tache',capm(3,22,beard,10),T(0,115,-24,rz=90),g); look('Beanie',s.r('SphereMesh',material=s.mat((.13,.35,.3),0,1),radius=23.6,height=22.0,is_hemisphere='true',radial_segments=24,rings=7),T(0,126,-1),g); look('BeanieRim',cylm(24.6,24.6,6,s.mat((.1,.27,.23),0,1),24),T(0,128,-1),g); look('Bobble',ballm(5,wht,12),T(0,150,-1),g)
s.n('Saw','Node3D',g); h=g+'/Saw' # the saw and the arms that hold it slide to and fro
for sx in(-1,1): many12(f'Arm{sx+1}',cylm(8.4,8.4,1,flannel,14),[(lambda v:[v[0],v[2],-v[1],v[3],v[4],v[6],-v[5],v[7],v[8],v[10],-v[9],v[11]])([w_*1.0 for w_ in rod((sx*29,86,2),(sx*30,60,-24))]),(lambda v:[v[0],v[2],-v[1],v[3],v[4],v[6],-v[5],v[7],v[8],v[10],-v[9],v[11]])(rod((sx*30,60,-24),(sx*9,56,-46)))],h); look(f'Shoulder{sx+1}',ballm(9.5,flannel,14),T(sx*28,87,2),h); look(f'Elbow{sx+1}',ballm(8.6,check,14),T(sx*30,60,-24),h); look(f'Hand{sx+1}',ballm(8.5,blk,14),T(sx*8,56,-48),h)
plate('Motor',(17,20,30),(0,54,-62),orange,h); plate('MotorTop',(13,5,24),(0,66,-62),blk,h); look('Pull',cylm(5,5,2,wht,16),T(9,54,-62,rz=90),h); plate('Bar',(3.0,13,76),(0,54,-112),steel,h); look('BarTip',cylm(6.5,6.5,3.0,steel,18),T(0,54,-150,rz=90),h); many('Teeth',box_mesh((4.4,2.2,2.6),blk),[(0,54+sx*7,-78-j*6.0,1,0) for j in range(13) for sx in(-1,1)],h)
puff(s,'Dust',h,(.95,.76,.45),70,2.4,3.2,16,40,38,(0,-14,0),position=V(0,56,-124)); s.nodes[-1]=s.nodes[-1].replace('direction = Vector3(0, 1, 0)','direction = Vector3(0.2, 0.7, 1)')
own_sound('Roar','chainsaw','Lumberjack',2,flat=True)
# ---- the hollow, where everybody who ran away from the lab lives
HM=(IN+OUT)/2; (x,y,z),r=on(HM,0,-.66); s.n('Den','Node3D',transform=T(x,y,z,ry=r)); g='Den'; ker=0
def dbox(n,size,at,m,ry=0,**k): block(n,size,(at[0],at[1]+size[1]/2,at[2]),m,ry=ry,parent=g,**k)
rugs=(s.mat((.5,.13,.12),0,1),s.mat((.2,.33,.4),0,1),s.mat((.72,.52,.18),0,1))
for j,(x_,z_,w_,c) in enumerate(((-18,3,5.5,0),(18,-4,5.8,1),(17,10,3.8,2))): look(f'Rug{j}',cylm(w_,w_,.05,rugs[c],24),T(x_,.03,z_),g); look(f'RugIn{j}',cylm(w_*.72,w_*.72,.07,rugs[(c+1)%3],24),T(x_,.03,z_),g); look(f'RugMid{j}',cylm(w_*.4,w_*.4,.09,rugs[(c+2)%3],20),T(x_,.03,z_),g)
def couch(x_,z_,ry,c):
    global ker; n_=f'Couch{ker}'; ker+=1; m=s.mat(c,0,.95); s.n(n_,'StaticBody3D',g,transform=T(x_,0,z_,ry=ry)); h=g+'/'+n_; s.n('Shape','CollisionShape3D',h,transform=T(0,.6,0),shape=box_shape((3.6,1.2,1.5))); plate('Seat',(3.6,.66,1.5),(0,.36,0),m,h); plate('Back',(3.6,1.1,.45),(0,1.0,.6),m,h); [plate(f'Arm{sx+1}',(.45,.85,1.5),(sx*1.7,.62,0),m,h) for sx in(-1,1)]
couch(-20.5,3,-90,(.45,.2,.42)); couch(-16,8.4,0,(.3,.4,.28)); couch(20.5,-6,90,(.6,.3,.14))
def bunk(x_,z_,ry):
    global ker; n_=f'Bunk{ker}'; ker+=1; s.n(n_,'StaticBody3D',g,transform=T(x_,0,z_,ry=ry)); h=g+'/'+n_; s.n('Shape','CollisionShape3D',h,transform=T(0,2.4,0),shape=box_shape((4.6,4.8,2.2)))
    many('Posts',box_mesh((.24,5.4,.24),beam),[(sx*2.2,2.7,sz*1.0,1,0) for sx in(-1,1) for sz in(-1,1)],h)
    for j in range(3): plate(f'Bed{j}',(4.5,.2,2.1),(0,.6+j*1.7,0),pale,h); plate(f'Sheet{j}',(3.3,.22,2.0),(.5,.8+j*1.7,0),rugs[(j+ker)%3],h); plate(f'Pillow{j}',(.9,.26,1.5),(-1.7,.83+j*1.7,0),wht,h)
bunk(-25,-7,72); bunk(-22.5,-13,55); bunk(25,3.5,-85)
# screens that somebody carried up here
s.n('Screens','StaticBody3D',g,transform=T(21.5,0,-13,ry=-52)); h=g+'/Screens'; s.n('Shape','CollisionShape3D',h,transform=T(0,1.6,0),shape=box_shape((5.6,3.2,1.4))); scr=s.r('ShaderMaterial',shader=s.e('Shader','res://levels/screen.gdshader'))
for j,(x_,y_) in enumerate(((-1.85,.85),(0,.85),(1.85,.85),(-.95,2.35),(.95,2.35))): plate(f'Set{j}',(1.75,1.4,1.3),(x_,y_,0),(blk,wht,iron)[j%3],h,ry=(j%3-1)*4); plate(f'Screen{j}',(1.4,1.05,.06),(x_,y_,.66),scr,h,ry=(j%3-1)*4)
dbox('Table',(2.6,.2,2.6),(-18,.95,3),pale); look('TableLeg',cylm(.3,.5,.95,beam,10),T(-18,.5,3),g); look('TableLamp',ballm(.34,lamp,10),T(-18,1.5,3),g)
[dbox(f'Junk{j}',(a_1,a_1*.8,a_1),(x_,0,z_),(pale,wood,mustard)[j%3],ry=j*23) for j,(x_,z_,a_1) in enumerate(((15,-14,1.8),(14.2,-12,1.3),(-14,-13,1.7),(-15.5,-15,1.4),(24,9.5,1.6),(-24.5,10.5,1.9),(-23,12,1.3)))]
# mushrooms that glow, and strings of bulbs
mush=glow((.35,1.5,1.05)); stem_=s.mat((.86,.8,.66),0,.9); ms=[]
for j in range(26):
    sx=rnd.choice((-1,1)); z_=rnd.uniform(-17,17); wv=30.5*(1-(abs(z_)/29)**2.6*.5); ms.append((sx*(wv-rnd.uniform(1.2,2.6)),z_,rnd.uniform(.6,1.8)))
many('Caps',s.r('SphereMesh',material=mush,radius=.7,height=.55,is_hemisphere='true',radial_segments=12,rings=4),[(x_,k_*.95,z_,k_,j*50) for j,(x_,z_,k_) in enumerate(ms)],g,cast_shadow=0); many('Stems',cylm(.16,.24,1.0,stem_,8),[(x_,k_*.48,z_,k_,0) for x_,z_,k_ in ms],g)
bulbs=[]; cords=[]
for j,z_ in enumerate((-12,-4,4,12)):
    pr=None
    for k_ in range(17):
        t=k_/16*2-1; p=(t*24,12.5+4.5*(t*t)-1.5*(j%2),z_+2*sin(t*3)); bulbs.append((p[0],p[1]-.25,p[2],1,0)); 
        if pr: cords.append(rod(pr,p,.07))
        pr=p
many('Bulbs',ballm(.24,lamp,8),bulbs,g,cast_shadow=0); many12('Cords',s.r('BoxMesh',material=blk,size=V(1,1,1)),cords,g,cast_shadow=0)
for j,z_ in enumerate((-13,13)): s.n(f'Glow{j}','OmniLight3D',g,transform=T(0,9.5,z_),light_color='Color(1, 0.72, 0.4, 1)',light_energy=3.0,omni_range=34.0,light_specular=.2)
# ---- whoever lives here
s.nodes.append('[node name="Crowd" type="Node3D" parent="." node_paths=PackedStringArray("road", "race")]\n'+f'script = {s.e("Script","res://people/crowd.gd")}\nroad = NodePath("../Road")\nrace = NodePath("../Race")\n')
WK=[s.e('PackedScene',F+'camper.tscn'),s.e('PackedScene',F+'lumberjack.tscn'),s.e('PackedScene','res://people/inspector.tscn'),s.e('PackedScene','res://people/subject_zero.tscn')]; qp=0; coats=((.95,.75,.2),(.55,.7,.6),(.9,.5,.35),(.7,.72,.45),(.9,.82,.66),(.65,.5,.7))
def person(kind,d,sd,c_=None):
    global qp
    (x,y,z),r=on(d,sd,.16); s.n(f'Person{qp}',None,'Crowd',inst=WK[kind],transform=T(x,y,z,ry=r+(90 if sd>0 else -90)),**({'paint':col(c_)} if c_ else {})); qp+=1
stripes=[]
for ci,(d,kinds) in enumerate(((26,(0,1)),(540,(0,1,0)),(668,(0,0)),(HM-14,(0,1)),(HM+12,(0,0)),(928,(1,1)),(1088,(0,1)),(1236,(0,0)),(1455,(1,1)),(2110,(0,1)),(2150,(0,0)),(2232,(0,1,0)))):
    for i in range(8): (x,y,z),r=on(d,-6.3+i*1.8,.014); stripes.append((x,y,z,1,r,slope(d,3)))
    for i,k_ in enumerate(kinds): person(k_,d+(i-(len(kinds)-1)/2)*1.6,8.7*(-1)**i,coats[(ci*2+i)%6])
for d,sd in((118,8.7),(1200,-8.7),(2085,8.7)): person(2,d,sd)
person(3,702,6); many('Boards',box_mesh((.9,.02,3.6),planks((.86,.76,.56))),stripes,cast_shadow=0)
many('Lanterns',ballm(.26,lamp,8),LP,cast_shadow=0)
tail=G_[G_.index("s.n('Karts','Node3D')"):G_.index("s.save('levels/lab_track.tscn')")]; exec(tail)
s.nodes=[q_.replace('camera = NodePath("../RaceCamera")','track_name = "The Treehouse"\ncamera = NodePath("../RaceCamera")') for q_ in s.nodes]
s.save('treehouse/treehouse_track.tscn'); print('nodes',len(s.nodes))
# ---- people and loose things of its own
A_=G_.index('def cap(n,m,rad,h'); exec(G_[A_:G_.index('hips(); cap(')]); exec(G_[G_.index('def joint(n,a'):G_.index("joint('Torso','Hips',*WAIST)")]); exec(G_[G_.index('def walker(path'):G_.index('def inspector(p,x=0)')])
YP=('yelp1','yelp2','yelp3'); SQ=('squeak1','squeak2','squeak3')
def camper(p,x=0):
    bystander(p,x); kh=s.mat((.6,.52,.3),0,.9); rd=s.mat((.72,.16,.1),0,.9)
    if p=='Head': cylr('Brim',kh,.33,.36,.03,(0,.12,0)); cylr('Crown',kh,.17,.2,.14,(0,.2,0)); cylr('Band',rd,.202,.206,.035,(0,.145,0))
    elif p=='Torso': cylr('Shirt',kh,.215,.224,.34,(0,.04,.01)); cylr('Scarf',rd,.13,.2,.1,(0,.25,0)); bxr('Pack',s.mat((.25,.38,.3),0,.95),(.34,.42,.2),(0,.06,.3)); cylr('Mat',s.mat((.3,.5,.65),0,.9),.08,.08,.44,(0,.32,.3),rz=90)
walker('treehouse/camper.tscn',0,camper,'Color(0.95, 0.75, 0.2, 1)',YP,SQ,'grumble',dict(hit_cost=14.0))
def lumberjack(p,x=0):
    bystander(p,x); fl=s.mat((.7,.13,.1),0,.95); bk=s.mat((.12,.05,.05),0,.95); bd=s.mat((.38,.2,.09),0,1)
    if p=='Head': s.n('Beanie','MeshInstance3D',P,transform=T(0,.06,.01),mesh=s.r('SphereMesh',material=s.mat((.13,.35,.3),0,1),radius=.212,height=.2,is_hemisphere='true',radial_segments=16,rings=5)); cylr('BeanieRim',s.mat((.1,.27,.23),0,1),.215,.218,.06,(0,.08,.01)); ball('Beard',bd,.14,(0,-.11,-.09)); bxr('Tache',bd,(.2,.05,.05),(0,-.045,-.2))
    elif p=='Torso': cylr('Shirt',fl,.215,.224,.36,(0,.04,.01)); [cylr(f'Check{i}',bk,.222,.224,.03,(0,-.07+i*.1,.01)) for i in range(3)]
    elif p=='Arm': cap('Sleeve',fl,.082,.3,T(0,.01,0))
    elif p=='Forearm' and x>0: cylr('Handle',s.mat((.6,.42,.22),0,.8),.02,.02,.7,(0,-.3,-.05)); bxr('Axe',s.mat((.7,.72,.75),.7,.3),(.04,.16,.24),(0,-.6,-.14))
walker('treehouse/lumberjack.tscn',0,lumberjack,'Color(0.8, 0.62, 0.45, 1)',YP,SQ,'grumble',dict(hit_cost=16.0))
s=Scene(); s.n('Acorn','RigidBody3D',None,script=s.e('Script','res://levels/loose_thing.gd'),collision_layer=32,collision_mask=63,mass=4.0); s.nodes[-1]=s.nodes[-1].replace('type="RigidBody3D"]','type="RigidBody3D" groups=["props"]]')
s.n('Mesh','MeshInstance3D',transform='Transform3D(0.7, 0, 0, 0, 0.7, 0, 0, 0, 0.7, 0, 0.56, 0)',mesh=s.e('ArrayMesh','res://treehouse/acorn.res')); s.n('Shape','CollisionShape3D',transform=T(0,.56,0),shape=s.r('SphereShape3D',radius=.52)); sound(s,'Knock','grab',far=40); s.save('treehouse/acorn.tscn')
