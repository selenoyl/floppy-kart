# Generates training/training.tscn. Run from the repo: python3 ../gen_training.py "$PWD"
import os,sys,random
from math import *
from PIL import ImageFont
here=os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0,here)
G_=open(here+'/gen.py').read(); exec(G_[G_.index('import os,sys'):G_.index('def steering')])
H_=open(here+'/gen_golf.py').read()
s=Scene(); pd=s.e('Script','res://dummies/player_input.gd'); cc=s.e('Script','res://levels/follow_camera.gd'); dm=s.e('PackedScene','res://dummies/dummy.tscn'); kt=s.e('PackedScene','res://karts/kart.tscn')
ks=s.e('Script','res://karts/kart_stats.gd'); lil0=s.e('FontFile','res://menu/fonts/lilita_one.woff2'); specks=s.e('Texture2D','res://levels/noise.png')
G=[s.e('Resource',f'res://karts/stats/{f}.tres') for f in('office_chair','bathtub','shopping_trolley')]
s.n('Training','Node3D',None,script=s.e('Script','res://training/training.gd'),garage=f'Array[{ks}]([{", ".join(G)}])')
def col(c): return 'Color(%s, 1)'%', '.join(map(str,c))
ps=s.e('Shader','res://levels/panels.gdshader')
exec(H_[H_.index('def panels('):H_.index('X0,X1,Z0,Z1=')])
glow=lambda c,k=1.6:s.r('StandardMaterial3D',shading_mode=0,albedo_color='Color(%s, 1)'%', '.join(str(round(q*k,3)) for q in c))
s.n('Environment','WorldEnvironment',environment=s.r('Environment',background_mode=1,background_color='Color(0.5, 0.6, 0.66, 1)',ambient_light_source=2,ambient_light_color='Color(0.8, 0.86, 0.95, 1)',ambient_light_energy=0.5,tonemap_mode=2,tonemap_exposure=1.12,tonemap_white=4.0,glow_enabled='true',glow_intensity=0.7,glow_strength=1.0,glow_bloom=0.02,glow_hdr_threshold=1.05,adjustment_enabled='true',adjustment_contrast=1.05,adjustment_saturation=1.1))
s.n('Lights','DirectionalLight3D',transform=T(0,20,0,rx=-62,ry=24),light_color='Color(1, 0.94, 0.84, 1)',light_energy=1.0,shadow_enabled='true',shadow_blur=1.4,shadow_normal_bias=3.0,shadow_bias=.06,directional_shadow_mode=1,directional_shadow_max_distance=60.0); fill(s,-150,.32,(.86,.92,1))
wall=panels((.78,.82,.8),(4,4),join_width=.04,dirt=.12); low=panels((.16,.46,.52),(4,4),join_width=.04,dirt=.15); floor=panels((.5,.54,.56),(2,2),join_width=.03,dirt=.25); hall=panels((.4,.44,.47),(4,4),join_width=.04,dirt=.3)
dark=s.mat((.07,.08,.1),0,.5); steel=s.mat((.45,.48,.5),.4,.5); yel=s.mat((.98,.76,.1),0,.5); cap=s.mat((.95,.95,.92),0,.4); capd=s.mat((.6,.6,.58),0,.5); foam=s.mat((.2,.45,.75),0,.95); foam2=s.mat((.16,.36,.62),0,.95)
hz=s.r('ShaderMaterial',shader=s.e('Shader','res://levels/hazard.gdshader')); redl=glow((1,.12,.08)); greenl=glow((.2,1,.35)); lamp=glow((1,.97,.9),1.3)
font=ImageFont.truetype(here+'/lilita.ttf',100)
def wide(t,h): return font.getlength(t)/100*h # for letters whose font is h high
FL=-4.0
s.n('Building','Node3D'); B='Building'
def slab(n,x0,x1,y0,y1,z0,z1,m,**k): block(n,(round(x1-x0,3),round(y1-y0,3),round(z1-z0,3)),((x0+x1)/2,(y0+y1)/2,(z0+z1)/2),m,parent=B,**k)
# the corridor for people on foot, then the hall for karts
slab('FloorA',-7,7,-1,0,-50,8,floor); slab('FloorB',-7,7,FL-1,FL,-60,-50,floor); slab('Ledge',-7,7,FL,-1,-50.6,-50,low)
slab('FloorC',-20,20,FL-1,FL,-302,-60,hall)
for sx,n in((-1,'L'),(1,'R')):
    a,b=sorted((sx*7,sx*8)); slab('WallA'+n,a,b,FL-1,8,-60,8,wall); a,b=sorted((sx*6.86,sx*7)); slab('SkirtA'+n,a,b,0,1.1,-50,8,low,solid=False)
    a,b=sorted((sx*20,sx*21)); slab('WallC'+n,a,b,FL-1,9,-302,-60,wall); a,b=sorted((sx*19.8,sx*20))
    for j,(z0,z1,c) in enumerate(((-84,-60,(.16,.46,.52)),(-134,-84,(.88,.42,.14)),(-172,-134,(.2,.36,.72)),(-236,-172,(.24,.55,.28)),(-276,-236,(.62,.24,.5)),(-302,-276,(.9,.66,.12)))): slab(f'Skirt{n}{j}',a,b,FL,FL+2.6,z0,z1,panels(c,(4,4),join_width=.04,dirt=.15),solid=False)
slab('Back',-8,8,-1,8,8,9,wall)
def ceiling(n,x,y,z0,z1,step):
    slab(n,-x,x,y,y+.4,z0,z1,wall,solid=False,cast_shadow=0); z=z1-step/2; i=0
    while z>z0:
        for k,q in enumerate((-x*.5,x*.5)): look(f'{n}Lamp{i}_{k}',box_mesh((.5,.1,step*.5),lamp),T(q,y-.06,z),B,cast_shadow=0)
        z-=step; i+=1
ceiling('CeilA',7,8,-60,8,8); ceiling('CeilC',20,9,-302,-60,16)
# boards: a title and rows of keys with what they do
def board(n,par,at,title,rows,k=1.0,ry=0):
    s.n(n,'Node3D',par,transform=T(*at,ry=ry)); g=par+'/'+n; h=1.15+len(rows)*.78
    widths=[sum(max(.62,wide(c,.4)+.3)+.12 for c in keys)+.2+wide(what,.46) for keys,what in rows]; w=max([wide(title,.8)]+widths)+.9
    look('Frame',box_mesh((round((w+.24)*k,3),round((h+.24)*k,3),.1),yel),T(0,0,0),g); look('Back',box_mesh((round(w*k,3),round(h*k,3),.12),dark),T(0,0,.02),g)
    y=h/2-.62; text('Title',title,T(0,y*k,.1),100,g,'Color(1, 0.8, 0.15, 1)',px=.008*k)
    left=-max(widths+[0])/2
    for i,(keys,what) in enumerate(rows):
        y=h/2-1.5-i*.78; x=left
        for j,c in enumerate(keys):
            q=max(.62,wide(c,.4)+.3); look(f'Key{i}_{j}',box_mesh((round(q*k,3),round(.6*k,3),.1),cap),T((x+q/2)*k,y*k,.1),g); look(f'Side{i}_{j}',box_mesh((round(q*k,3),round(.1*k,3),.1),capd),T((x+q/2)*k,(y-.32)*k,.095),g)
            text(f'Letter{i}_{j}',c,T((x+q/2)*k,(y+.0)*k,.158),50,g,'Color(0.08, 0.09, 0.11, 1)',px=.008*k); x+=q+.12
        x+=.2; ww=wide(what,.46); text(f'What{i}',what,T((x+ww/2)*k,y*k,.1),58,g,'Color(0.95, 0.95, 0.9, 1)',px=.008*k)
s.n('Gates','Node3D'); gs=s.e('Script','res://training/gate.gd')
def gate(i,z,y,half,door,top,title,rows,k,by,hangs=0):
    # a wall across, with a door in it
    dw,dh=door; g=f'Gates/Gate{i}'
    s.n(f'Gate{i}','Node3D','Gates',transform=T(0,y,z),script=gs,rises=float(dh+.1),shut=redl,passed=greenl)
    for sx,n in((-1,'L'),(1,'R')):
        # The wall starts a bit behind the frame, or the two would flicker.
        q=half-dw/2-.1; block('Wall'+n,(q,top-y,.8),(sx*(dw/2+.1+q/2),(top-y)/2,0),wall,parent=g); block('Post'+n,(.5,dh,1.1),(sx*(dw/2+.25),dh/2,0),hz,parent=g,solid=False)
    block('Over',(dw+.2,top-y-dh-.1,.8),(0,(top-y+dh+.1)/2,0),wall,parent=g); block('Beam',(dw+1,.4,1.1),(0,dh+.2,0),hz,parent=g,solid=False)
    s.n('Door','AnimatableBody3D',g,transform=T(0,dh/2,-.1)); s.n('Shape','CollisionShape3D',g+'/Door',shape=box_shape((dw,dh,.3))); look('Mesh',box_mesh((dw+.1,dh,.3),steel),T(0,0,0),g+'/Door')
    for j in range(3): look(f'Rib{j}',box_mesh((dw+.1,.12,.06),yel if j==1 else dark),T(0,(j-1)*dh*.3,.17),g+'/Door')
    s.n('Lamps','Node3D',g); [look('Lamp'+n,ballm(.2*k,redl,10),T(sx*(dw/2+.25),dh+.62,.45),g+'/Lamps') for sx,n in((-1,'L'),(1,'R'))]
    sound(s,'Bell','bell',g,-6,80,14); sound(s,'Slide','whoosh',g,-8,60,10)
    board('Board',g,(0,by,.5+hangs),title,rows,k)
    if hangs: [look('Wire'+n,box_mesh((.1,4,.1),dark),T(sx*4,top-y-2,.4+hangs),g) for sx,n in((-1,'L'),(1,'R'))]
F=(3.2,2.7)
gate(0,-14,0,7,F,8,'GET MOVING',[('WASD','Move'),(['MOUSE'],'Look around'),(['SPACE'],'Jump')],1.28,5.55)
gate(1,-28,0,7,F,8,'PUNCH',[(['LEFT CLICK'],'Jab'),(['HOLD IT'],'Haymaker')],1.6,5.6)
gate(2,-42,0,7,F,8,'GRAB AND THROW',[(['RIGHT CLICK'],'Hold it to pick something up'),(['LEFT CLICK'],'Throw it')],1.35,5.5)
gate(3,-60,FL,7,F,8,'GO LIMP',[(['CTRL'],'Flop down there')],1.9,6.2)
D=(12,5)
gate(4,-84,FL,20,D,9,'DRIVE',[(['E'],'Get in, and out again'),('WS','Gas and brakes'),('AD','Steer')],1.9,9.35)
gate(5,-134,FL,20,D,9,'DRIFT',[(['SPACE'],'Hold it while you turn'),([],'Let go once it sparks')],1.7,9.6,27)
gate(6,-172,FL,20,D,9,'POWERUPS',[(['LEFT CLICK'],'Use it'),(['S','LEFT CLICK'],'Use it backward'),(['Q'],'Drop it')],1.45,9.6,17)
gate(7,-236,FL,20,D,9,'TRICKS',[(['SPACE'],'Press it as you leave the ramp')],1.8,9.9,42)
gate(8,-276,FL,20,D,9,'TAKE THAT KART',[(['E'],'Get out'),(['RIGHT CLICK'],'Hold it to drag them out'),(['E'],'Get in')],1.45,9.6,17)
# 1: a barrier to hop over
s.n('Things','Node3D'); O='Things'
def foamy(n,size,at,m=foam,**k): block(n,size,at,m,parent=O,**k)
for i in range(7): foamy(f'Barrier{i}',(1.96,.75,.8),(-6+i*2,.375,-7),(foam,foam2)[i%2])
cb=s.e('PackedScene','res://levels/cardboard_box.tscn'); cn=s.e('PackedScene','res://levels/cone.tscn'); ic=s.e('PackedScene','res://items/item_crate.tscn'); bp=s.e('PackedScene','res://levels/boost_pad.tscn'); rp=s.e('PackedScene','res://levels/ramp.tscn')
s.n('Props','Node3D'); bx=0
def boxed(x,y,z,ry=0):
    global bx
    s.n(f'Box{bx}',None,'Props',inst=cb,transform=T(x,y,z,ry=ry)); bx+=1
cq=0
def cone(x,z,y=FL):
    global cq
    s.n(f'Cone{cq}',None,'Props',inst=cn,transform=T(x,y+.02,z)); cq+=1
for x,z in((-4.5,-33),(-3.4,-34.2),(4.6,-32.6),(3.6,-36)): boxed(x,.46,z,x*20)
boxed(-4.1,1.38,-33.4,12)
for x in(-1.6,1.8): cone(x,-37,0)
# 4: a mattress to land on
foamy('Mattress',(9,.7,6),(0,FL+.35,-54.2),foam); look('Stripe',box_mesh((9.02,.12,6.02),cap),T(0,FL+.35,-54.2),O)
block('Lip',(14,.06,.5),(0,.03,-49.75),hz,parent=O,solid=False)
# 6: something to drift round
look('Island',cylm(6.5,6.5,.9,foam,32),T(0,FL+.45,-109),O); s.n('IslandBody','StaticBody3D',O,transform=T(0,FL+.45,-109)); s.n('Shape','CollisionShape3D',O+'/IslandBody',shape=s.r('CylinderShape3D',height=.9,radius=6.5)); look('IslandTop',cylm(5.9,5.9,.04,cap,32),T(0,FL+.92,-109),O)
for i in range(6):
    a=i*pi/3+pi/6; text(f'Round{i}','>>>',T(12.5*cos(a),FL+.03,-109-12.5*sin(a),rx=-90,ry=degrees(a)+90),120,O,'Color(1, 0.8, 0.15, 1)',px=.02)
# 7: crates, and something to use them on
s.n('ItemCrates','Node3D'); [s.n(f'Crate{i}',None,'ItemCrates',inst=ic,transform=T(-6+i*4,FL,-144)) for i in range(4)]
for r in range(3):
    for i in range(4-r): boxed(-1.5+i*1.0+r*.5,FL+.46+r*.92,-161,0)
    for i in range(3-r): boxed(9+i*1.0+r*.5,FL+.46+r*.92,-160,0)
# 8: up and over
a=13*pi/180; l=14.0; block('Ramp',(10,1,l),(0,FL+l/2*sin(a)-.5*cos(a),-190-l/2*cos(a)-.5*sin(a)),low,parent=O,rx=13); top_=l*sin(a)
for k_ in range(3): block(f'RampArrow{k_}',(6-k_*1.4,.03,.7),(0,FL+(3+k_*3.4)*sin(a)+.02,-190-(3+k_*3.4)*cos(a)),yel,parent=O,rx=13,solid=False)
slab('RampBack',-5,5,FL,FL+top_-1,-204.0,-203.4,low); s.n('Pad0',None,O,inst=bp,transform=T(0,FL+.01,-181))
for i in range(5): boxed(-4+i*2,FL+.46,-208,i*17)
# 10: the way out, with a wall of boxes in it
for r in range(4):
    for i in range(12): boxed(-6.05+i*1.1,FL+.46+r*.92,-286,0)
for x in(-3.2,3.2): s.n(f'Pad{1 if x<0 else 2}',None,O,inst=bp,transform=T(x,FL+.01,-280.5))
slab('EndL',-20,-8,FL,9,-289,-288,wall); slab('EndR',8,20,FL,9,-289,-288,wall); slab('EndTop',-8,8,FL+6,9,-289,-288,wall); slab('Outside',-20,20,FL,9,-302,-301,glow((1,.97,.88),1.7),cast_shadow=0)
for sx,n in((-1,'L'),(1,'R')): a_,b_=sorted((sx*8,sx*8.6)); slab('EndPost'+n,a_,b_,FL,FL+6.4,-288.2,-287.6,hz,solid=False)
board('Board',O,(0,5.3,-287.8),'YOU\'RE READY',[],2.6)
s.n('Confetti','Node3D')
for i,(x,c) in enumerate(((-9,(1,.3,.25)),(-4,(1,.8,.15)),(4,(.3,.8,.4)),(9,(.3,.6,1)))): puff(s,f'Burst{i}','Confetti',c,40,2.4,.22,9,15,38,(0,-9,0),transform=T(x,FL+.5,-293),one_shot='true',explosiveness=.9)
sound(s,'Finish','finish',flat=True)
# where to come back to, one for each room
s.n('Starts','Node3D')
for i,(y,z) in enumerate(((.1,4),(.1,-16),(.1,-30),(.1,-44),(FL+.1,-64),(FL+.1,-88),(FL+.1,-138),(FL+.1,-176),(FL+.1,-240),(FL+.1,-279))): s.n(f'Start{i}','Marker3D','Starts',transform=T(0,y,z))
s.n('Karts','Node3D')
for i,x in enumerate((-6,0,6)): s.n(f'Kart{i}',None,'Karts',inst=kt,transform=T(x,FL+.7,-74),stats=G[(i+1)%3])
s.n('Learners',None,'Karts',inst=kt,transform=T(9,FL+.7,-256),stats=G[2])
s.n('People','Node3D')
for n,x,y,z,ry,c in(('Sparring',0,.1,-21.5,180,(.95,.45,.2)),('Spare0',-1.5,.1,-39,160,(.4,.75,.95)),('Learner',12,FL+.1,-256,0,(.55,.85,.45))): s.n(n,None,'People',inst=dm,transform=T(x,y,z,ry=ry),paint=col(c))
s.n('Player',None,inst=dm,transform=T(0,.1,4))
s.nodes.append('[node name="PlayerInput" type="Node" parent="Player" node_paths=PackedStringArray("camera")]\n'+f'script = {pd}\ncamera = NodePath("../../FollowCamera")\n')
s.nodes.append('[node name="FollowCamera" type="Camera3D" parent="." node_paths=PackedStringArray("target")]\n'+f'current = true\nfar = 400.0\nscript = {cc}\ntarget = NodePath("../Player")\n')
s.n('HUD',None,inst=s.e('PackedScene','res://levels/hud.tscn')); s.save('training/training.tscn')
