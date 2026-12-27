#region Things there are more than one of
def books(m,x0,x1,y,z,depth,r,most=9.,least=5.5,face=1): # a row standing on a shelf
    x=x0
    while x<x1-.6:
        w=min(r.uniform(.7,1.9),x1-x); h=r.uniform(least,most); c=shade(r.choice(BRIGHT+(CREAM,WALNUT)),r.uniform(.6,.95)); m.box((w*.94,h,depth),(x+w/2,y+h/2,z),c,.75,CLOTH); m.box((w*.96,h*.07,depth*1.01),(x+w/2,y+h*.8,z),shade(BRASS,.9),.5); x+=w
def pile(m,at,n,r,w=(13,18),d=(9,12),t=(1.0,2.2)): # books lying on each other
    y=at[1]
    for i in range(n):
        h=r.uniform(*t); a,b=r.uniform(*w),r.uniform(*d); c=shade(r.choice(BRIGHT+(WALNUT,)),r.uniform(.55,.95))
        with m.push((at[0]+r.uniform(-.6,.6),y+h/2,at[2]+r.uniform(-.6,.6)),ry=r.uniform(-14,14)): m.box((a-.5,h*.8,b-.4),(.2,0,0),CREAM,.95); [m.box((a,h*.12,b),(0,e*h*.44,0),c,.7,CLOTH) for e in(-1,1)]; m.box((.3,h,b),(-a/2,0,0),c,.7,CLOTH)
        y+=h
    return y-at[1]
def lamp(m,at,h,c,shade_c,r=6.):
    m.lathe([(0,0),(r*.6,0),(r*.6,.8),(r*.2,1.6),(r*.38,h*.25),(r*.42,h*.38),(r*.12,h*.55),(r*.1,h*.7),(0,h*.7)],at,c,.25); m.lathe([(r*.62,h),(r,h*.62)],at,shade_c,.9,GLOW,24); m.lathe([(r*.98,h*.62),(r*.6,h)],at,shade(shade_c,1.1),.9,GLOW,24)
def mug(m,at,c,k=1.,ry=0):
    with m.push(at,ry=ry,k=k): m.lathe([(0,0),(1.4,0),(1.55,.3),(1.6,3.4),(1.4,3.4),(1.3,.5),(0,.5)],(0,0,0),c,.25,PLAIN,20); m.lathe([(0,2.9),(1.4,2.9)],(0,0,0),(.24,.13,.07),.15,PLAIN,20); m.tube([(1.55+1.2*sin(pi*i/8),2.9-2.1*i/8,0) for i in range(9)],.22,c,.25,PLAIN,8)
def sock(m,at,c,band,ry=0,rz=0,k=1.,rx=0): # lying on its side
    with m.push(at,ry=ry,rz=rz,rx=rx,k=k):
        P=[(0,0,-7),(0,0,-3),(0,0,0),(.3,0,2.4),(1.8,0,4),(4,0,4.4),(6.2,0,4.3),(7.2,0,4.2)]; m.tube(P,[1.5,1.45,1.45,1.6,1.7,1.5,1.4,.7],[band,c,c,c,band,c,c,band],.95,KNIT,10); m.tube([(0,0,-7.4),(0,0,-6)],1.62,band,.95,KNIT,10)
def shoe(m,c,sole,k=1.): # a trainer, toe towards -z
    with m.push(k=k):
        m.box((4.2,1.1,11.5),(0,.55,0),sole,.8,r=1.0); m.box((3.8,2.2,10.6),(0,1.9,0),c,.8,CLOTH,r=1.2,k=3); m.box((3.7,3.6,5.4),(0,3.8,2.5),c,.8,CLOTH,r=1.4,k=3); m.box((3.9,.9,2.6),(0,1.5,-4.6),sole,.8,r=.5)
        m.cyl(1.35,1.3,.6,(0,5.5,2.8),(.12,.1,.1),.95); m.box((1.7,.5,4.4),(0,3.9,-1.6),shade(c,.7),.9,CLOTH,rx=24); [m.tube([(-1.1,3.0+j*.55,-3+j*.95),(1.1,3.2+j*.55,-2.6+j*.95)],.16,WHITE,.9,PLAIN,5) for j in range(4)]
def boot(m,c,k=1.):
    with m.push(k=k): m.box((4.4,1,11),(0,.5,0),shade(c,.4),.8,r=.4); m.box((4,3,10.4),(0,2.2,0),c,.35,r=1.4,k=3); m.lathe([(1.9,2),(2.0,9),(2.4,13.5),(2.1,13.5),(1.8,6),(0,5)],(0,0,2.6),c,.35,PLAIN,16); m.ring(2.4,.25,(0,13.5,2.6),shade(c,.6),.4,PLAIN,16,6)
def chair(m,c,seat=15.5,back=34,w=14.5):
    for x in(-1,1):
        for z in(-1,1): m.box((1.4,seat if z<0 else back,1.4),(x*(w/2-.8),(seat if z<0 else back)/2,z*(w/2-.8)),c,.5,WOOD)
        m.box((.9,1,w-2),(x*(w/2-.8),6,0),c,.5,WOOD)
    m.box((w,1.3,w),(0,seat,0),c,.45,WOOD,r=.4)
    for y in(21,26,31): m.box((w-1.6,2.4,.7),(0,y,w/2-.8),c,.5,WOOD,r=.2)
def chair_solids(w=14.5): return [((w,1.6,w),(0,15.5,0)),((w,20,1.4),(0,25,w/2-.8))]+[((1.6,15,1.6),(x*(w/2-.8),7.5,z*(w/2-.8))) for x in(-1,1) for z in(-1,1)]
def plant(m,at,r,h,leaves,rr,pot=(.72,.4,.25)):
    with m.push(at):
        m.lathe([(0,0),(r*.7,0),(r,h),(r*1.1,h),(r*1.1,h*1.12),(r*.92,h*1.12),(r*.9,h*.9),(0,h*.9)],(0,0,0),pot,.8,PLAIN,24); m.cyl(r*.9,r*.9,.2,(0,h*.92,0),(.16,.1,.06),1.)
        for i in range(leaves):
            a=2*pi*i/leaves*2.4+rr.uniform(-.3,.3); out=rr.uniform(.6,1.5)*r*1.7; up=rr.uniform(1.1,3.1)*h; w=rr.uniform(.35,.6)*r; c=shade((.2,.42,.16),rr.uniform(.7,1.25))
            def f(u,v,a=a,out=out,up=up,w=w): d=out*u; y=h+up*sin(u*2.2)*.8; q=(v-.5)*w*2*sin(pi*min(u*1.05+.02,1))**.7; return (d*cos(a)-q*sin(a),y-abs(v-.5)*w*.5,d*sin(a)+q*cos(a))
            m.sheet(f,7,2,c,.4,PLAIN,True,.05)
def pic(at,ry,w,h,kind,frame=WALNUT): # a framed picture, facing +z
    m=Mesh(); m.box((w,h,1),(0,0,.5),frame,.5,WOOD); m.box((w-3,h-3,.3),(0,0,1.05),(.92,.89,.8),.9)
    if kind=='hills': m.box((w-6,h-6,.1),(0,0,1.25),(.95,.72,.42),.9); m.cyl(h*.12,h*.12,.1,(w*.18,h*.14,1.34),(.98,.9,.6),.9,rx=90,seg=24); [m.slab([(-(w-6)/2,-(h-6)/2),((w-6)/2,-(h-6)/2)]+[((w-6)*(.5-i/16),-(h-6)*(.36-j*.13)+h*.07*sin(i*.7+j*2)) for i in range(17)],.05,c,.9,at=(0,0,1.46-j*.04)) for j,c in enumerate(((.16,.3,.24),(.32,.46,.32),(.62,.5,.36)))]
    elif kind=='fish': m.box((w-6,h-6,.1),(0,0,1.25),(.3,.55,.62),.9); m.slab([(w*.26*cos(a*pi/10),h*.2*sin(a*pi/10)) for a in range(20)],.1,(.92,.48,.2),.9,at=(w*.04,0,1.4)); m.slab([(-w*.2,0),(-w*.34,h*.18),(-w*.34,-h*.18)],.1,(.85,.38,.15),.9,at=(0,0,1.4)); m.cyl(.5,.5,.1,(w*.17,h*.05,1.45),BLACK,.9,rx=90)
    elif kind=='kart': m.box((w-6,h-6,.1),(0,0,1.25),(.95,.84,.6),.9); m.slab([(-w*.3,-h*.12),(w*.3,-h*.12),(w*.3,-h*.02),(w*.12,h*.02),(0,h*.16),(-w*.14,h*.16),(-w*.18,0),(-w*.3,0)],.1,RED,.9,at=(0,0,1.4)); [m.cyl(h*.1,h*.1,.1,(x*w,-h*.15,1.45),BLACK,.9,rx=90,seg=20) for x in(-.19,.19)]
    else:
        for i in range(5): m.box(((w-8)*U(.2,.5),(h-8)*U(.15,.5),.1),(U(-.22,.22)*w,U(-.2,.2)*h,1.25+i*.06),rnd.choice(BRIGHT),.9)
    thing('Picture',m,at,ry=ry,parent='Rooms',shade_=False)
def ceiling_lamp(at,r,c,drop=16):
    m=Mesh(); m.cyl(2.4,2.4,1,(0,H-.5,0),WHITE,.4); m.tube([(0,H,0),(0,H-drop,0)],.25,BLACK,.5); m.lathe([(r*.25,H-drop+1),(r*.6,H-drop-1.5),(r,H-drop-r*.55)],(0,0,0),c,.4,PLAIN,28); m.lathe([(r*.97,H-drop-r*.55),(r*.57,H-drop-1.8),(0,H-drop+.4)],(0,0,0),shade(c,1.15),.5,PLAIN,28); m.ball(r*.26,(0,H-drop-r*.38,0),(1,.92,.72),.5,GLOW); thing('CeilingLamp',m,at,parent='Rooms',shade_=False,cast_shadow=0)
s.n('Rooms','Node3D'); R=random.Random(11)
#endregion
#region Living room
m=Mesh() # the ledge under the windows
m.box((210,2.4,24),(-88,29.75,203),WHITE,.35); m.box((210,1.2,1.4),(-88,28,190.4),shade(WHITE,.9),.35)
for x in(-190,-112,-104,-12,12): m.box((1.4,8,8),(x,24.6,194.6),WHITE,.35); m.box((1.4,14,1.6),(x,21.6,190.6+22.5),WHITE,.35)
for c in(-150,-60):
    for i in range(20): m.box((2.5,22,6),(c-33+i*3.45,15,206),(.86,.85,.8),.4,r=.9)
    m.tube([(c-37,4,206),(c-37,1.2,206),(c-37,1.2,214)],.6,(.8,.6,.4),.3,METAL)
thing('Ledge',m,solids=[((210,2.4,24),(-88,29.77,203)),((70,23,8),(-150,14.5,206)),((70,23,8),(-60,14.5,206))],parent='Rooms'); dark(-255,190,17,215,110)
# coffee table, right over the road
m=Mesh(); tx,tz=-90,160
m.box((58,1.8,46),(0,16.6,0),WALNUT,.25,WOOD,r=.8); m.box((50,1.4,1.2),(0,14.8,-20.5),WALNUT,.4,WOOD); m.box((50,1.4,1.2),(0,14.8,20.5),WALNUT,.4,WOOD)
for x in(-1,1):
    for z in(-1,1): m.cyl(1.6,1.0,15.8,(x*26,7.9,z*20.5),WALNUT,.4,WOOD)
mug(m,(-18,17.5,8),(.86,.4,.3),1.1,40); mug(m,(12,17.5,-12),(.3,.5,.6),1.1,200); pile(m,(14,17.5,8),4,R,(12,15),(8,10),(.5,1.1))
with m.push((-6,17.5,-9),ry=24): m.box((3,1,11),(0,.5,0),BLACK,.4,r=.4); [m.box((.6,.3,.6),((i%3-1)*.85,1.05,-3.5+i//3*1.1),RED if i==1 else (.5,.5,.5),.5) for i in range(18)]
m.lathe([(0,17.6),(3,17.6),(6,20),(6.4,21.4),(6,21.4),(3,18.2),(0,18.2)],(-20,0,-10),(.24,.46,.48),.2,PLAIN,24); [m.ball(U(1.2,1.5),(-20+2.6*cos(i*2.1),19.8+(i==3)*1.4,-10+2.6*sin(i*2.1)*(i<3)),c,.3,PLAIN,12) for i,c in enumerate((RED,ORANGE,GREEN,YELLOW))]
thing('CoffeeTable',m,(tx,0,tz),[((58,1.8,46),(0,16.6,0))]+[((2.8,16,2.8),(x*26,8,z*20.5)) for x in(-1,1) for z in(-1,1)],parent='Rooms'); dark(tx-29,tz-23,tx+29,tz+23,130)
# the sofa somebody lives under
m=Mesh(); so=(.2,.4,.42); sx=-177
m.box((92,9,33),(0,9.6,0),so,.95,CLOTH,r=1.5); m.box((92,24,9),(0,21,-13),so,.95,CLOTH,r=3,k=3)
for x in(-1,1): m.box((9,16,34),(x*43,14,0),shade(so,.93),.95,CLOTH,r=3.4,k=3); m.box((36.5,7,24),(x*18.6,16.6,4),shade(so,1.12),.95,CLOTH,r=2.4,k=3); m.box((35.5,15,7),(x*18.6,26,-6),shade(so,1.08),.95,CLOTH,r=3,k=3,rx=-9); [m.cyl(1.5,1,5.4,(x*42,2.6,z*13),WALNUT,.5,WOOD) for z in(-1,1)]
m.box((15,14,5),(-31,26,3),(.86,.56,.2),.95,CLOTH,r=2.4,k=3,rx=-20,rz=12); m.box((14,13,5),(30,25.5,3),(.78,.3,.22),.95,CLOTH,r=2.4,k=3,rx=-20,rz=-9)
m.sheet(lambda u,v:(12+18*u,*( (33.6,-17+9*v*3) if v<.33 else (33.6-14*(v-.33)/.33+.3,-8+2*(v-.33)) if v<.66 else (20.4,-6+(v-.66)*62))),8,18,lambda u,v:(CREAM if int(u*8)%2 else (.62,.3,.3)),.95,KNIT)
thing('Sofa',m,(sx,0,27),[((92,9,33),(0,9.6,0)),((92,26,9),(0,20,-13)),((9,16,34),(-43,14,0)),((9,16,34),(43,14,0)),((74,8,26),(0,16.6,2)),((92,5,2),(0,2.5,-15))],parent='Rooms'); dark(sx-46,10,sx+46,46,40)
# what stands in the way of going straight across
m=Mesh(); m.box((74,15,14),(0,9.5,0),OAK,.45,WOOD,r=.5); [m.box((1.6,2.4,1.6),(x*34,1.2,z*5.4),WALNUT,.5,WOOD) for x in(-1,1) for z in(-1,1)]
for x in(-24,0,24): m.box((22.6,12.4,.5),(x,9.5,7.2),shade(OAK,1.1),.45,WOOD); m.ball(.8,(x+8,9.5,8),BRASS,.3,METAL,10)
m.box((44,25,1.6),(4,31,-2),BLACK,.35,r=.4); m.box((42,23,.2),(4,31,-1.1),(.06,.08,.11),.08); m.box((16,.8,7),(4,17.4,-2),BLACK,.4); m.box((3,3,1.4),(4,18.6,-2),BLACK,.4)
plant(m,(-29,17,0),3.2,5,9,R,(.85,.82,.74)); pile(m,(31,17,0),4,R,(9,10),(7,8),(.8,1.4))
thing('Sideboard',m,(-86,0,17.5),[((74,17,14),(0,8.5,0)),((44,27,1.8),(4,30,-2))],parent='Rooms')
def armchair(at,ry,c):
    m=Mesh(); m.box((31,7,30),(0,8.4,0),c,.95,CLOTH,r=1.5); m.box((29,27,7),(0,22,-11.5),c,.95,CLOTH,r=3,k=3,rx=-6); m.box((20,6,21),(0,14,3),shade(c,1.12),.95,CLOTH,r=2.4,k=3)
    for x in(-1,1): m.box((6,13,28),(x*12.6,14,0),shade(c,.93),.95,CLOTH,r=2.6,k=3); [m.cyl(1.3,.8,5,(x*13,2.5,z*12),WALNUT,.5,WOOD) for z in(-1,1)]
    m.box((12,11,4.4),(1,21,-5),CREAM,.95,CLOTH,r=2,k=3,rx=-14,rz=8)
    thing('Armchair',m,at,[((31,10,30),(0,10,0)),((29,26,7),(0,22,-12)),((6,14,28),(-12.6,14,0)),((6,14,28),(12.6,14,0))]+[((2.4,5,2.4),(x*13,2.5,z*12)) for x in(-1,1) for z in(-1,1)],ry,'Rooms')
armchair((-86,0,47),-78,(.66,.33,.2)); armchair((-90,0,93),-104,(.66,.33,.2))
m=Mesh(); m.cyl(9.5,9.5,1.2,(0,16.4,0),OAK,.4,WOOD,28); m.cyl(1.4,1.4,15,(0,8,0),OAK,.4,WOOD); m.cyl(1.4,6,1.4,(0,.7,0),OAK,.4,WOOD,20); lamp(m,(-1,17,0),19,(.3,.45,.5),(.96,.82,.58)); mug(m,(5,17,3),CREAM); thing('SideTable',m,(-70,0,70),[(9.5,1.4,(0,16.4,0)),(3,16,(0,8,0))],parent='Rooms')
m=Mesh(); m.lathe([(0,0),(9.4,0),(11,2),(11.4,5),(11,8),(9,10),(0,10.6)],(0,0,0),(.86,.72,.46),.95,KNIT,28); m.ball(.9,(0,10.6,0),(.6,.4,.2),.9); thing('Pouf',m,(-84,0,124),[(11,10.5,(0,5.2,0))],parent='Rooms')
m=Mesh(); bk=(.72,.52,.3)
for j in range(6): m.lathe([(8+.35*j-.2,j*1.6),(8.6+.35*j,j*1.6+.8),(8+.35*j,j*1.6+1.6)],(0,0,0),shade(bk,.85+.12*(j%2)),.9,KNIT,24)
m.cyl(8,8,.4,(0,.3,0),bk,.9); [m.ball(4.2,p,c,.95,KNIT,14) for p,c in(((-3,7,2),(.75,.22,.25)),((4,7.5,-1),(.2,.45,.6)),((0,10,-4),(.9,.75,.35)))]
for b_ in range(2):
    with m.push((1+b_*2,12,0),rx=24-40*b_,rz=-26+30*b_): m.tube([(0,-4,0),(0,10,0)],[.3,.3],STEEL,.3,METAL,6); m.ball(.8,(0,10,0),BLUE)
thing('YarnBasket',m,(-63,0,117),[(9.6,10,(0,5,0))],parent='Rooms')
# bookcase behind the start
m=Mesh(); L=104; dp=12
for x in(-L/2,-L/6,L/6,L/2): m.box((1.6,72,dp),(x,36,0),OAK,.5,WOOD)
for y in(1,14.6,27.8,41,54.4,71.2): m.box((L,1.6,dp),(0,y,0),OAK,.5,WOOD)
m.box((L,72,.6),(0,36,-dp/2+.3),shade(OAK,.7),.6,WOOD)
for i,x in enumerate((-L/2+1,-L/6+1,L/6+1)):
    for j,y in enumerate((1.8,15.4,28.6,41.8,55.2)):
        e=x+L/3-2
        if (i+j)%4==2: books(m,x,x+R.uniform(12,18),y,.8,8.5,R,11,7); pile(m,(e-7,y,1),R.choice((2,3)),R,(9,11),(7,8),(1,1.8))
        elif (i*2+j)%5==1: plant(m,(x+7,y,1),3,4,10,R,R.choice(((.9,.88,.8),TEAL,(.7,.36,.24)))); books(m,x+15,e,y,.8,8.5,R,11,7)
        else: books(m,x,e-R.choice((0,0,5)),y,.8,8.5,R,11.4,7.5)
m.lathe([(0,72),(3,72),(4.6,75),(4,79),(1.6,82),(2.2,84),(1.6,84)],(-30,0,0),TEAL,.25,PLAIN,20); m.box((26,9,9),(20,76.5,0),(.66,.5,.34),.9,r=.3)
thing('Bookcase',m,(10.8,0,120),[((L,72,dp),(0,36,0))],-90,'Rooms')
# the cat's own corner
m=Mesh(); cb=(.55,.42,.6)
m.tube([(15*cos(2*pi*i/28),3.4,13*sin(2*pi*i/28)) for i in range(28)],3.4,cb,.95,CLOTH,10,True); m.ball(13.5,(0,1.8,0),shade(CREAM,.95),.95,KNIT,20,.16,.86); m.tube([(-26,1.1,-14),(-19,1.2,-11),(-13,.6,-12)],[1.4,1.5,.3],(.6,.6,.62),.9,CLOTH,8); m.ball(1.5,(-27,1.5,-14.4),(.6,.6,.62),.9,CLOTH,10); [m.ball(.7,(-26.6,2.7,-14.4+e),PINK,.9) for e in(-.9,.9)]
thing('CatBed',m,(-194,0,128),[((30,6,26),(0,3,0))],20,'Rooms')
m=Mesh(); plant(m,(0,0,0),6,11,17,R,(.3,.42,.5)); thing('Fern',m,(3,0,40),[(8,15,(0,7.5,0))],parent='Rooms')
m=Mesh(); m.cyl(6.5,7,1,(0,.5,0),BLACK,.4); m.tube([(0,1,0),(0,46,0),(2,51,0),(6,53,0)],.5,BRASS,.3,METAL); m.lathe([(3,57),(8,48)],(8,0,0),(.96,.84,.62),.9,GLOW,24); m.lathe([(7.8,48),(2.8,57)],(8,0,0),(1,.9,.7),.9,GLOW,24); thing('FloorLamp',m,(-243,0,20),[(7,1.4,(0,.7,0)),(1,50,(0,25,0))],parent='Rooms')
m=Mesh(); pile(m,(0,0,0),7,R,(16,20),(12,14)); thing('BookPile',m,(-214,0,168),[((17,11,12),(0,5.5,0))],24,'Rooms')
pic((-197,56,9.2),0,40,28,'hills'); pic((-150,58,9.2),0,24,30,'fish'); pic((-83,60,9.2),0,30,24,'kart',BLACK); pic((-254.8,58,45),90,30,22,'shapes'); pic((-254.8,58,190),90,18,24,'fish'); ceiling_lamp((-118,0,112),13,(.86,.5,.24)); pic((4,58,9.2),0,18,24,'shapes')
#endregion
#region Kitchen
m=Mesh(); cab=(.3,.46,.5); stone_=(.42,.42,.4)
def cabinet(x0,x1,front,back,y1=29,facing=1): # along x, with its doors at z=front
    m.box((x1-x0,y1-3.4,back-front-1),((x0+x1)/2,3.4+(y1-3.4)/2,(front+back)/2+.5),cab,.45); m.box((x1-x0,3.4,back-front-3),((x0+x1)/2,1.7,(front+back)/2+1.5),BLACK,.8)
    n=max(1,round((x1-x0)/16)); w=(x1-x0)/n
    for i in range(n):
        x=x0+w*(i+.5)
        if i%3==2: [m.box((w-1.2,(y1-5)/3-.8,.8),(x,4.4+(y1-5)/3*(j+.5),front),shade(cab,1.12),.4,r=.2) for j in range(3)]; [m.tube([(x-2.6,4.4+(y1-5)/3*(j+.5)+1,front-.4),(x-2.6,4.4+(y1-5)/3*(j+.5)+1,front-1.4),(x+2.6,4.4+(y1-5)/3*(j+.5)+1,front-1.4),(x+2.6,4.4+(y1-5)/3*(j+.5)+1,front-.4)],.3,BRASS,.3,METAL,6) for j in range(3)]
        else: m.box((w-1.2,y1-5,.8),(x,4+(y1-5)/2,front),shade(cab,1.12),.4,r=.2); m.box((w-5,y1-9,.3),(x,4+(y1-5)/2,front-.5),shade(cab,1.02),.4); xx=x+(w/2-2.2)*(1 if i%3 else -1); m.tube([(xx,18,front-.4),(xx,18,front-1.6),(xx,24,front-1.6),(xx,24,front-.4)],.3,BRASS,.3,METAL,6)
X0,X1,Z0,Z1=96,148,177,203 # the sink
cabinet(23.5,221,175,215); cabinet(221.5,254.6,169,215,26); m.box((33.4,1,46.4),(238.1,26,191.6),stone_,.2)
for x0,x1,z0,z1 in((23,X0,173,215),(X1,222,173,215),(X0,X1,173,Z0),(X0,X1,Z1,215)): m.box((x1-x0,2,z1-z0),((x0+x1)/2,29.97,(z0+z1)/2),stone_,.2)
for size,p in(((X1-X0,.5,Z1-Z0),(122,19.6,190)),((.6,11.6,Z1-Z0),(X0,25.3,190)),((.6,11.6,Z1-Z0),(X1,25.3,190)),((X1-X0,11.6,.6),(122,25.3,Z0)),((X1-X0,11.6,.6),(122,25.3,Z1))): m.box(size,p,(.86,.87,.86),.25)
m.box((X1-X0+3,.35,1.6),(122,31.1,Z0-.4),STEEL,.2,METAL); m.box((X1-X0+3,.35,1.6),(122,31.1,Z1+.4),STEEL,.2,METAL); [m.box((1.6,.35,Z1-Z0),(x,31.1,190),STEEL,.2,METAL) for x in(X0-.4,X1+.4)]
m.cyl(2.6,3,1.4,(122,31.6,208.6),STEEL,.15,METAL); m.tube([(122,31,208.6),(122,50,208.6)]+[(122,50+7*sin(pi*i/10),201.6+7*cos(pi*i/10)) for i in range(11)]+[(122,47,194.6)],1.25,STEEL,.15,METAL,12)
for e,c in((-1,BLUE),(1,RED)): m.cyl(1.6,2,2.2,(122+e*8,32,208.6),STEEL,.15,METAL); m.box((5,.8,1.2),(122+e*8.6,33.6,208.6),STEEL,.15,METAL,r=.3); m.ball(.5,(122+e*8,34.2,208.6),c,.3)
thing('Counter',m,solids=[((X0-23,31,42),((23+X0)/2,15.47,194)),((74,31,42),(185,15.47,194)),((52,31,4),(122,15.47,175)),((52,31,12),(122,15.47,209)),((52,20,26),(122,9.8,190)),((2.5,26,2.5),(122,44,208.6)),((33.4,26.5,46.4),(238.1,13.25,191.6))],parent='Rooms'); dark(23,171,222,215,110)
s.n('Water','MeshInstance3D','Rooms',transform=T(122,25.2,190),mesh=s.r('PlaneMesh',material=shader('golf/water',False),size='Vector2(51.6, 25.6)',subdivide_width=20,subdivide_depth=12),cast_shadow=0)
# what stands on the counter, by the wall
m=Mesh()
for i,(x,r_,h_,c) in enumerate(((49,3.6,10,(.88,.8,.62)),(57.6,3.2,8.4,(.55,.3,.18)),(65,2.9,7,(.9,.84,.74)),(71.4,2.5,5.8,(.74,.34,.2)))): m.lathe([(0,31),(r_,31),(r_,31+h_*.86),(r_*.8,31+h_*.92),(r_*.8,31+h_)],(x,0,211.2),(.8,.86,.84),.12,PLAIN,22); m.cyl(r_*.94,r_*.94,h_*.66,(x,31.2+h_*.34,211.2),c,.9,seg=20); m.cyl(r_*1.04,r_*1.04,1.1,(x,31.4+h_,211.2),OAK,.5,WOOD,20)
m.lathe([(0,31),(4,31),(4.6,32),(4.3,35),(3.2,39),(1.4,40.6),(0,40.8)],(78,0,208),(.76,.2,.14),.15,PLAIN,24); m.ball(.8,(78,41.4,208),BLACK,.3); m.tube([(74.5,38.5,208),(74,43.5,208),(82,43.5,208),(81.5,38.5,208)],.5,BLACK,.4,PLAIN,8); m.tube([(81.8,34,208),(85,36,208),(86.2,39,208)],[1.1,.9,.6],(.76,.2,.14),.15,PLAIN,10)
with m.push((216,31,209)): m.box((6,9.5,5),(0,5,0),WALNUT,.4,WOOD,r=.4,rx=-14); [m.box((1.1,4,.9),(-2+i*1.3,11.4,-1.6-(i%2)*1.2),BLACK,.4,r=.3,rx=-14) for i in range(4)]
m.cyl(1.0,1.0,10.5,(160.5,36.2,211.5),OAK,.5,WOOD); m.cyl(3.4,3.4,.8,(160.5,31.4,211.5),OAK,.5,WOOD,20); m.lathe([(1.1,32),(2.9,32),(2.9,41),(1.1,41)],(160.5,0,211.5),(.95,.94,.9),.95,CLOTH,22)
thing('Pantry',m,solids=[((29,9,7),(60,35.5,211.2)),((9,9,8),(79,35.5,208)),((6,10,5),(216,36,209)),(3,10,(160.5,36,211.5))],parent='Rooms',shade_=False)
# the toaster, with a board to drive up
m=Mesh(); tc=(.84,.24,.17)
m.box((14.5,6.6,9.6),(0,3.9,0),tc,.2,r=1.7,k=4); m.box((13,.9,8.4),(0,.6,0),BLACK,.5,r=.4); m.box((13.6,.7,8.4),(0,7.0,0),STEEL,.2,METAL,r=.3)
for z in(-2,2): m.box((11,.3,1.5),(0,7.3,z),BLACK,.8)
m.box((.4,4,.9),(-7.4,4,0),BLACK,.5); m.box((1.2,.8,2.2),(-7.9,5.2,0),BLACK,.4,r=.3); m.cyl(.8,.8,.5,(-7.4,2.2,3),WHITE,.4,rz=90)
m.tube([(7,1.4,3),(9.5,.5,4),(12,.4,5),(13,3,5.8)],.3,BLACK,.5,PLAIN,6)
q=thing('Toaster',m,(204,31,206),[((14.5,7.3,9.6),(0,3.65,0))],parent='Rooms',shade_=False)
toast=Mesh(); tl=[(4.6*cos(a),0) for a in()]; out=[(-3.6,-3.4),(3.6,-3.4),(3.6,1.4),(4.1,2.4),(3.7,3.7),(2.2,4.2),(0,3.9),(-2.2,4.2),(-3.7,3.7),(-4.1,2.4),(-3.6,1.4)]; toast.slab(out,1.1,(.62,.36,.16),.95,at=(0,0,.55)); toast.slab([(x*.86,y*.86) for x,y in out],1.2,(.86,.62,.34),.95,at=(0,0,.6))
tm=toast.resource(s,paint)
for i,z in enumerate((-2,2)): look(f'Toast{i}',tm,T(0,5.6,z),'Rooms/Toaster')
m=Mesh(); m.box((22.6,.8,8.4),(0,0,0),shade(PINE,.95),.5,WOOD,r=.2,rz=19.3); m.box((22.6,.2,.5),(-.1,.45,-3.8),(.05,.4,.6),.8,rz=19.3); m.box((22.6,.2,.5),(-.1,.45,3.8),(.05,.4,.6),.8,rz=19.3); m.box((9,3.2,7.6),(3.6,-2.0,0),(.76,.5,.26),.95,r=1,k=3); 
thing('ToastRamp',m,(186.2,34.5,206),[((22.6,.8,8.4),(0,0,0),{'rz':19.3})],parent='Rooms',shade_=False)
# cupboards on the wall
m=Mesh()
for x0,x1 in((24,66),(156,222)):
    m.box((x1-x0,26,11),((x0+x1)/2,68,209.3),cab,.45); n=round((x1-x0)/14)
    for i in range(n): w=(x1-x0)/n; x=x0+w*(i+.5); m.box((w-1,24.6,.7),(x,68,203.6),shade(cab,1.12),.4,r=.2); m.box((w-4.6,20.6,.3),(x,68,203.2),shade(cab,1.0),.4); m.ball(.7,(x+(w/2-2)*(1 if i%2==0 else -1),58,202.8),BRASS,.3,METAL,8)
thing('Cupboards',m,solids=[((42,26,12),(45,68,209)),((66,26,12),(189,68,209))],parent='Rooms',shade_=False)
# west side: fridge, cooker and more worktop
m=Mesh(); fr=(.9,.86,.72)
m.box((22,62,30),(34,31.6,33),fr,.25,r=1.8,k=3); m.box((.4,.5,29),(45,42,33),BLACK,.6); [m.tube([(45,y0,45),(46.6,y0+.6,45),(46.6,y1-.6,45),(45,y1,45)],.5,STEEL,.2,METAL,8) for y0,y1 in((24,38),(45,57))]
for z,y,c in((26,52,RED),(31,50,YELLOW),(29,34,BLUE),(37,36,GREEN),(24,30,ORANGE)): m.box((.4,1.7,1.7),(45.2,y,z),c,.4,r=.2)
m.box((.15,8,6.4),(45.15,55,37),WHITE,.95,rx=6); m.box((.2,1.6,1.6),(45.2,58.4,37),PURPLE,.4)
with m.push((0,0,0)):
    m.box((21,30,24),(33.5,15.4,62.4),(.9,.9,.88),.25,r=.5); m.box((.5,13,18),(44.2,11.5,62.4),(.1,.1,.12),.1); m.tube([(44.2,20.6,54),(45.8,20.6,54),(45.8,20.6,71),(44.2,20.6,71)],.45,STEEL,.2,METAL); [m.cyl(.95,.95,.9,(44.4,25.6,54.5+i*4),BLACK,.4,rz=90) for i in range(5)]
    [m.cyl(3.4,3.4,.4,(28+(i%2)*10,30.7,57+(i//2)*11),BLACK,.7,seg=20) for i in range(4)]
    m.lathe([(0,31),(4,31),(4.4,31.6),(4.4,37),(4,37),(3.9,32),(0,32)],(28,0,68),(.2,.42,.5),.2,PLAIN,24); m.lathe([(4.5,37),(3,38.4),(0,38.8)],(28,0,68),(.2,.42,.5),.2,PLAIN,24); m.ball(.8,(28,39.3,68),BLACK,.4); m.tube([(32.6,35.4,68),(39,36,68)],.5,BLACK,.4)
    m.box((14,4,23),(30,57,62.4),STEEL,.25,METAL,r=.5); m.box((8,24,10),(27,71,62.4),STEEL,.25,METAL)
m2=m; 
m=Mesh()
with m.push((23,0,0),ry=-90): cabinet(75.5,172,-21,0)
for i in range(1): pass
m.box((22,2,99.5),(34,29.97,124),stone_,.2)
m.box((12,.8,9),(33,31.4,150),PINE,.5,WOOD,ry=8); [m.cyl(1.5,1.5,.7,(30+i*2.6,32.1,150),(.86,.2,.12),.4,seg=16) for i in range(3)]; m.lathe([(0,31),(2.6,31),(5.6,34),(5.2,34),(2.4,31.6),(0,31.6)],(33,0,112),(.9,.88,.8),.25,PLAIN,24); [m.ball(1.9,(33+2*cos(a),33.4,112+2*sin(a)),c,.4,PLAIN,12) for a,c in((0,ORANGE),(2.1,RED),(4.2,YELLOW))]
mug(m,(36,31,92),(.3,.5,.4)); mug(m,(31,31,96),(.88,.62,.3),1,90)
thing('SideCounter',m,solids=[((22,31,99.5),(34,15.47,124))],parent='Rooms'); thing('Cooker',m2,solids=[((22,62,30),(34,31.5,33)),((21.5,31,24),(34,15.4,62.4)),((14,5,23),(30,57,62.4))],parent='Rooms')
# table and chairs
m=Mesh(); m.box((80,1.8,44),(0,25.6,0),PINE,.4,WOOD,r=.6); m.box((70,3,36),(0,23.4,0),shade(PINE,.9),.5,WOOD); [m.box((3,23,3),(x*36,11.5,z*18),PINE,.5,WOOD) for x in(-1,1) for z in(-1,1)]
m.sheet(lambda u,v:((u-.5)*30,26.62-max(0,abs(v-.5)*52-22.3)*1.2,(v-.5)*46),12,26,lambda u,v:(RED if (int(u*11.99)+int(v*25.99))%2 else CREAM),.95,CLOTH)
m.lathe([(0,26.7),(3,26.7),(7,30),(6.5,30),(2.8,27.3),(0,27.3)],(0,0,0),(.9,.88,.8),.2,PLAIN,24); [m.ball(2.1,(3*cos(a),29.4,3*sin(a)),c,.35,PLAIN,12) for a,c in((0,RED),(1.6,GREEN),(3.1,YELLOW),(4.7,RED))]; m.lathe([(0,26.5),(4.6,26.5),(5.6,27.2),(5.4,27.3),(4.4,26.8),(0,26.8)],(24,0,-10),(.3,.5,.6),.2,PLAIN,24); mug(m,(30,26.5,8),(.9,.75,.35),1,30)
m.lathe([(0,26.5),(2.5,26.5),(2.6,33),(1.2,36.5),(1.2,39),(0,39)],(-26,0,-6),(.95,.94,.9),.2,PLAIN,20); m.cyl(1.4,1.4,1.2,(-26,39.4,-6),RED,.5); m.box((9,12,3),(-24,32.5,8),ORANGE,.6,ry=20,r=.2); m.box((6,5,.2),(-24.6,33,6.5),YELLOW,.6,ry=20)
thing('Table',m,(122,0,92),[((80,2,44),(0,25.6,0)),((70,3,36),(0,23.4,0))]+[((3,24,3),(x*36,12,z*18)) for x in(-1,1) for z in(-1,1)],parent='Rooms'); dark(82,70,162,114,140)
for x,z,ry in((104,122,0),(140,124,8),(104,62,180),(141,60,171)): m=Mesh(); chair(m,PINE); thing('Chair',m,(x,0,z),chair_solids(),ry,'Rooms')
m=Mesh(); m.cyl(7.4,6.6,20,(0,11,0),STEEL,.25,METAL,24); m.lathe([(7.6,21),(7.4,22.5),(4.5,25),(0,25.6)],(0,0,0),STEEL,.2,PLAIN,24); m.cyl(7.6,7.6,1,(0,.5,0),BLACK,.5,seg=24); m.box((4,.8,3),(0,1,8.6),BLACK,.5,r=.3); thing('Bin',m,(66,0,20),[(7.5,25,(0,12.5,0))],parent='Rooms')
m=Mesh()
for x,c,f in((-6,BLUE,(.45,.28,.16)),(6,RED,(.55,.8,.9))): m.lathe([(0,0),(5.4,0),(4.6,3),(4.1,3),(3.7,.8),(0,.8)],(x,0,0),c,.3,PLAIN,24); m.cyl(4,4,.2,(x,2.2,0),f,.9 if x<0 else .1,seg=20)
[m.ball(.6,(-6+U(-2.6,2.6),2.4,U(-2.6,2.6)),(.5,.3,.16),.9,PLAIN,8) for _ in range(22)]; [m.ball(.6,(-6+U(-9,3),.5,U(4,10)),(.5,.3,.16),.9,PLAIN,8) for _ in range(9)]; thing('CatBowls',m,(196,0,20),[(5,3,(-6,1.5,0)),(5,3,(6,1.5,0))],parent='Rooms')
m=Mesh(); m.tube([(0,1,0),(-3,46,-9)],.6,OAK,.5,WOOD,8); m.box((9,2,3),(0,8,-1.4),RED,.5,r=.4,rx=11,rz=4); m.box((10,7,2.4),(0,3.5,-.5),(.82,.66,.34),.95,KNIT,rx=11,r=.3); m.box((11,1,8),(14,.6,4),RED,.5,r=.3); m.tube([(14,1,8),(14,2,14)],.6,RED,.5); thing('Broom',m,(86,0,20),[((10,8,4),(0,4,0))],parent='Rooms')
m=Mesh(); m.ring(12,1,(0,0,.6),BLACK,.4,PLAIN,36,8,rx=90); m.cyl(12,12,.6,(0,0,.3),WHITE,.6,rx=90,seg=36); [m.box((.7,2.2 if i%3 else 3.2,.2),(9.6*sin(i*pi/6),9.6*cos(i*pi/6),.75),BLACK,.6,rz=-i*30) for i in range(12)]; m.box((.9,6.4,.2),(1.9,2.2,.9),BLACK,.6,rz=-42); m.box((.7,9.4,.2),(-3.6,2.4,1.1),BLACK,.6,rz=57); m.cyl(.9,.9,.6,(0,0,1),RED,.5,rx=90); thing('Clock',m,(150,62,9.2),parent='Rooms',shade_=False)
pic((110,56,9.2),0,26,20,'fish'); ceiling_lamp((122,0,92),12,(.82,.3,.2),24)
with_tins=Mesh()
for x,z,c in((205,120,RED),(212,136,GREEN),(204,146,YELLOW)): with_tins.lathe([(0,0),(3.4,0),(3.4,.6),(3.2,.8),(3.2,8.2),(3.4,8.4),(3.4,9),(3,9),(3,8.7),(0,8.7)],(x,0,z),[STEEL,STEEL,STEEL,c,STEEL,STEEL,STEEL,STEEL,STEEL],.3,PLAIN,22); darkball(x,z,4.5)
thing('Tins',with_tins,solids=[(3.4,9,(x,4.5,z)) for x,z in((205,120),(212,136),(204,146))],parent='Rooms')
#endregion
#region Laundry room
s.n('Laundry','Node3D')
def washer(m,c,dry=False):
    m.box((22,29,21),(0,14.7,0),c,.25,r=.8); m.box((21,4,.4),(0,26.4,10.6),shade(c,.9),.3); m.ring(7,1.1,(0,13,10.8),STEEL,.2,METAL,30,8,rx=90); m.cyl(1.7,1.7,.9,(6.5,26.4,11),BLACK if dry else BLUE,.4,rx=90); m.box((6,2.2,.3),(-6,26.4,10.9),(.1,.14,.12) if dry else (.2,.5,.3),.3); m.box((1.6,3,1),(-7.6,13,11.4),STEEL,.2,METAL,r=.3); m.cyl(6.4,6.4,.3,(0,13,10.3),(.08,.1,.13) if dry else (.2,.34,.42),.1,rx=90,seg=30)
for i,(n_,x) in enumerate((('Washer',188),('Dryer',213))):
    m=Mesh(); washer(m,WHITE,i==1); thing(n_,m,(x,0,-203),[((22,29,21),(0,14.5,0))],parent='Laundry')
m=Mesh(); [m.box((U(3,5.4),U(1.6,2.4),U(4,6)),(5*0+3.0*cos(a),3.0*sin(a),0),c,.95,CLOTH,r=1,k=3,rz=a*57) for a,c in((0,RED),(1.3,YELLOW),(2.5,TEAL),(3.8,PINK),(5,WHITE))]; look('Spin',m.resource(s,paint),T(188,13,-192.6),'Laundry')
m=Mesh() # soap, towels and a shelf over them
m.box((7,10,4),(180,34.2,-206),(.2,.45,.7),.5,r=.3); m.box((7.1,3,4.1),(180,35,-206),YELLOW,.5); m.lathe([(0,29.2),(2.6,29.2),(2.8,35),(1.6,37.4),(1.4,39),(0,39)],(190,0,-205),PINK,.3,PLAIN,20); m.cyl(1.7,1.7,1.6,(190,39.4,-205),WHITE,.4)
for i,c in enumerate((CREAM,TEAL,WHITE,ORANGE)): m.box((12,2.1,9),(213,30.3+i*2.1,-204),c,.95,KNIT,r=.9,k=3,ry=(i%2)*5)
m.box((60,1.4,11),(200,52,-209.4),PINE,.5,WOOD); [m.box((1.2,6,9),(x,48.5,-210),PINE,.5,WOOD) for x in(174,226)]; m.box((14,11,9),(182,58.2,-209.4),(.72,.54,.34),.9,r=.2); m.lathe([(0,52.7),(5,52.7),(6,62),(0,62)],(200,0,-209.4),(.86,.84,.78),.9,KNIT,24); m.box((12,8,8),(217,56.7,-209.4),TEAL,.6,r=.6)
thing('SoapShelf',m,solids=[((60,2,11),(200,52,-209.4))],parent='Laundry',shade_=False)
# a laundry basket with the bottom cut out, over the road
m=Mesh(); lb=(.93,.9,.84); BR=14.6; ang=[-38+256*i/16 for i in range(17)]
P=lambda a,z,r_=BR:(r_*cos(a*pi/180),r_*sin(a*pi/180)*.98+8.6,z)
for z in(-17,-10,-3.4,3.4,10,17): m.tube([P(a,z,BR+(1.2 if abs(z)==17 else 0)) for a in ang],.95 if abs(z)==17 else .5,lb,.4,PLAIN,8)
for i,a in enumerate(ang): m.tube([P(a,-17),P(a,17)],.5,lb,.4,PLAIN,6)
for e in(-1,1): m.tube([P(66,e*17.5,BR+1),P(72,e*19.6,BR+3.2),P(108,e*19.6,BR+3.2),P(114,e*17.5,BR+1)],.7,TEAL,.4,PLAIN,8)
thing('Basket',m,(238,0,-62),[((.8,4.2,34),(BR*cos(a*pi/180),BR*sin(a*pi/180)*.98+8.6,0),{'rz':a}) for a in range(-38,219,16)],parent='Laundry',shade_=False); dark(223,-79,253,-45,170)
# ironing board, clothes horse, washing on the floor
m=Mesh(); bl=[(-22,-5.5),(12,-5.5),(20,-3),(23,0),(20,3),(12,5.5),(-22,5.5)]; m.slab(bl,1.4,(.36,.56,.66),.95,CLOTH,at=(0,28.6,0),rx=-90); [m.box((.5,.3,11),(-18+i*6,28.7,0),CREAM,.95,CLOTH) for i in range(5)]
for e in(-1,1): m.tube([(-13*e,27,e*3.4),(12*e,.6,e*3.4)],.6,STEEL,.3,METAL); m.tube([(12*e,.6,-5),(12*e,.6,5)],.7,BLACK,.5)
with m.push((2,30.4,0),ry=20): m.slab([(-5,-2.4),(3,-2.4),(6.4,0),(3,2.4),(-5,2.4)],1.6,STEEL,.2,METAL,at=(0,-1.8+1.6,0),rx=-90); m.box((9,2.2,4),(-.6,1.2,0),TEAL,.35,r=1,k=3); m.tube([(-3.6,2,0),(-3.2,4.6,0),(1.6,4.6,0),(3,2,0)],.6,BLACK,.4)
thing('IroningBoard',m,(158,0,-50),[((44,1.6,11),(0,28,0)),((3,4,12),(12,2,0)),((3,4,12),(-12,2,0))],-24,'Laundry'); dark(140,-62,176,-38,190)
m=Mesh()
for z in(-9,9): m.tube([(-15,.6,z),(15,34,z*.2)],.5,WHITE,.4,METAL,6); m.tube([(15,.6,z),(-15,34,z*.2)],.5,WHITE,.4,METAL,6)
for i in range(6): x=-15+i*6; m.tube([(x,34,-9),(x,34,9)],.35,WHITE,.4,METAL,6)
[m.tube([(-15,34,z),(15,34,z)],.45,WHITE,.4,METAL,6) for z in(-9,9)]
def hung(x,w,h,c,c2=None): m.sheet(lambda u,v:(x+(.7+v*.6)*(1 if u>.5 else -1)*min(1,abs(u-.5)*30)+.4*sin(v*9),34.5-abs(u-.5)*2*h,(v-.5)*w),14,5,lambda u,v:(c2 if c2 and int(u*13)%2 else c),.95,CLOTH)
hung(-15,15,14,(.85,.3,.25)); hung(-9,11,20,CREAM,TEAL); hung(-3,16,12,(.3,.45,.7)); hung(9,14,18,YELLOW); hung(15,12,14,PINK,WHITE)
thing('ClothesHorse',m,(126,0,-188),[((32,4,1.6),(0,33,-9)),((32,4,1.6),(0,33,9)),((2,2,20),(-15,1,0)),((2,2,20),(15,1,0))],8,'Laundry'); dark(110,-200,142,-176,180)
def heap(at,r_,n,rr,parent='Laundry'):
    m=Mesh(); L=[]
    for i in range(n): a=rr.uniform(0,6.28); q=r_*sqrt(rr.random())*.75; h_=max(1.6,(r_-q)*.5); m.box((rr.uniform(.6,.95)*r_,rr.uniform(3,4.5),rr.uniform(.4,.7)*r_),(q*cos(a),h_*rr.uniform(.45,.95),q*sin(a)),shade(rr.choice(BRIGHT+(WHITE,CREAM)),rr.uniform(.8,1)),.95,CLOTH,r=1.6,k=3,ry=rr.uniform(0,180),rx=rr.uniform(-22,22),rz=rr.uniform(-22,22))
    thing('Heap',m,at,[(r_*.9,r_*.22,(0,r_*.11,0)),(r_*.55,r_*.5,(0,r_*.25,0))],parent=parent)
heap((106,0,-52),17,26,R); heap((196,0,-94),9,12,R)
m=Mesh() # shoes by the wall
for i,(c,so_) in enumerate(((RED,WHITE),(BLUE,WHITE),((.2,.2,.22),(.9,.9,.86)))):
    for e in(-1,1):
        with m.push((e*2.7,0,i*9-9),ry=90+e*5): pass
for i,(c,so_) in enumerate(((RED,WHITE),(BLUE,ORANGE),((.24,.24,.27),WHITE))):
    for e in(0,1):
        with m.push((0,0,i*15+e*5.6),ry=90+(4 if e else -6)): shoe(m,c,so_)
for e in(0,1):
    with m.push((0,0,47+e*6),ry=90+(8 if e else -4)): boot(m,YELLOW)
m.box((16,.5,66),(0,.25,22),(.3,.24,.2),1,KNIT)
thing('Shoes',m,(63,0,-84),[((12,5,5),(0,2.5,i*15+e*5.6)) for i in range(3) for e in(0,1)]+[((11,13,5),(0,6.5,47)),((11,13,5),(0,6.5,53))],parent='Laundry')
m=Mesh(); m.box((2,5,50),(52,54,-58),WALNUT,.5,WOOD,r=.3)
for i,c in enumerate(((.2,.3,.42),(.72,.5,.2),(.5,.16,.16))):
    z=-76+i*18; m.tube([(52,54,z),(55,53,z),(56,55.4,z)],.5,BRASS,.3,METAL,6); m.box((5,30,13),(56,37,z),c,.95,CLOTH,r=2.4,k=3); [m.box((4,24,4),(56.4,38,z+e*7.6),shade(c,.92),.95,CLOTH,r=1.8,k=3,rx=e*8) for e in(-1,1)]; m.ring(3,1,(57,51,z),shade(c,.8),.95,CLOTH,16,6,rx=10,rz=60)
thing('Coats',m,parent='Laundry',shade_=False)
m=Mesh(); m.lathe([(0,0),(5,0),(5.6,16),(5,16),(4.6,1),(0,1)],(0,0,0),(.3,.45,.5),.4,PLAIN,22); 
for i,c in enumerate((RED,BLACK,GREEN)):
    with m.push((1.8*cos(i*2.1),2,1.8*sin(i*2.1)),rz=-6+i*7,rx=5-i*5): m.lathe([(.3,0),(1.6,12),(.7,20),(0,20)],(0,0,0),c,.7,CLOTH,10); m.tube([(0,20,0),(0,25,0)]+[(1.6-1.6*cos(pi*j/6),25+1.6*sin(pi*j/6),0) for j in range(7)],.4,WALNUT,.4,WOOD,6)
thing('Umbrellas',m,(66,0,-12),[(5.6,17,(0,8.5,0))],parent='Laundry')
m=Mesh(); m.lathe([(0,0),(5.4,0),(6.8,11),(7.2,11),(7.2,11.8),(6.4,11.8),(5,1),(0,1)],(0,0,0),(.2,.45,.7),.4,PLAIN,24); m.cyl(6.2,6.2,.2,(0,9,0),(.7,.85,.9),.1,seg=24); m.tube([(-2,2,0),(-9,44,-5)],.55,OAK,.5,WOOD); [m.ball(U(.6,1.5),(U(-4,4),9.4,U(-4,4)),(.95,.97,1),.2,PLAIN,8) for _ in range(12)]; m.tube([(7*cos(pi*i/10),11.4-7*sin(pi*i/10)*.7,7.2*1 if False else 0) for i in range(11)],.3,STEEL,.3,METAL,6); thing('Bucket',m,(200,0,-24),[(7,12,(0,6,0))],parent='Laundry')
m=Mesh(); m.box((9,3,9),(0,1.5,-3),BLACK,.4,r=.6); m.box((7.6,6,1.4),(0,3.6,-6.6),BLACK,.4,r=.4); m.box((2,.4,.4),(0,5.6,-5.8),(.4,1,.6),.5,GLOW); thing('Dock',m,(74,0,-206),[((9,7,3),(0,3.5,-5.5))],parent='Laundry')
pic((254.8,56,-120),-90,30,24,'hills'); pic((150,56,2.8),180,30,22,'kart'); pic((51.2,58,-170),90,20,26,'shapes'); ceiling_lamp((150,0,-100),11,(.3,.55,.55),14)
#endregion
#region Bedroom
bx0,bx1=-128,-62; bm=(bx0+bx1)/2; m=Mesh(); frame=(.66,.44,.26); BW=bx1-bx0
m.box((BW+2,4.4,75),(bm,12.6,-175.6),frame,.45,WOOD,r=.5); m.box((BW+5,40,3),(bm,20,-213),frame,.45,WOOD,r=1); m.box((BW+5,20,3),(bm,17.5,-138.4),frame,.45,WOOD,r=1); m.tube([(bx0-2.5,41,-213),(bx1+2.5,41,-213)],1.6,frame,.45,WOOD,12); m.tube([(bx0-2.5,28,-138.4),(bx1+2.5,28,-138.4)],1.6,frame,.45,WOOD,12)
for x in(bx0-1.4,bx1+1.4): m.box((3.6,42,3.6),(x,21,-213),frame,.45,WOOD,r=.5); m.box((3.6,29,3.6),(x,14.5,-138.4),frame,.45,WOOD,r=.5); m.ball(2.6,(x,43.4,-213),frame,.4,WOOD); m.ball(2.4,(x,30,-138.4),frame,.4,WOOD)
[m.box((1,1.4,70),(bx0+4+i*(BW-8)/8,10.6,-175.6),PINE,.6,WOOD) for i in range(9)]
quilt=Mesh(); quilt.box((BW-1,7,70),(bm,17.6,-176),WHITE,.95,CLOTH,r=2.2,k=3)
qc=((.24,.42,.56),(.86,.62,.28),(.8,.36,.28),(.9,.84,.7),(.36,.56,.44))
def bedtop(u,v): # the quilt, over the edge on both sides and at the foot
    x=(u-.5)*(BW+18); z=-190+52*v; over=max(0,abs(x)-BW/2-.4); y=22.2+.9*sin(x*.16)*sin(z*.13)-over*1.15+ (0 if over else 0); xx=x if not over else copysign(BW/2+.9+.8*sin(z*.55),x); return (bm+xx,y,min(z,-141.2))
quilt.sheet(bedtop,40,26,lambda u,v:shade(qc[(int(u*9.99)*2+int(v*6.99)*3)%5],.92+.12*((int(u*40)+int(v*26))%2)),.95,CLOTH)
quilt.box((BW,2.2,7),(bm,22,-190),CREAM,.95,CLOTH,r=1,k=3)
for x,c in((bm-16.5,(.93,.9,.84)),(bm+16.5,(.86,.68,.5))): quilt.box((30,6.4,18),(x,22.6,-202),c,.95,CLOTH,r=3,k=4,rx=-4)
thing('Bed',m,solids=[((BW+2,4.4,75),(bm,12.6,-175.6)),((BW+5,42,3),(bm,21,-213.2)),((BW+5,21,3),(bm,17.5,-138.4)),((BW-1,8.4,70),(bm,18,-176)),((3.6,20,3.6),(bx0-1.4,10,-213)),((3.6,20,3.6),(bx1+1.4,10,-213)),((3.6,20,3.6),(bx0-1.4,10,-138.4)),((3.6,20,3.6),(bx1+1.4,10,-138.4))],parent='Rooms'); dark(bx0-1,-214,bx1+1,-138,55)
s.n('Quilt','MeshInstance3D','Rooms',mesh=quilt.resource(s,paint))
# what is under it
m=Mesh()
sock(m,(-112,1.4,-186),(.85,.35,.3),CREAM,30); sock(m,(-84,1.4,-152),TEAL,YELLOW,200); sock(m,(-73,1.4,-187),(.5,.5,.55),RED,100); sock(m,(-151,1.4,-142),PURPLE,PINK,60); sock(m,(-206,1.4,-120),YELLOW,BLUE,-40)
m.box((16,5,12),(-117,2.5,-203),(.55,.4,.55),.7,r=.4); m.box((17,1.6,13),(-117,5.4,-203),(.62,.46,.62),.7,r=.3); m.box((22,3,9),(-88,1.5,-204),(.34,.2,.12),.5,WOOD,r=.3); [(m.box((w_,h_,11),(x_,h_/2,-192),c_,.8,r=.3),m.box((w_+.5,1.3,11.5),(x_,h_,-192),shade(c_,.8),.8,r=.2)) for x_,w_,h_,c_ in((-117.5,16,6.4,(.42,.55,.6)),(-100,17,7.2,(.72,.55,.36)),(-82.5,16,5.8,(.62,.38,.36)),(-69,9.5,7,(.42,.55,.6)))]; m.ball(4.2,(-71,4.2,-203),ORANGE,.5); m.ring(4.25,.12,(-71,4.2,-203),BLACK,.6,PLAIN,24,5,rx=60); m.ring(4.25,.12,(-71,4.2,-203),BLACK,.6,PLAIN,24,5,rz=70)
with m.push((-104,0,-147),ry=35): shoe(m,PINK,PINK)
thing('UnderBed',m,solids=[((62,9.6,12),(-95,4.8,-192)),((17,6.4,13),(-117,3.2,-203)),((22,3,9),(-88,1.5,-204)),((8,7,8),(-71,3.5,-203)),((6,5,11),(-104,2.5,-147),{'ry':35})],parent='Rooms',shade_=False)
# the shelf along the wall, with a desk below
m=Mesh(); m.box((112,1.8,25),(-192,37.05,-202.6),PINE,.5,WOOD); m.box((26,1.8,47),(-242,37.05,-190.6+.01),PINE,.5,WOOD); 
for x in(-220,-182,-146): m.box((1.4,2,22),(x,35.2,-203.6),WALNUT,.5,WOOD); m.box((1.4,14,1.6),(x,29,-214),WALNUT,.5,WOOD); m.tube([(x,23,-213.6),(x,34.4,-194)],.8,WALNUT,.5,WOOD)
m.tube([(-254,24,-178),(-236,35.4,-178)],.8,WALNUT,.5,WOOD); m.box((1.6,14,1.4),(-254,29,-178),WALNUT,.5,WOOD)
thing('Shelf',m,solids=[((112,1.8,25),(-192,37.07,-202.6)),((26,1.8,47),(-242,37.07,-190.6))],parent='Rooms',shade_=False)
m=Mesh(); books(m,-228,-212,0,0,2.4,R,7,5); 
m=Mesh()
with m.push((0,38,-213.2)): books(m,-214,-190,0,0,2.6,R,9,6); [m.lathe([(0,0),(1.3,0),(1.3,.4),(.3,1),(.3,2.6),(1.5,3.4),(1.7,5.6),(1.3,5.6),(1,3.8),(0,3.6)],(-186+i*4.4,0,0),BRASS,.25,METAL,14) for i in range(3)]; books(m,-170,-158,0,0,2.6,R,8.4,5.5)
thing('ShelfBooks',m,parent='Rooms',solids=[((24,9,2.6),(-202,42,-213.2)),((12,8,2.6),(-164,42,-213.2))],shade_=False)
m=Mesh(); m.box((54,1.8,24),(0,25,0),WHITE,.4,r=.4); m.box((16,22,22),(-18,13,0),WHITE,.4); [m.box((14.6,6,.6),(-18,5.4+j*7,11.2),(.8,.84,.84),.4,r=.2) for j in range(3)]; [m.ball(.8,(-18,5.4+j*7,12),BRASS,.3,METAL,8) for j in range(3)]; [m.box((2,24,2),(25,12,z),WHITE,.4) for z in(-10,10)]
m.box((15,8.4,.8),(6,31.2,-5),BLACK,.4,r=.3); m.box((13.8,7.2,.2),(6,31.2,-4.5),(.12,.3,.42),.1); m.box((17,.8,11),(6,26.3,3),(.5,.52,.55),.4,r=.2); pile(m,(-17,25.9,0),3,R,(10,12),(7,8)); m.lathe([(0,25.9),(1.7,25.9),(1.7,31),(1.4,31),(1.4,26.6),(0,26.6)],(20,0,-4),ORANGE,.4,PLAIN,14); [m.tube([(20,27,-4),(20+1.4*cos(i*1.7),35,-4+1.4*sin(i*1.7))],.24,c,.5,PLAIN,6) for i,c in enumerate((YELLOW,BLUE,RED,GREEN))]
thing('Desk',m,(-199,0,-200.4),[((54,2,24),(0,25,0)),((16,24,22),(-18,12,0)),((2,24,24),(25,12,0)),((15,9.4,2),(6,30.7,-5))],parent='Rooms'); m=Mesh(); chair(m,(.8,.34,.26)); thing('DeskChair',m,(-203,0,-164),chair_solids(),205,'Rooms')
# chest of drawers that karts land on
m=Mesh(); dw=(.34,.18,.1); m.box((66,29.6,24),(-25,15.6,-202),dw,.3,WOOD,r=.3); m.box((69,1.5,27.4),(-25,30.2,-201.2),dw,.22,WOOD,r=.4)
for j in range(3):
    for i in range(2):
        o=j==1 and i==1; x=-41.5+i*33; m.box((31,8,1),(x,7+j*9.4,-189.6+(9 if o else 0)),shade(dw,1.25),.3,WOOD,r=.3); [m.ball(1,(x+e*8,7+j*9.4,-188.4+(9 if o else 0)),BRASS,.3,METAL,10) for e in(-1,1)]
        if o: m.box((30,7,9),(x,6.6+j*9.4,-185),dw,.5,WOOD); [sock(m,(x-9+q_*9,11.4+j*9.4,-184.6),BRIGHT[q_*2],CREAM,q_*80+20,0,.7) for q_ in range(3)]
[m.box((3,2.2,3),(x,1,z),dw,.4,WOOD) for x in(-55,5) for z in(-212,-192)]
thing('Dresser',m,solids=[((69,31,27.4),(-25,15.47,-201.2)),((31,9,9.6),(-8.5,16,-184.6))],parent='Rooms')
m=Mesh(); m.box((22,34,1.6),(-22,49,-213.4),BRASS,.3,METAL,r=.6); m.box((19,31,.3),(-22,49,-212.4),(.72,.8,.84),.05); m.lathe([(0,31),(1.8,31),(2.3,33),(1,35),(.8,36.6),(0,36.6)],(-44,0,-212.6),PINK,.15,PLAIN,16); m.ball(1,(-44,37.4,-212.6),BRASS,.2,METAL)
thing('Mirror',m,parent='Rooms',shade_=False,solids=[((22,34,2),(-22,49,-213.4))])
# toys
m=Mesh(); tb=(.6,.42,.28) # a teddy bear, sitting
m.ball(11,(0,11,0),tb,.95,KNIT,20,1.05,.9); m.ball(7,(0,11.4,5.4),shade(tb,1.35),.95,KNIT,16,1,.7); m.ball(8.4,(0,27,0),tb,.95,KNIT,20,.95,.95); m.ball(3.6,(0,25,7),shade(tb,1.4),.95,KNIT,14,.8,.8); m.ball(1.2,(0,26.4,9.6),BLACK,.3,PLAIN,10,.8)
for e in(-1,1): m.ball(3.4,(e*6.6,33.6,0),tb,.95,KNIT,14,1,.6); m.ball(2,(e*6.6,33.6,1.4),shade(tb,1.35),.95,KNIT,12,1,.6); m.ball(1,(e*3.2,28.8,7),BLACK,.15,PLAIN,10); m.tube([(e*9,17,1),(e*13,12,5),(e*13,8,9)],[3.4,3.4,3.2],tb,.95,KNIT,12); m.ball(3.3,(e*13,8,9),tb,.95,KNIT,12); m.tube([(e*5,4.4,4),(e*8,4.2,12),(e*9,4.2,16)],[4.4,4.2,4],tb,.95,KNIT,12); m.ball(4.4,(e*9,4.6,17),tb,.95,KNIT,14,1,.7); m.ball(2.6,(e*9,4.6,19.4),shade(tb,1.4),.95,KNIT,12,1,.4)
m.box((7,3,2),(0,19.6,7.4),RED,.8,CLOTH,r=.9,k=3); [m.box((4.4,4,1.6),(e*3.6,19.6,7.6),RED,.8,CLOTH,r=1,k=3,rz=e*14) for e in(-1,1)]
thing('Teddy',m,(-116,0,-16),[(11,22,(0,11,0)),(8,16,(0,27,0)),((26,8,18),(0,4,10))],14,'Rooms')
m=Mesh(); dh=(.86,.62,.62) # and a dollhouse for whoever is even smaller
m.box((34,.8,18),(0,.4,0),GREEN,.9); m.box((30,21,14),(0,11,-1),dh,.7,r=.2); m.slab([(-16.4,21.4),(16.4,21.4),(0,34)],16,(.45,.24,.24),.7,at=(0,0,7)); m.box((22,1,17.4),(-8.4,28.2,-1),(.42,.26,.3),.8,rz=37.6); m.box((22,1,17.4),(8.4,28.2,-1),(.42,.26,.3),.8,rz=-37.6); m.box((3.4,8,3.4),(8,31,-3),(.7,.35,.28),.8)
for x in(-9,0,9):
    for y in(6,16):
        if x==0 and y==6: m.box((4.6,8.4,.6),(0,5,6.2),TEAL,.5); m.ball(.4,(1.4,5,6.7),BRASS,.3); m.box((7,1,3),(0,.9,7.4),WHITE,.6)
        else: m.box((5.4,5.4,.5),(x,y,6.1),WHITE,.5); m.box((4.4,4.4,.3),(x,y,6.4),(1,.86,.5),.5,GLOW); m.box((.4,4.4,.2),(x,y,6.6),WHITE,.5); m.box((4.4,.4,.2),(x,y,6.6),WHITE,.5)
m.cyl(1.7,1.7,.5,(0,26,7.1),(1,.86,.5),.5,GLOW,rx=90,seg=20); thing('Dollhouse',m,(-190,0,-12),[((34,22,18),(0,11,0)),((20,12,16),(0,27,0))],8,'Rooms')
def cube(m,at,c,k=6.,ry=0,c2=CREAM,rx=0):
    with m.push(at,ry=ry,rx=rx):
        m.box((k,k,k),(0,0,0),c2,.6,WOOD,r=k*.06)
        for ax in range(6): 
            r_=((0,0),(0,90),(0,180),(0,270),(90,0),(-90,0))[ax]
            with m.push(rx=r_[0],ry=r_[1]): 
                for x,y,w,h_ in((0,.4,.86,.07),(0,-.4,.86,.07),(-.4,0,.07,.86),(.4,0,.07,.86)): m.box((w*k,h_*k,.1),(x*k,y*k,k/2),c,.5)
                (m.cyl(k*.22,k*.22,.12,(0,0,k/2),c,.5,rx=90,seg=16) if ax%3==0 else m.slab([(-k*.22,-k*.2),(k*.22,-k*.2),(0,k*.24)],.12,c,.5,at=(0,0,k/2+.06)) if ax%3==1 else m.box((k*.36,k*.36,.12),(0,0,k/2),c,.5,rz=45))
m=Mesh(); so_=[] # a castle of blocks, in the way of a short cut
for i in range(7):
    for j in range(3 if i in(0,3,6) else 2 if i%2 else 1):
        cube(m,(0,3.6+j*7.2,i*7.6-22.8),BRIGHT[(i*3+j*2)%8],7.2,R.uniform(-6,6)); so_.append(((7.2,7.2,7.2),(0,3.6+j*7.2,i*7.6-22.8)))
for z in(-22.8,0,22.8): m.lathe([(5,0),(0,7)],(0,21.6,z),RED,.5,WOOD,18)
thing('Castle',m,(-118,0,-104),so_,-14,'Rooms')
m=Mesh(); m.box((34,13,20),(0,6.5,0),PINE,.5,WOOD,r=.3); m.box((36,1.6,22),(0,13.4,-1),shade(PINE,.85),.5,WOOD,rx=0,r=.3); [m.box((1.4,13.2,.4),(x,6.6,10.1),BLUE,.5) for x in(-13,13)]; m.box((5,3.6,.6),(0,10.6,10.3),BRASS,.3,METAL); m.box((6,6,6),(-8,17.2,-1),RED,.5,r=.4,ry=20); m.ball(4.6,(7,18.6,0),YELLOW,.4)
[m.ring(4.62,.3,(7,18.6,0),RED,.4,PLAIN,20,6,rx=q_) for q_ in(0,90)]
thing('ToyChest',m,(-56,0,-14),[((36,14.4,22),(0,7.2,0)),((6,6,6),(-8,17.2,-1)),((8,9,8),(7,18.6,0))],-6,'Rooms')
m=Mesh(); m.box((30,20,11),(0,10.4,0),(.5,.28,.16),.7,CLOTH,r=1.4,k=3); [m.box((2.4,20.6,11.4),(x,10.4,0),shade(OAK,.8),.6,r=.4) for x in(-9,9)]; m.tube([(-3.4,20.4,0),(-3,23,0),(3,23,0),(3.4,20.4,0)],.7,shade(OAK,.8),.5); [m.box((3,2,.5),(x,14,5.8),BRASS,.3,METAL) for x in(-9,9)]; thing('Suitcase',m,(18,0,-20),[((30,21,11),(0,10.5,0))],70,'Rooms')
m=Mesh(); [m.box((22-i*1.7,1.0,2.6),(0,1.9,-9+i*3.3),BRIGHT[i%8],.35,r=.4) for i in range(7)]; [m.box((1.4,1.6,26),(x,.8,0),PINE,.5,WOOD,rx=0,ry=0) for x in(-6,6)]; m.tube([(4,3,-6),(15,4.4,2)],.4,PINE,.5,WOOD); m.ball(1.3,(4,3.4,-6),RED,.4); thing('Xylophone',m,(-32,0,-66),[((22,2.6,24),(0,1.3,0))],36,'Rooms')
m=Mesh(); m.lathe([(0,0),(.6,1.4),(5.6,6),(6,7),(4,9),(1,10),(.7,14.6),(1.3,15.4),(0,16)],(0,0,0),[STEEL,RED,YELLOW,BLUE,RED,BRASS,BRASS,BRASS],.25,PLAIN,28); thing('Top',m,(-206,.9,-86),[(5,8,(0,5,0))],parent='Rooms')
s.nodes[-3]=s.nodes[-3]
pic((-150,64,-214.8),0,26,20,'kart',WHITE); pic((-206,64,-214.8),0,30,22,'hills',WHITE); pic((44.8,60,-50),-90,28,22,'shapes',WHITE); pic((-100,58,2.8),180,34,24,'kart',WHITE); pic((-60,62,2.8),180,20,24,'fish',WHITE); ceiling_lamp((-88,0,-66),13,(.92,.76,.4),12)
#endregion
