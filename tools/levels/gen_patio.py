# Generates patio/patio.tscn and the golfers. Run from the repo: python3 ../gen_patio.py "$PWD"
# The mini golf holes themselves are built by patio/golf_course.gd out of patio/golf_hole.gd.
import os,sys,random,re
from math import *
here=os.path.dirname(os.path.abspath(__file__))
G_=open(here+'/gen.py').read(); exec(G_[G_.index('import os,sys'):G_.index('def steering')])
rn=random.Random(12)
s=Scene(); s.n('Patio','Node3D',None,script=s.e('Script','res://patio/patio.gd'))
specks=s.e('Texture2D','res://levels/noise.png'); lil=s.e('FontFile','res://menu/fonts/lilita_one.woff2')
def shader(f,**k): return s.r('ShaderMaterial',shader=s.e('Shader',f'res://patio/{f}.gdshader'),**{'shader_parameter/specks':specks},**{'shader_parameter/'+a:b for a,b in k.items()})
def glowm(c,e=1.6): return s.r('StandardMaterial3D',shading_mode=0,albedo_color='Color(%s, 1)'%', '.join(f'{x*e:g}' for x in c))
_m={}
def mesh(typ,m,**k):
    key=(typ,m,tuple(sorted(k.items())))
    if key not in _m: _m[key]=s.r(typ,material=m,**k)
    return _m[key]
cnt=[0]
def nm(n): cnt[0]+=1; return f'{n}{cnt[0]}'
def look(n,size,at,m,par='.',ry=0,rx=0,rz=0,cast=True): s.n(nm(n),'MeshInstance3D',par,transform=T(*at,ry=ry,rx=rx,rz=rz),mesh=mesh('BoxMesh',m,size=V(*size)),**({} if cast else {'cast_shadow':0}))
def tube(n,r1,r2,h,at,m,par='.',seg=12,rx=0,rz=0,cast=True): s.n(nm(n),'MeshInstance3D',par,transform=T(*at,rx=rx,rz=rz),mesh=mesh('CylinderMesh',m,top_radius=r1,bottom_radius=r2,height=h,radial_segments=seg,rings=1),**({} if cast else {'cast_shadow':0}))
def blob(n,r,at,m,sc=(1,1,1),par='.',seg=10,cast=True): s.n(nm(n),'MeshInstance3D',par,position=V(*at),scale=V(*sc),mesh=mesh('SphereMesh',m,radius=r,height=r*2,radial_segments=seg,rings=seg//2),**({} if cast else {'cast_shadow':0}))
s.n('Solid','StaticBody3D')
def solid(size,at,rx=0,ry=0,rz=0): s.n(nm('Box'),'CollisionShape3D','Solid',transform=T(*at,rx=rx,ry=ry,rz=rz),shape=s.r('BoxShape3D',size=V(*size)))
def post(r,h,at): s.n(nm('Post'),'CollisionShape3D','Solid',transform=T(at[0],at[1]+h/2,at[2]),shape=s.r('CylinderShape3D',radius=r,height=h))
X0,X1,Z0,Z1=-17.0,25.0,12.0,58.5; PX,PZ,PW,PL=.8,30.3,4.6,7.0; top=16.0
white=s.mat((.82,.79,.7),0,.8); trim=s.mat((.12,.3,.2),0,.6); wood=s.mat((.36,.22,.12),0,.75); roof=s.mat((.2,.19,.23),0,.9); brass=s.mat((.8,.6,.22),.7,.3); stone=s.mat((.46,.42,.38),0,.95); iron=s.mat((.1,.11,.12),.3,.6); dark=s.mat((.04,.04,.05),0,.8)
# ---- the ground, in pieces around the pond
gr=shader('grounds')
def ground(x0,z0,x1,z1): s.n(nm('Ground'),'MeshInstance3D',transform=T((x0+x1)/2,0,(z0+z1)/2),cast_shadow=0,mesh=s.r('PlaneMesh',material=gr,size=f'Vector2({x1-x0:g}, {z1-z0:g})')); solid((x1-x0,1,z1-z0),((x0+x1)/2,-.5,(z0+z1)/2))
ground(X0-1,Z0,X1+1,PZ); ground(X0-1,PZ+PL,X1+1,Z1+1); ground(X0-1,PZ,PX,PZ+PL); ground(PX+PW,PZ,X1+1,PZ+PL)
mud=s.mat((.2,.17,.11),0,.95); DEEP=-.75
solid((PW+1,.5,PL+2),(PX+PW/2,DEEP-.25,PZ+PL/2)); look('Mud',(PW,.05,PL),(PX+PW/2,DEEP,PZ+PL/2),mud,cast=False)
sl=1.7; a_=degrees(atan2(-DEEP,sl)); ln=hypot(sl,DEEP)
for z,q in((PZ+sl/2,1),(PZ+PL-sl/2,-1)): solid((PW,.3,ln),(PX+PW/2,DEEP/2-.15*cos(radians(a_)),z-q*.15*sin(radians(a_))),rx=q*a_); look('Bank',(PW,.05,ln),(PX+PW/2,DEEP/2,z),mud,rx=q*a_,cast=False)
for x in(PX,PX+PW): look('Side',(.06,.8,PL),(x,-.4,PZ+PL/2),mud,cast=False)
s.n('Water','MeshInstance3D',transform=T(PX+PW/2,-.13,PZ+PL/2),cast_shadow=0,mesh=s.r('PlaneMesh',material=shader('pond'),size=f'Vector2({PW}, {PL})'))
rocks=[s.mat(c,0,.95) for c in((.42,.4,.38),(.36,.34,.33),(.5,.46,.41))]
def rim(x,z):
    if 32.7<z<34.9 and(abs(x-PX)<.6 or abs(x-PX-PW)<.6): return
    r=rn.uniform(.2,.36); blob('Rock',r,(x+rn.uniform(-.08,.08),.02,z+rn.uniform(-.08,.08)),rn.choice(rocks),(1,rn.uniform(.5,.75),rn.uniform(.8,1.1)),seg=7)
for i in range(12): rim(PX+PW*i/11,PZ-.08); rim(PX+PW*i/11,PZ+PL+.08)
for i in range(1,17): rim(PX-.08,PZ+PL*i/17); rim(PX+PW+.08,PZ+PL*i/17)
reed=s.mat((.26,.36,.12),0,.9); tail=s.mat((.3,.17,.08),0,.9); pad=s.mat((.14,.38,.14),0,.7); petal=s.mat((.95,.6,.75),0,.7)
for x,z in((1.1,30.9),(1.4,31.2),(1.0,31.4),(5.1,36.5),(4.8,36.9),(5.0,36.0),(1.2,36.8)):
    for k in range(3): dx,dz=rn.uniform(-.15,.15),rn.uniform(-.15,.15); h=rn.uniform(.9,1.4); tube('Reed',.012,.018,h,(x+dx,h/2-.4,z+dz),reed,seg=5,rz=rn.uniform(-8,8)); 
    tube('Tail',.04,.04,.2,(x+dx,h-.38,z+dz),tail,seg=6)
for x,z,r in((2.2,31.5,.3),(2.8,31.9,.22),(4.3,36.2,.32),(3.7,35.9,.2),(1.9,36.0,.27)): tube('Pad',r,r,.02,(x,-.11,z),pad,seg=9,cast=False)
blob('Lily',.1,(2.2,-.05,31.5),petal,(1,.7,1),seg=6); blob('Lily',.1,(4.3,-.05,36.2),petal,(1,.7,1),seg=6)
s.n('Cart',None,inst=s.e('PackedScene','res://karts/bodies/shopping_trolley.tscn'),transform=T(3.9,-.3,31.9,rx=28,ry=40,rz=-22))
# ---- hedges, with a wall behind them that nobody sees
leaf=[s.mat(c,0,.95) for c in((.1,.23,.08),(.12,.27,.09),(.085,.2,.075))]
def hedge(x0,z0,x1,z1,h=1.7,w=1.0):
    l=hypot(x1-x0,z1-z0); n=max(1,round(l/2.1)); along=abs(x1-x0)>abs(z1-z0)
    for i in range(n):
        x,z=x0+(x1-x0)*(i+.5)/n,z0+(z1-z0)*(i+.5)/n; hh=h+rn.uniform(-.06,.06); size=(l/n+.02,hh,w+rn.uniform(-.06,.06)) if along else(w+rn.uniform(-.06,.06),hh,l/n+.02)
        look('Hedge',size,(x,hh/2,z),leaf[i%3])
        for k in range(2): blob('Sprig',.3,(x+rn.uniform(-.8,.8)*(along),hh-.08,z+rn.uniform(-.8,.8)*(not along)),leaf[rn.randrange(3)],(1.2,.5,1.2),seg=6,cast=False)
hedge(X0,Z0+1,X0,Z1); hedge(X1,Z0+1,X1,Z1); hedge(X0,Z1,X1,Z1)
for x,z in((X0,Z1),(X1,Z1)): look('Corner',(1.4,2.1,1.4),(x,1.05,z),leaf[0]); blob('Knob',.62,(x,2.45,z),leaf[1])
W_=X1-X0; L_=Z1-Z0
solid((1,top,L_+4),(X0,top/2,(Z0+Z1)/2)); solid((1,top,L_+4),(X1,top/2,(Z0+Z1)/2)); solid((W_+4,top,1),((X0+X1)/2,top/2,Z1)); solid((W_+4,1,L_+4),((X0+X1)/2,top+.5,(Z0+Z1)/2))
# low hedge along the terrace, with gaps to walk through
for a,b in((X0+.5,-12.5),(-9.5,-2.5),(.8,8.6),(17.6,X1-.5)): hedge(a,18.9,b,18.9,.62,.55); solid((b-a,.62,.55),((a+b)/2,.31,18.9))
# ---- the clubhouse. It casts no shadow, or the lamps inside would be in it. The Shades do, in the sun.
DX0,DX1,DH=9.5,12.5,2.8; H=4.5
# It goes on past the hedge, or the hall with the race doors sticks out behind it.
XE=44.8; WB=XE+1.6-(X0-1.6); XB=(XE+X0)/2
s.n('Club','Node3D')
def wallp(x0,x1,y0,y1): look('Wall',(x1-x0,y1-y0,.3),((x0+x1)/2,(y0+y1)/2,12.15),white,'Club',cast=False)
wallp(X0-1,DX0,0,H); wallp(DX1,XE,0,H); wallp(DX0,DX1,DH,H)
solid((DX0-X0+1,top,.3),((X0-1+DX0)/2,top/2,12.15)); solid((XE-DX1,top,.3),((XE+DX1)/2,top/2,12.15)); solid((DX1-DX0,top-DH,.3),((DX0+DX1)/2,(top+DH)/2,12.15))
for n,x0,x1,y0,y1 in(('West',X0-1,DX0,0,7.4),('East',DX1,XE,0,7.4),('Over',DX0,DX1,DH,7.4)): s.n('Shade'+n,'MeshInstance3D',transform=T((x0+x1)/2,(y0+y1)/2,11.9),visible='false',cast_shadow=3,mesh=s.r('BoxMesh',size=V(x1-x0,y1-y0,.1)))
for i in range(12):
    y=.35+i*.36
    for x0,x1 in(((X0-1,DX0),(DX1,XE)) if y<DH else((X0-1,XE),)): look('Board',(x1-x0,.025,.03),((x0+x1)/2,y,12.31),s.mat((.62,.6,.54),0,.9),'Club',cast=False)
for x0,x1 in((X0-1,DX0),(DX1,XE)): look('Skirt',(x1-x0,.34,.12),((x0+x1)/2,.17,12.34),stone,'Club',cast=False)
# The roof is steep, or the walls of the room would come through it.
look('Roof',(WB,.2,3.5),(XB,6.08,12.66),roof,'Club',rx=74.5,cast=False); look('RoofTop',(WB,.2,2.0),(XB,8.0,11.35),roof,'Club',rx=22,cast=False);
look('Eave',(WB,.24,.22),(XB,4.42,13.05),trim,'Club',cast=False); look('Ridge',(WB,.25,.6),(XB,8.35,10.5),roof,'Club',cast=False)
for i in range(6): look('Batten',(WB,.05,.07),(XB,4.8+i*.54,13.14-i*.15),s.mat((.15,.145,.18),0,.9),'Club',rx=74.5,cast=False)
warm=glowm((1,.62,.26),1.15); pane=s.mat((.72,.7,.62),0,.7)
def window(x,y=1.95,lit=True,boards=False,shut=(1,1)):
    look('Frame',(1.5,1.7,.08),(x,y,12.32),pane,'Club',cast=False); look('Glass',(1.3,1.5,.02),(x,y,12.37),warm if lit else s.mat((.09,.1,.15),.2,.15),'Club',cast=False)
    for q in(-1,1): look('Bar',(.05,1.5,.03),(x+q*.22,y,12.385),pane,'Club',cast=False)
    look('BarAcross',(1.3,.05,.03),(x,y,12.385),pane,'Club',cast=False); look('Sill',(1.7,.08,.22),(x,y-.9,12.4),pane,'Club',cast=False)
    for q,ok in zip((-1,1),shut):
        if ok: look('Shutter',(.5,1.7,.08),(x+q*1.06,y+(0 if ok==1 else -.12),12.33),trim,'Club',rz=0 if ok==1 else 11,cast=False)
    if boards:
        for k,(dy,rz) in enumerate(((-.4,7),(.05,-9),(.5,4))): look('Plank',(1.75,.2,.04),(x,y+dy,12.43),wood,'Club',rz=rz,cast=False)
window(-14.4); window(-10.9,shut=(1,2)); window(-7.4,lit=False,boards=True,shut=(1,0)); window(-3.9); window(-.4); window(15.6); window(19.1,shut=(0,1)); window(22.6); window(28.4); window(32.6,lit=False)
# porch over the door, with the club's own coat of arms
for x in(9.0,13.0): tube('Column',.17,.2,3.4,(x,1.7,14.2),white,'Club',seg=14); look('Foot',(.56,.22,.56),(x,.11,14.2),stone,'Club'); look('Head',(.5,.16,.5),(x,3.42,14.2),white,'Club'); post(.22,3.4,(x,0,14.2))
look('Beam',(4.7,.34,2.3),(11,3.66,13.35),white,'Club',cast=False)
for q in(-1,1): look('Gable',(2.75,.16,2.6),(11+q*1.22,4.4,13.35),roof,'Club',rz=-q*27,cast=False)
s.n('Front','MeshInstance3D','Club',transform=T(11,4.3,14.44),cast_shadow=0,mesh=s.r('PrismMesh',material=white,size=V(4.3,1.1,.1)))
look('Crest',(.62,.62,.05),(11,4.2,14.52),trim,'Club',rz=45,cast=False); tube('Ball',.2,.2,.05,(11,4.2,14.55),s.mat((.95,.93,.88),0,.5),'Club',seg=18,rx=90,cast=False)
for q in(-1,1): look('Club',(.05,.95,.04),(11+q*.02,4.18,14.57),brass,'Club',rz=q*48,cast=False)
look('SignBoard',(4.5,.36,.06),(11,3.66,14.53),trim,'Club',cast=False); s.n('Sign','Label3D','Club',transform=T(11,3.66,14.565),text='"DENTED ACRES COUNTRY CLUB"',font=lil,font_size=64,pixel_size=.0048,modulate='Color(0.95, 0.85, 0.55, 1)',outline_size=0,double_sided='false',visibility_range_end=60.0)
look('Mat',(2.4,.02,1.3),(11,.012,13.1),s.mat((.35,.08,.08),0,.95),cast=False)
for x in(9.25,12.75): look('Bracket',(.06,.06,.2),(x,2.35,12.4),iron,'Club',cast=False); look('Lantern',(.2,.3,.2),(x,2.25,12.55),glowm((1,.7,.32),1.7),'Club',cast=False); look('Cap',(.26,.06,.26),(x,2.43,12.55),iron,'Club',cast=False)
s.n('PorchLight','OmniLight3D',transform=T(11,2.9,13.9),light_color='Color(1, 0.72, 0.42, 1)',light_energy=1.3,light_specular=.2,omni_range=6.5,light_cull_mask=2)
# the scoreboard, which golf.gd writes on
s.n('Board','Node3D',transform=T(5.0,2.2,12.42)); look('Slate',(6.4,2.55,.06),(0,0,0),s.mat((.07,.12,.09),0,.95),'Board',cast=False)
for y in(-1.3,1.3): look('Edge',(6.6,.1,.1),(0,y,.01),wood,'Board',cast=False)
for x in(-3.25,3.25): look('Edge',(.1,2.6,.1),(x,0,.01),wood,'Board',cast=False)
look('Chalk',(6.1,.012,.01),(0,.85,.035),white,'Board',cast=False)
# a gutter that has had enough
tube('Pipe',.05,.05,3.9,(-12.7,2.3,12.42),iron,'Club',seg=7,rz=4,cast=False)
# ---- the terrace
tabm=s.mat((.86,.85,.8),0,.5); cloth=[s.mat(c,0,.9) for c in((.72,.12,.1),(.93,.88,.76),(.14,.4,.3))]
def chair(x,z,ry,down=False):
    n=nm('Chair'); s.n(n,'Node3D',transform=T(x,.24 if down else 0,z,ry=ry,rx=-94 if down else 0))
    look('Seat',(.46,.05,.46),(0,.46,0),tabm,n); look('Back',(.46,.5,.05),(0,.74,.22),tabm,n,rx=8)
    for q in(-1,1):
        for w in(-1,1): look('Leg',(.04,.46,.04),(q*.2,.23,w*.2),tabm,n)
        look('Arm',(.05,.04,.44),(q*.24,.66,.02),tabm,n)
def table(x,z,umb=True,tilt=0):
    n=nm('Table'); s.n(n,'Node3D',transform=T(x,0,z)); tube('Top',.7,.7,.05,(0,.76,0),tabm,n,seg=20); tube('Pole',.045,.045,.76,(0,.38,0),iron,n,seg=8); tube('Foot',.3,.36,.06,(0,.03,0),iron,n,seg=14); post(.68,.78,(x,0,z))
    if umb:
        m=nm('Umbrella'); s.n(m,'Node3D',n,transform=T(0,.78,0,rz=tilt)); u=n+'/'+m; tube('Stick',.025,.025,1.75,(0,.87,0),wood,u,seg=7)
        # eight sails, red and white in turn
        for k in range(8):
            a=k*45; s.n(nm('Sail'),'MeshInstance3D',u,transform=T(.62*sin(radians(a)),1.5,.62*cos(radians(a)),ry=a),mesh=mesh('PrismMesh',cloth[k%2],size=V(1.02,1.3,.03),left_to_right=.5)); s.nodes[-1]=re.sub(r'transform = .*','transform = '+T2(.62*sin(radians(a)),1.52,.62*cos(radians(a)),a),s.nodes[-1])
        blob('Knob',.05,(0,1.77,0),brass,par=u,seg=8)
def T2(x,y,z,a): # lies on its back with the tip towards the middle, sloping down outwards
    r=radians(a); up=(-sin(r)*cos(.38),sin(.38),-cos(r)*cos(.38)); side=(cos(r),0,-sin(r)); n=(side[1]*up[2]-side[2]*up[1],side[2]*up[0]-side[0]*up[2],side[0]*up[1]-side[1]*up[0])
    return 'Transform3D(%s)'%', '.join(f'{v:.5g}' for v in(side[0],up[0],n[0],side[1],up[1],n[1],side[2],up[2],n[2],x,y,z))
for i,(x,z,t) in enumerate(((-13.6,15.8,0),(-7.2,16.4,-7),(-1.4,15.3,0),(20.6,15.6,5))):
    table(x,z,True,t)
    for k in range(3 if i!=1 else 2): a=radians(40+k*120+i*25); chair(x+1.15*sin(a),z+1.15*cos(a),degrees(a))
chair(-6.0,17.4,110,True); chair(3.4,17.2,200)
pot=s.mat((.62,.3,.18),0,.9)
def topiary(x,z,k):
    tube('Pot',.34,.24,.5,(x,.25,z),pot,seg=12); post(.32,.6,(x,0,z)); tube('Stem',.04,.05,.7,(x,.8,z),wood,seg=6)
    if k==0: blob('Bush',.42,(x,1.4,z),leaf[1],seg=12); blob('Bush',.27,(x,1.98,z),leaf[0],seg=10)
    else: tube('Bush',.03,.42,1.3,(x,1.45,z),leaf[1],seg=10)
for x,z,k in((8.2,13.1,0),(13.8,13.1,0),(1.6,13.0,1),(-5.7,13.0,1),(17.4,13.0,1),(-16.0,13.4,0),(24.0,13.4,0)): topiary(x,z,k)
# grill
look('Grill',(1.0,.34,.6),(24.0,.92,16.6),s.mat((.55,.1,.08),.1,.4),ry=-90); tube('Lid',.3,.3,1.0,(24.0,1.09,16.6),s.mat((.55,.1,.08),.1,.4),seg=14,rx=90)
for q in(-1,1):
    for w in(-1,1): look('Leg',(.05,.76,.05),(24.0+w*.24,.38,16.6+q*.42),iron)
solid((.7,1.3,1.1),(24.0,.65,16.6))
# posts with strings of lights
def pole(x,z): tube('LightPole',.045,.06,3.7,(x,1.85,z),wood,seg=8); post(.1,3.7,(x,0,z)); return(x,3.62,z)
P=[pole(x,z) for x,z in((-16.0,18.2),(-8.0,18.2),(0.0,18.2),(7.4,18.2),(14.6,18.2),(24.0,18.2))]; E=[(x,4.2,13.2) for x in(-12,-4,3.5,8.6,13.4,19.5)]
bulbs=[glowm(c,2.0) for c in((1,.68,.3),(1,.74,.4))]
def string(a,b,n):
    prev=None
    for i in range(n+1):
        t=i/n; p=(a[0]+(b[0]-a[0])*t,a[1]+(b[1]-a[1])*t-.55*sin(pi*t),a[2]+(b[2]-a[2])*t)
        if prev:
            d=[p[k]-prev[k] for k in range(3)]; l=hypot(*d); look('Wire',(.012,.012,l+.02),[(p[k]+prev[k])/2 for k in range(3)],dark,ry=degrees(atan2(d[0],d[2])),rx=-degrees(asin(d[1]/l)),cast=False)
        if 0<i<n: blob('Bulb',.055,(p[0],p[1]-.07,p[2]),bulbs[i%2],seg=6,cast=False)
        prev=p
for i in range(6):
    string(E[i],P[i],8)
    if i<5: string(P[i],E[i+1],9)
# rack for the clubs, by the first tee
for x in(14.45,16.25): look('RackPost',(.09,1.15,.09),(x,.57,19.36),wood)
look('RackRail',(1.9,.09,.12),(15.35,1.0,19.3),wood); look('RackFoot',(1.9,.12,.42),(15.35,.2,19.36),trim); look('RackBack',(1.9,.3,.04),(15.35,1.34,19.4),white); s.n('RackSign','Label3D',transform=T(15.35,1.34,19.425),text='"CLUBS"',font=lil,font_size=64,pixel_size=.0032,modulate='Color(0.12, 0.3, 0.2, 1)',outline_size=0,double_sided='false',visibility_range_end=30.0)
for x in(14.6,16.1): look('RackBrace',(.07,.45,.05),(x,1.25,19.37),wood)
solid((1.9,1.2,.3),(15.35,.6,19.32))
# trees, near and far
bark=s.mat((.26,.17,.11),0,.95); crown=[s.mat(c,0,.95) for c in((.14,.27,.09),(.2,.3,.09),(.34,.27,.08),(.11,.22,.09))]
def tree(x,z,k,h=1.0,near=False,y=0):
    tube('Trunk',.13*h,.2*h,2.4*h,(x,y+1.2*h,z),bark,seg=7,cast=near); c=crown[k%4]
    for dx,dy,dz,r in((0,3.0,0,1.25),(.8,2.6,.3,.85),(-.7,2.7,-.4,.9),(.1,3.7,.2,.8)): blob('Leaves',r*h,(x+dx*h,y+dy*h,z+dz*h),c,(1,.85,1),seg=8 if near else 6,cast=near)
    if near: post(.24*h,2.6*h,(x,0,z))
for i,(x,z) in enumerate(((4.4,24.6),(-14.8,39.6),(22.6,37.6),(9.4,40.4),(-4.6,29.0))): tree(x,z,i,1.0 if i%2 else 1.15,True)
hill=[s.mat(c,0,1) for c in((.15,.27,.09),(.18,.3,.1),(.13,.22,.1),(.16,.2,.13))]
FAR=15.5 # everything beyond the hedge at the back
H_=((4,78+FAR,46,5,24,0),(-38,70+FAR,34,6.5,22,1),(48,74+FAR,36,7,24,1),(-6,118+FAR,80,15,30,2),(-74,96+FAR,50,13,40,3),(82,100+FAR,52,14,38,3),(-60,40,30,5,26,0),(70,38,30,5.5,26,0),(-50,10,30,6,24,1),(96,8,30,6,24,1)) # the hall with the race doors gets longer now and then
for x,z,w,h,d,c in H_: s.n(nm('Hill'),'MeshInstance3D',position=V(x,-1.2,z),scale=V(w,h,d),cast_shadow=0,mesh=mesh('SphereMesh',hill[c],radius=1.0,height=1.0,is_hemisphere='true',radial_segments=28,rings=7))
look('Meadow',(56,.2,40),(4,-.5,64+FAR),hill[1],cast=False); look('Meadow',(40,.2,70+FAR),(-38,-.5,30+FAR/2),hill[1],cast=False); look('Meadow',(40,.2,70+FAR),(46,-.5,30+FAR/2),hill[1],cast=False)
def on_hill(x,z):
    y=-.4
    for hx,hz,w,h,d,c in H_:
        q=((x-hx)/w)**2+((z-hz)/d)**2
        if q<1: y=max(y,-1.2+h*sqrt(1-q))
    return y
for i in range(46):
    x,z=rn.uniform(-62,70),rn.uniform(47,100)+FAR
    if rn.random()<.3: x,z=rn.choice((rn.uniform(-55,-21),rn.uniform(29,64))),rn.uniform(14,50+FAR)
    if abs(x-(-9-(z-43)*.38+4))<5 and z>46+FAR: continue # leaves the sun alone
    tree(x,z,rn.randrange(4),rn.uniform(1.1,1.9),False,on_hill(x,z)-.2)
# a real golf course, once
for x,z in((-14,66+FAR),(22,70+FAR)): y=on_hill(x,z); tube('FarPole',.05,.05,3,(x,y+1.4,z),white,seg=5,cast=False); look('FarFlag',(1.1,.7,.03),(x+.55,y+2.5,z),s.mat((.75,.1,.08),0,.8),cast=False)
s.n('Sky','MeshInstance3D',cast_shadow=0,extra_cull_margin=16000.0,mesh=s.r('SphereMesh',material=shader('dusk'),radius=1.0,height=2.0,radial_segments=24,rings=16))
s.n('Golf','Node3D',script=s.e('Script','res://patio/golf.gd'))
s.n('Crickets','AudioStreamPlayer',stream=s.e('AudioStream','res://patio/crickets.wav'),volume_db=-60.0)
s.save('patio/patio.tscn')
# ---- the golfers: the pedestrian in a cap and a pullover, without the brain and the club of his own
P_=open('people/golfer.tscn').read()
for i,(paint,top_,rim_) in enumerate((('0.93, 0.86, 0.7','0.96, 0.93, 0.84','0.1, 0.5, 0.25'),('0.62, 0.7, 0.85','0.95, 0.62, 0.7','0.93, 0.93, 0.9'),('0.8, 0.62, 0.45','0.22, 0.3, 0.55','0.95, 0.75, 0.2'))):
    t=P_.replace('groups=["dummies", "pedestrians"]','groups=["dummies"]')
    for n in('Shaft','Iron'): t,k=re.subn(r'\[node name="%s" type="MeshInstance3D".*?\n\n?(?=\[node)'%n,'',t,flags=re.S); assert k==1,n
    t,k=re.subn(r'\[node name="Brain" type="Node" parent="\."\].*',"",t,flags=re.S); assert k==1
    t=t.replace('[ext_resource type="Script" path="res://people/pedestrian_brain.gd" id="e12"]\n','')
    t,k=re.subn(r'(\[node name="Person".*?paint = Color\()[^)]*',r'\g<1>%s, 1'%paint,t,count=1,flags=re.S); assert k==1
    for old,new in(('0.96, 0.93, 0.84',top_),('0.1, 0.5, 0.25',rim_)): assert 'Color(%s, 1)'%old in t; t=t.replace('Color(%s, 1)'%old,'Color(@%s, 1)'%new)
    open(f'patio/golfer_{i}.tscn','w').write(t.replace('Color(@','Color(').rstrip()+'\n')
