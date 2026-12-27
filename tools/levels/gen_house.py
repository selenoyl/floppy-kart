# Generates everything in house/. Run from the repo: python3 ../gen_house.py "$PWD"
# Needs gen.py, houseshape.py (the road) and housekit.py (the meshes) next to it.
import os,sys,random,bisect
from math import *
here=os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0,here)
G_=open(here+'/gen.py').read(); exec(G_[G_.index('import os,sys'):G_.index('def steering')])
import houseshape as hs
from housekit import Mesh,cross,sub,unit,PLAIN,WOOD,CLOTH,GLOW,KNIT,METAL,shade
from PIL import Image,ImageDraw,ImageFilter
rnd=random.Random(5); U=rnd.uniform
#region The scene, its light and the paint
s=Scene(); sc=s.e('Script','res://house/house_track.gd'); rc=s.e('Script','res://levels/race.gd'); pd=s.e('Script','res://dummies/player_input.gd'); cc=s.e('Script','res://levels/follow_camera.gd'); dm=s.e('PackedScene','res://dummies/dummy.tscn'); hd=s.e('PackedScene','res://levels/hud.tscn')
bp=s.e('PackedScene','res://levels/boost_pad.tscn'); ks=s.e('Script','res://karts/kart_stats.gd')
G=[s.e('Resource',f'res://karts/stats/{f}.tres') for f in('office_chair','bathtub','shopping_trolley')]
s.n('HouseTrack','Node3D',None,script=sc,garage=f'Array[{ks}]([{", ".join(G)}])')
specks=s.e('Texture2D','res://levels/noise.png'); shade_=s.e('Texture2D','res://house/house_shade.png')
def shader(name,lit=True,**k): return s.r('ShaderMaterial',shader=s.e('Shader',f'res://{name}.gdshader'),**{'shader_parameter/specks':specks},**({'shader_parameter/shade':shade_} if lit else {}),**{'shader_parameter/'+a:b for a,b in k.items()})
def col(c): return 'Color(%s, 1)'%', '.join(map(str,c))
def glow(c): return s.r('StandardMaterial3D',shading_mode=0,albedo_color=col(c))
sky=s.r('Sky',sky_material=shader('house/house_sky',False),radiance_size=1,process_mode=1)
env=s.r('Environment',background_mode=2,sky=sky,ambient_light_source=2,ambient_light_color='Color(1, 0.9, 0.8, 1)',ambient_light_energy=0.78,tonemap_mode=2,tonemap_exposure=1.1,tonemap_white=4.0,glow_enabled='true',glow_intensity=0.5,glow_strength=1.0,glow_bloom=0.02,glow_hdr_threshold=1.05,adjustment_enabled='true',adjustment_contrast=1.05,adjustment_saturation=1.12,fog_enabled='true',fog_light_color='Color(0.95, 0.82, 0.66, 1)',fog_density=0.0006,fog_sky_affect=0.0)
s.n('Environment','WorldEnvironment',environment=env)
# Shines along the opposite of TO_SUN in house_light.gdshaderinc.
s.n('Lights','DirectionalLight3D',transform=T(0,20,0,rx=-29.98,ry=-39.38),light_color='Color(1, 0.84, 0.64, 1)',light_energy=1.35,shadow_enabled='true',shadow_blur=1.3,shadow_normal_bias=3.0,shadow_bias=.06,directional_shadow_mode=0,directional_shadow_pancake_size=0.0,directional_shadow_max_distance=90.0); fill(s,150,.34,(.8,.86,1))
paint=shader('house/house_paint'); wallm=shader('house/house_wall'); floorm=shader('house/house_floor'); beam=shader('house/house_beam',False)
AO=Image.new('L',(1024,864),255); ao=ImageDraw.Draw(AO)
def dark(x0,z0,x1,z1,v=120): ao.rectangle([(x0+256)*2,(z0+216)*2,(x1+256)*2,(z1+216)*2],fill=v)
def darkball(x,z,r,v=120): ao.ellipse([(x-r+256)*2,(z-r+216)*2,(x+r+256)*2,(z+r+216)*2],fill=v)
_bs={}
def box_shape(size):
    size=tuple(round(v,3) for v in size)
    if size not in _bs: _bs[size]=s.r('BoxShape3D',size=V(*size))
    return _bs[size]
def cyl_shape(r,h):
    if (r,h) not in _bs: _bs[r,h]=s.r('CylinderShape3D',radius=float(r),height=float(h))
    return _bs[r,h]
def look(n,mesh,tr,parent,**k): s.n(n,'MeshInstance3D',parent,transform=tr,mesh=mesh,**k)
names={}
def fresh(n): names[n]=names.get(n,0)+1; return n if names[n]==1 else f'{n}{names[n]}'
# Something that stands somewhere. Solids are (size, at[, turn]) or (radius, height, at).
def thing(n,m,at=(0,0,0),solids=(),ry=0,parent='.',mat=None,shade_=True,**k):
    n=fresh(n); s.n(n,'StaticBody3D' if solids else 'Node3D',parent,transform=T(*at,ry=ry)); q=n if parent=='.' else parent+'/'+n
    if m: s.n('Mesh','MeshInstance3D',q,mesh=m.resource(s,mat or paint) if isinstance(m,Mesh) else m,**k)
    for i,o in enumerate(solids):
        if isinstance(o[0],tuple): size,p=o[:2]; t=o[2] if len(o)>2 else {}; s.n(f'Shape{i}','CollisionShape3D',q,transform=T(*p,**t),shape=box_shape(size)); ext=(size[0]/2,size[2]/2)
        else: r_,h_,p=o; s.n(f'Shape{i}','CollisionShape3D',q,transform=T(*p),shape=cyl_shape(r_,h_)); ext=(r_,r_)
        if shade_ and at[1]<1 and p[1]<12:
            a=ry*pi/180; c=(at[0]+p[0]*cos(a)+p[2]*sin(a),at[2]-p[0]*sin(a)+p[2]*cos(a)); ex=abs(ext[0]*cos(a))+abs(ext[1]*sin(a)); ez=abs(ext[0]*sin(a))+abs(ext[1]*cos(a))
            (darkball(*c,ext[0]*1.1) if not isinstance(o[0],tuple) else dark(c[0]-ex-1.5,c[1]-ez-1.5,c[0]+ex+1.5,c[1]+ez+1.5))
    return q
def many(n,mesh,places,parent='.',**k): # places: (x,y,z,scale,ry[,rx,rz])
    buf=[]
    for q in places:
        x,y,z,k_,ry=q[:5]; m=[float(v) for v in T(0,0,0,ry=ry,rx=q[5] if len(q)>5 else 0,rz=q[6] if len(q)>6 else 0)[12:-1].split(',')]
        buf+=[m[0]*k_,m[1]*k_,m[2]*k_,x,m[3]*k_,m[4]*k_,m[5]*k_,y,m[6]*k_,m[7]*k_,m[8]*k_,z]
    s.n(n,'MultiMeshInstance3D',parent,multimesh=s.r('MultiMesh',transform_format=1,instance_count=len(places),mesh=mesh,buffer='PackedFloat32Array(%s)'%', '.join(f'{v:.4g}' for v in buf)),**k)
def refs(nodetext,*names_): s.nodes[-1]=s.nodes[-1].replace(']\n',' node_paths=PackedStringArray(%s)]\n'%', '.join(f'"{q}"' for q in names_),1).rstrip()+'\n'+nodetext+'\n'
OAK=(.62,.4,.22); PINE=(.8,.6,.36); WALNUT=(.36,.2,.12); WHITE=(.9,.88,.82); CREAM=(.93,.86,.7); BLACK=(.07,.07,.08); STEEL=(.72,.74,.76); BRASS=(.8,.6,.25); RED=(.74,.16,.12); BLUE=(.15,.36,.62); GREEN=(.22,.5,.27); YELLOW=(.95,.74,.2); ORANGE=(.9,.45,.12); TEAL=(.12,.48,.5); PINK=(.9,.55,.6); PURPLE=(.45,.26,.55)
BRIGHT=(RED,BLUE,GREEN,YELLOW,ORANGE,TEAL,PURPLE,PINK)
#endregion
#region The road
S=hs.S; acc=[0.]
for i in range(1,len(S)+1): acc.append(acc[-1]+dist(S[i-1],S[i%len(S)]))
LEN=acc[-1]
def far(d): i=min(bisect.bisect_right(hs.A,d)-1,len(S)-1); return acc[i]+(d-hs.A[i])*(acc[i+1]-acc[i])/(hs.A[i+1]-hs.A[i]) # from metres on the map to metres along
K={k:far(v) for k,v in hs.K.items()}
def on(d,side,up=0):
    d%=LEN; i=min(bisect.bisect_right(acc,d)-1,len(S)-1); a,b=S[i],S[(i+1)%len(S)]; f=(d-acc[i])/(acc[i+1]-acc[i]); p=[a[k]+(b[k]-a[k])*f for k in range(3)]
    dx,dz=b[0]-a[0],b[2]-a[2]; h=hypot(dx,dz); return (p[0]-dz/h*side,p[1]+up,p[2]+dx/h*side),atan2(-dx,-dz)*180/pi
def slope(d,l=4): return atan2(on(d+l/2,0)[0][1]-on(d-l/2,0)[0][1],l)*180/pi
def bend(d): return (on(d+15,0)[1]-on(d-15,0)[1]+180)%360-180
stops=sorted({*[LEN*i/round(LEN/8) for i in range(round(LEN/8))],K['lip'],K['land']}); stops=[d for d in stops if d in (K['lip'],K['land']) or min(abs(d-K['lip']),abs(d-K['land']))>4]
pts=[]
def tangent(d,l=.6): a,b=on(d-l,0)[0],on(d+l,0)[0]; n=dist(a,b); return [(b[j]-a[j])/n for j in range(3)]
for i,d in enumerate(stops+[LEN]):
    p=on(d if d<LEN else 0,0)[0]; t=tangent(d); back=(d-(stops[i-1] if i else stops[-1]-LEN))/3; out=((stops+[LEN,LEN+8])[i+1]-d)/3
    pts+=[*[-v*back for v in t],*[v*out for v in t],*p]
cv=s.r('Curve3D',bake_interval=1.0,_data='{\n"points": PackedVector3Array(%s),\n"tilts": PackedFloat32Array(%s)\n}'%(', '.join(f'{x:.5g}' for x in pts),', '.join(['0']*(len(stops)+1))),point_count=len(stops)+1)
JF,JT=K['lip'],K['land']; rise1=K['climb1']+18; low1=K['floor2']-14; rise2=K['climb2']+18
FLOOR_,BOOKS,SILL_,STONE,CARD,SHELF_,DARK_,RAILS,BOARD=range(9)
zones=[(K['climb1'],FLOOR_),(K['sill']-6,BOOKS),(K['hole'],SILL_),(K['bridge1'],STONE),(K['bridge2'],BOARD),(K['down1'],STONE),(K['floor2'],CARD),(K['climb2'],FLOOR_),(K['shelf']-8,BOOKS),(K['lip']+30,SHELF_),(K['down2']+2,DARK_),(K['floor3'],RAILS),(LEN+9,FLOOR_)]
def roadm(part): return s.r('ShaderMaterial',shader=s.e('Shader','res://house/house_road.gdshader'),**{'shader_parameter/specks':specks,'shader_parameter/shade':shade_,'shader_parameter/ends':'PackedFloat32Array(%s)'%', '.join(f'{z[0]:.1f}' for z in zones),'shader_parameter/kinds':'PackedInt32Array(%s)'%', '.join(str(z[1]) for z in zones),'shader_parameter/count':len(zones),'shader_parameter/part':part})
v2=lambda L:'Array[Vector2]([%s])'%', '.join(f'Vector2({a:.1f}, {b:.1f})' for a,b in L)
s.n('Road','Path3D',curve=cv,script=s.e('Script','res://house/house_road.gd'),road_material=roadm(0),kerb_material=roadm(2),sidewalk_material=roadm(1),bank_material=floorm,wall_material=shader('house/house_ruler'),underside_material=s.mat((.55,.38,.22),0,.8),led_material=glow((1.3,.9,.4)),pile_material=paint,kerb_height=.06,wall_height=1.0,ground_height=0.0,jump_from=JF,jump_to=JT,ramp_height=0.0,
    openings=v2([(-1,K['climb1']-4),(low1+10,K['climb2']-4),(K['floor3']+4,LEN+1)]),
    left_openings=v2([(K['shelf']+4,K['lip']-24)]),right_openings=v2([(K['hole']+16,K['bridge1']),(K['bridge2'],K['bridge2']+40)]),
    piles='Array[Vector3]([%s])'%', '.join(f'Vector3({a:.1f}, {b:.1f}, {k})' for a,b,k in((K['climb1'],K['sill']-6,0),(K['down1']+8,K['floor2'],1),(K['climb2'],K['shelf']-12,0),(K['down2']+6,K['floor3'],2))))
print('length',round(LEN),{k:round(v) for k,v in K.items()})
#endregion
#region Walls, windows and doors
H=85.; W0,W1,N0,N1=-255,255,-215,215
s.n('House','Node3D'); shell=Mesh(); walls=[]
def wall(axis,at,thick,a,b,holes,both=True): # along x at z=at, or along z at x=at. Holes are (from, to, bottom, top)
    def put(u0,u1,y0,y1,solid=True):
        if u1-u0<.01 or y1-y0<.01: return
        size,p=((u1-u0,y1-y0,thick),((u0+u1)/2,(y0+y1)/2,at)) if axis=='x' else ((thick,y1-y0,u1-u0),(at,(y0+y1)/2,(u0+u1)/2)); shell.box(size,p,(1,1,1)); walls.append((size,p))
    u=a
    for f,t,y0,y1 in sorted(holes): put(u,f,0,H); put(f,t,0,y0); put(f,t,y1,H); u=t
    put(u,b,0,H)
wins={'S':[(-205,-135,37,76),(-95,-25,37,76),(70,150,47,76)],'W':[(92,168,37,76),(-150,-72,42,76)],'N':[(84,146,42,74)]}
wall('x',N1+2,4,W0-4,W1+4,wins['S']); wall('x',N0-2,4,W0-4,W1+4,wins['N']); wall('z',W0-2,4,N0,N1,wins['W']); wall('z',W1+2,4,N0,N1,[])
wall('x',6,6,W0,W1,[(-36.6,-13.4,0,70),(222.5,253.5,0,70)]); wall('z',20,6,9,N1,[(185,213.6,29.5,52)]); wall('z',48,6,N0,3,[(-129.5,-98.5,0,70)])
shell.box((W1-W0,2,N1-N0),(0,H+1,0),(1,1,1)); walls.append(((W1-W0,2,N1-N0),(0,H+1,0)))
thing('Walls',shell,solids=walls,parent='House',mat=wallm,shade_=False,cast_shadow=0)
for (a,b,y0,y1) in wins['S']: thing('Pane',None,((a+b)/2,(y0+y1)/2,N1+1.5),[((b-a,y1-y0,1),(0,0,0))],parent='House')
for (a,b,y0,y1) in wins['W']: thing('Pane',None,(W0-1.5,(y0+y1)/2,(a+b)/2),[((1,y1-y0,b-a),(0,0,0))],parent='House')
thing('Pane',None,(115,58,N0-1.5),[((62,32,1),(0,0,0))],parent='House')
thing('Floor',s.r('PlaneMesh',material=floorm,size='Vector2(510, 430)'),(0,0,0),[((520,2,440),(0,-1,0))],parent='House',shade_=False,cast_shadow=0)
for r_ in((W0,N0,W1,N0+3),(W0,N1-3,W1,N1),(W0,N0,W0+3,N1),(W1-3,N0,W1,N1),(W0,1,W1,11),(15,9,25,N1),(43,N0,53,3)): dark(*r_,170)
# frames, bars and curtains
trim=Mesh()
def window(w,h,cx=2,cy=3): # in the middle of the opening, seen from +z
    for x in(-w/2,w/2): trim.box((3.4,h+7,2.2),(x+copysign(1.6,x),0,.7),WHITE,.35)
    for y in(-h/2,h/2): trim.box((w,3.4,2.2),(0,y+copysign(1.6,y),.7),WHITE,.35)
    for i in range(1,cx): trim.box((1.4,h,1.4),(-w/2+w*i/cx,0,-1.2),WHITE,.35)
    for i in range(1,cy): trim.box((w,1.4,1.2),(0,-h/2+h*i/cy,-1.2),WHITE,.35)
def curtain(x,w,h,c,top=0): # a gathered cloth hanging down from the top
    f=lambda u,v:(x+(u-.5)*w*(1-.35*sin(pi*min(v*1.15,1))*.6),-h*v,1.4*sin(u*pi*2*max(2,round(w/3.4)))*(.55+.45*v))
    trim.sheet(f,round(w*2),7,lambda u,v:shade(c,.86+.2*sin(u*pi*2*max(2,round(w/3.4)))))
def dressed(at,ry,w,h,c,drop):
    with trim.push(at,ry=ry):
        window(w,h)
        with trim.push((0,h/2+5,5)): trim.tube([(-w/2-12,0,0),(w/2+12,0,0)],.55,BRASS,.3,METAL); [trim.ball(1.3,(x,0,0),BRASS,.3,METAL,10) for x in(-w/2-12,w/2+12)]; [curtain(x,13,drop,c) for x in(-w/2-4,w/2+4)]
for a,b,y0,y1 in wins['S'][:2]: dressed(((a+b)/2,(y0+y1)/2,N1),180,b-a,y1-y0,(.72,.34,.2),y1+5-31.2)
a,b,y0,y1=wins['S'][2]; dressed(((a+b)/2,(y0+y1)/2,N1),180,b-a,y1-y0,(.85,.8,.62),13)
a,b,y0,y1=wins['W'][0]; dressed((W0,(y0+y1)/2,(a+b)/2),90,b-a,y1-y0,(.72,.34,.2),y1+5-32)
a,b,y0,y1=wins['W'][1]; dressed((W0,(y0+y1)/2,(a+b)/2),90,b-a,y1-y0,(.86,.62,.28),y1+5-40)
with trim.push((115,58,N0)): window(62,32,3,2)
def doorframe(at,ry,w,h):
    with trim.push(at,ry=ry):
        for e in(-1,1):
            for x in(-1,1): trim.box((5,h+2.5,1.2),(x*(w/2+2.5),h/2+1.25,e*3.5),WHITE,.35); trim.box((.5,h,7),(x*(w/2+.1),h/2,0),WHITE,.35)
            trim.box((w+12,5,1.6),(0,h+2.5,e*3.6),WHITE,.35); trim.box((w,.5,7),(0,h-.1,0),WHITE,.35)
doorframe((-25,0,6),0,23.2,70); doorframe((238,0,6),0,31,70); doorframe((48,0,-114),90,31,70)
thing('Frames',trim,parent='House',cast_shadow=0)
def door(at,ry,w,c,flip=1):
    m=Mesh(); m.box((w,69,1.5),(flip*w/2,34.8,0),c,.4,r=.3)
    for y,h_ in((17,24),(48,28)):
        for x in(.28,.72): [m.box((w*.34,h_,.5),(flip*w*x,y,e*.72),shade(c,.88),.4) for e in(-1,1)]
    for e in(-1,1): m.cyl(1.1,1.1,.4,(flip*w*.92,33,e*.9),BRASS,.3,METAL,rx=90); m.ball(1.25,(flip*w*.92,33,e*2.4),BRASS,.25,METAL,12)
    thing('Door',m,at,[((w,69,1.5),(flip*w/2,34.8,0))],ry,'House')
door((-12.6,0,1.2),12,23,WHITE); door((221.5,0,2),92,30,WHITE,1); door((53,0,-131),86,30,WHITE)
# the hole in the wall between the living room and the kitchen: plaster broken off, slats showing
hole=Mesh(); hr=random.Random(3); N=30
rim=[]
for i in range(N):
    a=2*pi*i/N; k_=hr.uniform(.9,1.02)*(abs(cos(a))**5+abs(sin(a))**5)**-.2; rim.append((199.4+13.4*k_*cos(a),max(40.9+10.9*k_*sin(a),30.4)))
def boundary(z,y): dz,dy=z-199.4,y-40.75; k_=min(14.3/max(abs(dz),1e-6),11.25/max(abs(dy),1e-6)); return 199.4+dz*k_,40.75+dy*k_
for sx,nx in((16.9,-1),(23.1,1)):
    V_=[];N_=[];T_=[]
    for z,y in rim: b_=boundary(z,y); V_+=[(sx,y,z),(sx,b_[1],b_[0])]; N_+=[(nx,0,0)]*2
    for i in range(N):
        p,q=2*i,2*((i+1)%N); T_+=[(p,q,q+1),(p,q+1,p+1)]; a_,b_=V_[p+1] if p+1<len(V_) else V_[1],V_[q+1]
        if abs(a_[1]-b_[1])>.01 and abs(a_[2]-b_[2])>.01: # round a corner
            V_.append((sx,40.75+copysign(11.25,(a_[1]+b_[1])/2-40.75),199.4+copysign(14.3,(a_[2]+b_[2])/2-199.4))); N_.append((nx,0,0)); T_.append((p+1,q+1,len(V_)-1))
    hole.put(V_,N_,T_,(.86,.8,.68),.9)
V_=[];N_=[];T_=[];C_=[]
for sx in(16.9,18.4,21.6,23.1):
    for z,y in rim: V_.append((sx,y,z)); N_.append((0,(41-y)/11,(199.4-z)/13)); C_.append((.8,.74,.62) if sx in(16.9,23.1) else (.6,.52,.42))
for r_ in range(3):
    for i in range(N): p,q=r_*N+i,r_*N+(i+1)%N; T_+=[(p,q,q+N),(p,q+N,p+N)]
hole.put(V_,N_,T_,C_,.95)
for z,y0,y1,t in((186.6,31,38,7),(212,42,51,-9),(207,46.5,51.8,4),(191,47,51.8,-6)): hole.box((1.4,y1-y0,1.8),(20,(y0+y1)/2,z),PINE,.8,WOOD,rx=t)
for i in range(26): hole.box((U(.4,1.6),U(.3,.9),U(.4,1.6)),(U(12,27),31.2,(188.4 if i%2 else 211.6)+U(-.6,.6)),(.84,.78,.66),.95,ry=U(0,90))
thing('MouseHole',hole,parent='House',solids=[((6,22,1.4),(20,41,185.6)),((6,3,28),(20,52.4,199.4))])
# light coming in
for q,(axis,(a,b,y0,y1)) in enumerate([('S',w) for w in wins['S']]+[('W',w) for w in wins['W']]):
    m=Mesh()
    for i in range(2):
        u0,u1=a+(b-a)*(i+.04)/2,a+(b-a)*(i+.96)/2; L_=y1/.5*1.02
        c4=[((u,y,N1-3) if axis=='S' else (W0+3,y,u)) for u,y in((u0,y0),(u1,y0),(u1,y1),(u0,y1))]; far_=[tuple(c[k]-L_*(-.55,.5,.67)[k] for k in range(3)) for c in c4]
        for j in range(4):
            p0,p1,q0,q1=c4[j],c4[(j+1)%4],far_[j],far_[(j+1)%4]; steps=6; B=[];Q=[]
            for k_ in range(steps+1): f=k_/steps; B+=[tuple(p0[t]+(q0[t]-p0[t])*f for t in range(3)),tuple(p1[t]+(q1[t]-p1[t])*f for t in range(3))]
            nn=unit(cross(sub(p1,p0),sub(q0,p0)))
            for k_ in range(steps):
                b_=len(m.v); m.put(B[k_*2:k_*2+4],[nn]*4,[(0,1,3),(0,3,2)],(1,1,1)); m.u[b_:]=[(k_/steps,0),(k_/steps,0),((k_+1)/steps,0),((k_+1)/steps,0)]
    s.n(f'Beam{q}','MeshInstance3D','House',mesh=m.resource(s,beam),cast_shadow=0)
#endregion
exec(open(here+'/house_things.py').read())
exec(open(here+'/house_race.py').read())
