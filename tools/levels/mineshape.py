from math import *
# Crumple Mine. y is the height of the road. The shaft stands round x=0, z=0.
SHAFT=78.0; HELIX=62.0
def ring(deg,y): a=radians(deg); return (HELIX*cos(a),y,HELIX*sin(a))
# degrees: 180 west, 270 north, 0 east, 90 south
P=[(-135,.5,226),(-200,1.6,221),(-251,5,184),(-268,9.5,130),(-250,13.5,78),(-206,17,42),(-158,20,42),(-112,22.6,56),(-74,24.9,38),
   ring(180,27.5),ring(225,31),ring(270,34.4),ring(315,37.8),ring(0,41.2),(73,43.8,44),(112,46.6,82),(165,49.4,98),(222,52,84),(257,55,42),(246,57.4,-8),(249,60,-58),(206,62.4,-102),(150,64.4,-104),(94,66,-86),(44,67.3,-68),
   ring(270,68.5)[:1]+(68.5,-62.0),ring(225,72),ring(180,75.4),ring(135,78.8),ring(90,82),ring(45,85.4),ring(0,88.6),(68,91,-48),(86,93.4,-98),(80,95.4,-150),(44,97.4,-196),(-8,99,-206),(-46,100.2,-174),(-38,101.2,-126),(-12,102,-88),(0,102,-52),(0,102,-22),
   (0,40,2),(0,1.4,58),(0,.7,108),(-5,.5,152),(-30,.5,196),(-78,.5,223)]
LIP,LAND=41,43
def handles():
    n=len(P);H=[]
    for i in range(n):
        a,b,c=P[i-1],P[i],P[(i+1)%n]; t=[c[j]-a[j] for j in range(3)]; di=dist(a,b);do=dist(b,c)
        if i in(39,): t=[.5,0,1]
        if i in(40,LIP): t=[0,0,1]
        if i==LAND: t=[0,-.012,1]
        if i==0: t=[-1,0,0.0]
        L=sqrt(sum(x*x for x in t))
        if i==LIP: do=30
        if i==LIP+1: t=[0,-1,.35]; L=sqrt(sum(x*x for x in t)); di=90; do=70
        if i==LAND: di=70
        H.append(([-x/L*di/3 for x in t],[x/L*do/3 for x in t]))
    return H
def sample(m=40):
    H=handles();n=len(P);S=[]
    for i in range(n):
        p0=P[i];p3=P[(i+1)%n];p1=[p0[j]+H[i][1][j] for j in range(3)];p2=[p3[j]+H[(i+1)%n][0][j] for j in range(3)]
        for s in range(m):
            t=s/m;u=1-t;S.append(tuple(u**3*p0[j]+3*u*u*t*p1[j]+3*u*t*t*p2[j]+t**3*p3[j] for j in range(3)))
    return S
def at(i):
    S=sample();return sum(dist(S[k],S[k+1]) for k in range(i*40))
if __name__=='__main__':
    S=sample();n=len(S);tot=sum(dist(S[i-1],S[i]) for i in range(n)); print('length',tot,'lip',at(LIP),'land',at(LAND))
    best={};steep={}
    for i in range(n):
        k=i//40
        if LIP<=k<LAND: continue
        a,b,c=[(S[(i+d)%n][0],S[(i+d)%n][2]) for d in(-10,0,10)]
        A_=abs((b[0]-a[0])*(c[1]-a[1])-(c[0]-a[0])*(b[1]-a[1]))/2; r=dist(a,b)*dist(b,c)*dist(a,c)/(4*A_) if A_>1e-6 else 1e9
        g=(S[(i+1)%n][1]-S[i][1])/dist((S[i][0],S[i][2]),(S[(i+1)%n][0],S[(i+1)%n][2])); best[k]=min(best.get(k,1e9),r); steep[k]=max(steep.get(k,0),abs(g))
    print('tight',{k:round(v) for k,v in best.items() if v<52}); print('steep',{k:round(v,3) for k,v in steep.items() if v>.075})
    acc=[0]
    for i in range(1,n): acc.append(acc[-1]+dist(S[i-1],S[i]))
    m=[]
    for i in range(0,n,6):
        for j in range(i,n,6):
            if LIP<=i//40<LAND or LIP<=j//40<LAND: continue
            if min(acc[j]-acc[i],tot-acc[j]+acc[i])>90:
                h=dist((S[i][0],S[i][2]),(S[j][0],S[j][2])); v=abs(S[i][1]-S[j][1])
                if h<30 and v<24 : m.append((round(h),round(v),i//40,j//40))
    print('near',sorted(m)[:6])
    from PIL import Image,ImageDraw
    im=Image.new('RGB',(1240,1100),'white');d=ImageDraw.Draw(im);f=lambda s:((s[0]+310)*2,(s[2]+260)*2)
    d.ellipse((*f((-78,0,-78)),*f((78,0,78))),outline='black')
    for i in range(n): x,y=f(S[i]); q=int(230-S[i][1]*2); d.ellipse((x-21,y-21,x+21,y+21),fill=(q,q,230))
    for i,p in enumerate(P): d.text(f(p),f'{i}:{round(at(i))}',fill='red')
    im.save('wp/shape.png')
