# Generates mine/mine_track.tscn. Run from the repo: python3 ../gen_mine.py "$PWD"
# The caves come first: python3 ../minerock.py, then ../bakerock.gd makes mine/rock.scn.
import os,sys,random,pickle
import numpy as np
from math import *
here=os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0,here)
import minerock as mr
from minerock import on,LEN,JF,JT,CROSS
import mineshape as ms
G_=open(here+'/gen.py').read(); exec(G_[G_.index('import os,sys'):G_.index('def steering')])
Z=np.load(here+'/rock.npz'); inrock=mr.sampler(Z['F']); L,K=pickle.load(open(here+'/rock.pkl','rb')); rnd=random.Random(7)
s=Scene(); sc=s.e('Script','res://mine/mine_track.gd'); rs=s.e('Script','res://mine/mine_road.gd'); rc=s.e('Script','res://levels/race.gd'); pd=s.e('Script','res://dummies/player_input.gd'); cc=s.e('Script','res://levels/follow_camera.gd'); dm=s.e('PackedScene','res://dummies/dummy.tscn'); hd=s.e('PackedScene','res://levels/hud.tscn')
bp=s.e('PackedScene','res://levels/boost_pad.tscn'); ks=s.e('Script','res://karts/kart_stats.gd'); lil0=s.e('FontFile','res://menu/fonts/lilita_one.woff2')
G=[s.e('Resource',f'res://karts/stats/{f}.tres') for f in('office_chair','bathtub','shopping_trolley')]
s.n('MineTrack','Node3D',None,script=sc,garage=f'Array[{ks}]([{", ".join(G)}])')
specks=s.e('Texture2D','res://levels/noise.png')
def look_file(name,**k): # looks that dim when the power goes are files, so that every part shares the same one
    k={**({} if name in('lamp','crystal') else {'specks':'ExtResource("2")'}),**k}
    open(f'mine/{name}.tres','w').write('[gd_resource type="ShaderMaterial" load_steps=3 format=3]\n\n[ext_resource type="Shader" path="res://mine/%s.gdshader" id="1"]\n[ext_resource type="Texture2D" path="res://levels/noise.png" id="2"]\n\n[resource]\nshader = ExtResource("1")\n'%k.pop('shader',name)+''.join(f'shader_parameter/{a} = {b}\n' for a,b in k.items())); return s.e('Material',f'res://mine/{name}.tres')
def col(c): return 'Color(%s, 1)'%', '.join(map(str,c))
def glow(c): return s.r('StandardMaterial3D',shading_mode=0,albedo_color=col(c))
spans='PackedVector2Array(%s)'%', '.join(f'{v:g}' for q in mr.TRESTLE for v in q)
road_=look_file('road',lamp_from=6.0,lamp_gap=mr.LAMP_GAP,trestles=spans); kerb_=look_file('kerb',shader='roadside',wood=col((.3,.2,.13)),plank_length=4.0); walk_=look_file('walk',shader='roadside',wood=col((.5,.36,.23)),plank_length=2.0); wall_=look_file('wall',shader='roadside',wood=col((.42,.29,.18)),plank_length=5.0)
beam_=look_file('beam'); lampm=look_file('lamp'); crysm=look_file('crystal')
env=s.r('Environment',background_mode=2,sky=s.r('Sky',sky_material=s.r('ShaderMaterial',shader=s.e('Shader','res://mine/sky.gdshader'),**{'shader_parameter/specks':specks}),radiance_size=1,process_mode=1),ambient_light_source=2,ambient_light_color='Color(0.62, 0.56, 0.62, 1)',ambient_light_energy=0.75,tonemap_mode=2,tonemap_exposure=1.1,tonemap_white=4.0,glow_enabled='true',glow_intensity=0.7,glow_strength=1.0,glow_bloom=0.02,glow_hdr_threshold=1.05,adjustment_enabled='true',adjustment_contrast=1.05,adjustment_saturation=1.12,fog_enabled='true',fog_light_color='Color(0.13, 0.12, 0.19, 1)',fog_density=0.0042,fog_sky_affect=0.0)
s.n('Environment','WorldEnvironment',environment=env)
s.n('Sun','DirectionalLight3D',transform=T(0,60,0,rx=-68,ry=25),light_color='Color(1, 0.86, 0.68, 1)',light_energy=0.75,light_specular=0.2,shadow_enabled='true',shadow_opacity=0.75,directional_shadow_mode=0,directional_shadow_max_distance=70.0)
s.n('Rock',None,inst=s.e('PackedScene','res://mine/rock.scn'))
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
def refs(nodetext,*names): s.nodes[-1]=s.nodes[-1].replace(']\n',' node_paths=PackedStringArray(%s)]\n'%', '.join(f'"{q}"' for q in names),1).rstrip()+'\n'+nodetext+'\n'
def multi(n,mesh,rows,parent='.',**k): # rows: 3x4 matrix, color, own color
    buf=[]
    for M,c,o in rows: buf+=[*np.asarray(M).reshape(-1),*c,*o]
    s.n(n,'MultiMeshInstance3D',parent,multimesh=s.r('MultiMesh',transform_format=1,use_colors='true',use_custom_data='true',instance_count=len(rows),mesh=mesh,buffer='PackedFloat32Array(%s)'%', '.join(f'{v:.4g}' for v in buf)),**k)
def many(n,mesh,places,parent='.',**k):
    buf=[]
    for q in places:
        x,y,z,k_,ry=q[:5]; m=[float(v) for v in T(0,0,0,ry=ry,rx=q[5] if len(q)>5 else 0,rz=q[6] if len(q)>6 else 0)[12:-1].split(',')]
        buf+=[m[0]*k_,m[1]*k_,m[2]*k_,x,m[3]*k_,m[4]*k_,m[5]*k_,y,m[6]*k_,m[7]*k_,m[8]*k_,z]
    s.n(n,'MultiMeshInstance3D',parent,multimesh=s.r('MultiMesh',transform_format=1,instance_count=len(places),mesh=mesh,buffer='PackedFloat32Array(%s)'%', '.join(f'{v:.4g}' for v in buf)),**k)
# --- timber: every beam in the mine, from one point to another
WOOD,DARK,PALE,IRON=(.46,.31,.19,1),(.3,.2,.13,1),(.6,.44,.29,1),(.27,.25,.27,.25); RUST=(.45,.24,.14,.4)
beams=[]
def beam(a,b,w=.5,h=None,c=WOOD,up=(0,1,0)):
    a,b=np.array(a,float),np.array(b,float); z=b-a; l=np.linalg.norm(z); z/=l; x=np.cross(up,z)
    if np.linalg.norm(x)<.01: x=np.cross((1,0,0),z)
    x/=np.linalg.norm(x); y=np.cross(z,x); h=h or w; beams.append((np.stack([x*w,y*h,z*l,(a+b)/2],1),c,max(l,w,h)))
def write_beams():
    mid=np.array([M[:,3] for M,_,_ in beams]); warm,rgb=mr.light_at(mid,L,K); cells={}
    for (M,c,l),w,g,m in zip(beams,warm,rgb,mid): cells.setdefault((int(m[0]//90),int(m[2]//90),l<1.6),[]).append((M,(*np.minimum(g,3),min(w,3)),c))
    unit=box_mesh((1,1,1),beam_); s.n('Timber','Node3D')
    for i,((x,z,small),rows) in enumerate(sorted(cells.items())): multi(f'Beams{i}',unit,rows,'Timber',cast_shadow=0,**({'visibility_range_end':150.0} if small else {}))
    print('beams',len(beams),'in',len(cells))
def hit(p,way,far=60,step=.5):
    p,way=np.array(p,float),np.array(way,float); way/=np.linalg.norm(way); t=np.arange(0,far,step); f=inrock(p+way*t[:,None]); i=np.where(f>0)[0]
    return p+way*(t[i[0]]+.6) if len(i) else None
flat=np.array([on(d)[0] for d in np.arange(0,LEN,3) if not JF<d<JT])
def clear_of_road(a,b,room=11.6): # does a beam between these keep out of the way of karts
    for t in np.linspace(0,1,12):
        p=a+(b-a)*t; y=p[1]-flat[:,1]; h=np.hypot(flat[:,0]-p[0],flat[:,2]-p[2])
        if np.any((h<room)&(y>-.45)&(y<8.5)): return False
    return True
# --- the road
H=ms.handles(); P=ms.P; n=len(P); pts=[]
for i in list(range(n))+[0]: pts+=[*H[i][0],*H[i][1],*P[i]]
cv=s.r('Curve3D',bake_interval=1.0,_data='{\n"points": PackedVector3Array(%s),\n"tilts": PackedFloat32Array(%s)\n}'%(', '.join(f'{x:.5g}' for x in pts),', '.join(['0']*(n+1))),point_count=n+1)
def slope(d,l=4): return atan2(on(d+l/2)[0][1]-on(d-l/2)[0][1],l)*180/pi
def bend(d): return (on(d+15)[1]-on(d-15)[1]+180)%360-180
lefts,rights=[],[]
for q_ in(*mr.MOUTHS1,*mr.MOUTHS2): (lefts if q_[3]<0 else rights).append(q_[2])
gap=lambda c,l: 'Array[Vector2]([%s])'%', '.join(f'Vector2({d-l:g}, {d+l:g})' for d in c)
print('length',LEN,'jump',JF,JT,'openings',lefts,rights)
s.n('Road','Path3D',curve=cv,script=rs,road_material=road_,kerb_material=kerb_,sidewalk_material=walk_,bank_material=s.e('Material','res://mine/rock.tres'),wall_material=wall_,underside_material=kerb_,led_material=glow((1.3,.85,.3)),jump_from=JF,jump_to=JT,ramp_height=0.0,left_openings=gap(lefts,4.6),right_openings=gap(rights,4.6),ground_height=-9.0)
# --- trestles
for a,b in mr.TRESTLE:
    m=max(1,round((min(b,JF-.5)-a)/8.5)); ds=[a+(min(b,JF-.5)-a)*i/m for i in range(m+1)]; last=None
    for d in ds:
        (c,yaw)=on(d); side=on(d,1)[0]-c; r=hypot(c[0],c[2]); caps=[on(d,q,-.86)[0] for q in(-10.4,-6.2,6.2,10.4)]; beam(on(d,-11.4,-.95)[0],on(d,11.4,-.95)[0],.55,.7,DARK)
        if last is not None:
            for q0,q1 in zip(last[1:3],caps[1:3]): beam(q0-(0,.05,0),q1-(0,.05,0),.4,.55,WOOD)
        last=caps; feet=[hit(q+np.array((0,-1.2,0)),(-0.0,-1,0)+side*np.sign(g)*(.10 if abs(g)>8 else .04),30) for q,g in zip(caps,(-10.4,-6.2,6.2,10.4))]
        if all(f_ is not None for f_ in feet) and all(clear_of_road(q-(0,1.5,0),f_) for q,f_ in zip(caps,feet)):
            deep=max(q[1]-f_[1] for q,f_ in zip(caps,feet))
            for q,f_ in zip(caps,feet): beam(q,f_,.5,.5,WOOD)
            for j in range(int(deep//6.5)):
                u=(j+1)*6.5/deep; e=[q+(f_-q)*u for q,f_ in zip(caps,feet)]; beam(e[0],e[3],.3,.4,DARK); u0=j*6.5/deep; e0=[q+(f_-q)*u0 for q,f_ in zip(caps,feet)]; beam(e0[0],e[3],.22,.3,PALE) if j%2 else beam(e0[3],e[0],.22,.3,PALE)
            continue
        if r>45 and r<92: # out of the wall of the shaft
            out=c*(1,0,1)/r; g=1 if np.dot(out,side)>0 else -1; q0,q1,q2=on(d,-10.2*g,-1.1)[0],on(d,-1*g,-1.1)[0],on(d,8*g,-1.1)[0]
            for q,dn in((q0,.95),(q1,1.3),(q2,1.9)):
                f_=hit(q,out-np.array((0,dn,0)),70)
                if f_ is not None and clear_of_road(q-(0,.6,0),f_): beam(q,f_,.45,.5,WOOD)
            f_=hit(on(d,10*g,-.95)[0],out,30)
            if f_ is not None: beam(on(d,10*g,-.95)[0],f_,.5,.6,DARK)
# the pier the road ends on
lip,_=on(JF)
for sx in(-9,9):
    for j in range(5):
        a_=np.array((sx,lip[1]-1.3,-24-j*11.0)); f_=hit(a_,(0,-.32,-1),90)
        if f_ is not None and clear_of_road(a_-(0,.5,0),f_): beam(a_,f_,.6,.7,WOOD)
    beam((sx,lip[1]-1.4,-22.4),(sx,lip[1]-1.4,-80),.6,.8,DARK)
for j in range(6): beam((-9,lip[1]-1.5,-24-j*9),(9,lip[1]-1.5,-24-(j+.5)*9),.3,.35,PALE)
# --- lamps, on timber frames in the tunnels and on posts everywhere else
lamps_=[]
def lamp_at(p,k=1.0): lamps_.append((np.array([[k,0,0,p[0]],[0,k,0,p[1]],[0,0,k,p[2]]]),(1,1,1,1),(1,1,1,1)))
for d,kind,side,_p in L:
    if kind=='frame':
        for g in(-1,1): beam(on(d,g*11.5,-1.2)[0],on(d,g*11.0,8.6)[0],.7,.7,WOOD); beam(on(d,g*10.9,6.4)[0],on(d,g*8.2,8.5)[0],.4,.4,DARK)
        beam(on(d,-12.3,8.9)[0],on(d,12.3,8.9)[0],.8,.8,WOOD)
        for g in(-4.5,4.5): beam(on(d,g,8.5)[0],on(d,g,7.7)[0],.06,.06,IRON); lamp_at(on(d,g,7.4)[0])
    else:
        beam(on(d,side*11.0,-.9)[0],on(d,side*11.0,6.6)[0],.4,.4,WOOD); beam(on(d,side*11.4,6.3)[0],on(d,side*8.3,6.3)[0],.28,.32,DARK); beam(on(d,side*10.9,4.7)[0],on(d,side*9.4,6.2)[0],.2,.2,DARK); beam(on(d,side*8.6,6.2)[0],on(d,side*8.6,5.8)[0],.06,.06,IRON); lamp_at(on(d,side*8.6,5.5)[0])
multi('Lamps',s.r('SphereMesh',material=lampm,radius=.34,height=.78,radial_segments=8,rings=4),lamps_,cast_shadow=0)
# --- crystals
gem=s.r('CylinderMesh',material=crysm,top_radius=.62,bottom_radius=1.0,height=.72,radial_segments=6,rings=1,cap_bottom='false',cap_top='false'); tip=s.r('CylinderMesh',material=crysm,top_radius=0.0,bottom_radius=.62,height=.28,radial_segments=6,rings=1,cap_bottom='false')
rows=[[],[]]
for p,w,h,rad,c in K:
    x=np.cross(w,(.3,.1,1)); x/=np.linalg.norm(x); z=np.cross(x,w)
    for j,at_ in enumerate((.36,.86)): rows[j].append((np.stack([x*rad,w*h,z*rad,p+w*h*at_],1),(*c,1),(j*.5,0,0,1)))
for j,m_ in enumerate((gem,tip)):
    cells={}
    for r_ in rows[j]: cells.setdefault((int(r_[0][0,3]//130),int(r_[0][2,3]//130)),[]).append(r_)
    for i,(k_,v) in enumerate(sorted(cells.items())): multi(f'Crystals{j}_{i}',m_,v,cast_shadow=0)
# --- rails
def rails(pts,name,deck):
    pts=[np.array(p) for p in pts]; along=[0]
    for a,b in zip(pts,pts[1:]): along.append(along[-1]+np.linalg.norm(b-a))
    def at_(d):
        i=min(max(next((j for j in range(1,len(along)) if along[j]>=d),len(along)-1),1),len(along)-1); return pts[i-1]+(pts[i]-pts[i-1])*(d-along[i-1])/(along[i]-along[i-1])
    side=np.cross((0,1,0),pts[-1]-pts[0]); side/=np.linalg.norm(side); s.n(name,'Node3D')
    for i,(a,b) in enumerate(zip(pts,pts[1:])):
        for g in(-.75,.75): beam(a+side*g+(0,.07,0),b+side*g+(0,.07,0),.12,.13,(.5,.47,.46,.2))
    on_road=[(along[i]+3.2,along[i+1]-3.2) for i in range(1,len(pts)-1,2)]
    for j in range(int(along[-1]/1.3)):
        d=j*1.3; p=at_(d)
        if not any(a<d<b for a,b in on_road): beam(p-side*(1.3 if not deck else 2.7)+(0,-.06,0),p+side*(1.3 if not deck else 2.7)+(0,-.06,0),.55,.14,WOOD if j%3 else PALE)
    for i in range(0,len(pts)-1,2):
        a,b=pts[i],pts[i+1]; l=np.linalg.norm(b-a); yaw=atan2(-(b-a)[0],-(b-a)[2])*180/pi; pitch=asin((b-a)[1]/l)*180/pi
        block(f'Deck{i}',(5.4,.5,round(float(l)+1.0,2)),(a+b)/2-(0,.27,0),None,ry=yaw,rx=pitch,parent=name,mesh=False)
    return pts,side,at_,along
R1=rails(mr.RAIL1,'Rails1',True); R2=rails(mr.RAIL2,'Rails2',True)
# level planks where the rails meet the road, wide enough to turn onto
for i,q_ in enumerate((*mr.MOUTHS1,*mr.MOUTHS2)):
    d,g=q_[2],q_[3]; c,yaw=on(d,g*12.2,-.24); block(f'Mouth{i}',(4.4,.5,9.0),c,wall_ if False else s.mat((.4,.28,.18),0,.95),ry=yaw,rx=slope(d),parent='Rails1')
# under the bridge
a,b=mr.RAIL1[2],mr.RAIL1[3]
for g in(-2.3,2.3): beam(a+R1[1]*g-(0,.55,0),b+R1[1]*g-(0,.55,0),.4,.6,DARK); beam(a+R1[1]*g*.8-(0,4.2,0)+(b-a)*.04,b+R1[1]*g*.8-(0,4.2,0)-(b-a)*.04,.35,.45,DARK)
m_=16
for i in range(m_):
    p,q=a+(b-a)*(.02+.96*i/m_),a+(b-a)*(.02+.96*(i+1)/m_)
    for g in(-2.1,2.1): beam(p+R1[1]*g-(0,.6,0),q+R1[1]*g*.9-(0,4.2,0),.25,.3,WOOD) if i%2 else beam(p+R1[1]*g*.9-(0,4.2,0),q+R1[1]*g-(0,.6,0),.25,.3,WOOD)
    beam(p-R1[1]*2.1-(0,4.2,0),p+R1[1]*2.1-(0,4.2,0),.25,.25,DARK)
exec(open(here+'/gen_mine_things.py').read())
write_beams()
tail=G_[G_.index("s.n('Karts','Node3D')"):G_.index("s.save('levels/lab_track.tscn')")]; exec(tail)
s.nodes=[q_.replace('camera = NodePath("../RaceCamera")','track_name = "Crumple Mine"\ncamera = NodePath("../RaceCamera")') for q_ in s.nodes]
s.save('mine/mine_track.tscn'); print('nodes',len(s.nodes),os.path.getsize('mine/mine_track.tscn')); small_scenes()
