from math import *
# The treehouse. y is the height of the road. The trunk stands at 0, 0.
TRUNK=54.0
Y0=80.0
P=[(0,Y0,124),(50,Y0,124),(104,80.5,121),(160,82,106),(214,84,74),(250,86,26),(258,87.5,-28),(241,88.5,-76),(209,88.5,-112),(143,88.5,-162),(100,89.4,-182),(56,90.8,-178),(22,92.5,-150),(3,94,-104),(0,95,-54),(0,96,0),(0,97,58),(-12.6,98.6,88.4),(-43,100.4,101),(-73.4,102.2,88.4),(-90,104.8,44),(-92,106.8,-6),(-74,109.5,-52),(-34,112.5,-83),(20,115,-88),(64,117,-62),(86,118.4,-14),(86,119,40),(68,119,94),(30,119,140),(-14,119,160),(-60,119,163),(-155,113.5,163),(-206,112,160),(-256,105.5,136),(-283,98,92),(-270,90,44),(-232,84.2,4),(-155,82,-25),(-118,81.7,-20.4),(-101,81.3,12.4),(-101,80.4,84),(-89.3,Y0,112.3),(-61,Y0,124)]
JUMP=(31,32)
STRAIGHT={40:(0,-.01,1),0:(1,0,0),1:(1,0,0),31:(-1,0,0),32:(-1,0,0),14:(0,0,1),15:(0,0,1)}
def handles():
    n=len(P);H=[]
    for i in range(n):
        a,b,c=P[i-1],P[i],P[(i+1)%n]; t=[c[j]-a[j] for j in range(3)]
        if i in STRAIGHT: u=STRAIGHT[i]; t=[u[0],0 if i in(0,1,31) else (-.03 if i==32 else .018),u[2]]
        if i in(8,9): t=[P[9][j]-P[8][j] for j in range(3)]
        if i in(37,38): t=[P[38][j]-P[37][j] for j in range(3)]
        L=sqrt(sum(x*x for x in t)); di=dist(a,b);do=dist(b,c); H.append(([-x/L*di*.345 for x in t],[x/L*do*.345 for x in t]))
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
    S=sample();n=len(S);acc=[0]
    for i in range(1,n+1): acc.append(acc[-1]+dist(S[i-1],S[i%n]))
    tot=acc[-1]; print('length',tot)
    best={};steep={}
    for i in range(n):
        a,b,c=[(S[(i+d)%n][0],S[(i+d)%n][2]) for d in(-10,0,10)]
        A_=abs((b[0]-a[0])*(c[1]-a[1])-(c[0]-a[0])*(b[1]-a[1]))/2; r=dist(a,b)*dist(b,c)*dist(a,c)/(4*A_) if A_>1e-6 else 1e9
        g=(S[(i+1)%n][1]-S[i][1])/dist((S[i][0],S[i][2]),(S[(i+1)%n][0],S[(i+1)%n][2])); k=i//40; best[k]=min(best.get(k,1e9),r); steep[k]=max(steep.get(k,0),abs(g))
    print('tight',{k:round(v) for k,v in best.items() if v<70}); print('steep',{k:round(v,2) for k,v in steep.items() if v>.06})
    near=[]
    for i in range(0,n,5):
        for j in range(i,n,5):
            if min(acc[j]-acc[i],tot-acc[j]+acc[i])>110:
                q=dist((S[i][0],S[i][2]),(S[j][0],S[j][2]))
                if q<26: near.append((round(q),round(abs(S[i][1]-S[j][1]),1),i//40,j//40))
    print('crossings (plan gap, height gap, at)',sorted(near,key=lambda v:v[1])[:8])
    from PIL import Image,ImageDraw
    im=Image.new('RGB',(1280,1280),'white');d=ImageDraw.Draw(im);f=lambda s:((s[0]+320)*2,(s[2]+320)*2)
    d.ellipse([*f((-TRUNK,0,-TRUNK)),*f((TRUNK,0,TRUNK))],fill=(150,100,60))
    for i in sorted(range(n),key=lambda i:S[i][1]): x,y=f(S[i]); q=int(255-(S[i][1]-78)*4.5); d.ellipse((x-20,y-20,x+20,y+20),fill=(230,q,120))
    for i,p in enumerate(P): d.text(f(p),f'{i}:{round(acc[i*40])}\n{p[1]:g}',fill='blue')
    im.save('wp/shape.png')
