from math import *
# The highway. y is the height of the road.
U=9.6
P=[(20,.5,205),(75,.5,205),(130,.5,205),(185,.5,204),(228,.5,186),(250,.5,146),(249,.5,98),(228,.5,52),(207,.5,6),(207,.5,-46),(232,.5,-92),(249,.5,-136),(232,.5,-180),(186,.5,-200),(130,.5,-203),(60,.5,-203),(-10,.5,-203),(-80,.5,-203),(-150,.5,-203),(-205,.5,-196),(-246,.5,-166),(-259,.5,-118),(-250,.5,-68),(-222,.5,-24),(-180,.5,2),(-130,.5,10),(-80,.5,10),(-26,1.0,3),(15,2.6,-28),(25,4.8,-74),(-3,7.0,-116),(-52,8.6,-127),(-94,U,-100),(-110,U,-52),(-112,U,0),(-112,U,45),(-112,7.6,92),(-104,4.2,140),(-80,1.4,182),(-34,.5,203)]
def handles():
    n=len(P);H=[]
    for i in range(n):
        a,b,c=P[i-1],P[i],P[(i+1)%n]; t=[c[j]-a[j] for j in range(3)]
        if i in(15,16,17): t=[-1,0,0]
        if i in(33,34,35): t=[t[0] if i==33 else 0,0,t[2]]
        if i in(0,1,2): t=[1,0,0]
        L=sqrt(sum(x*x for x in t)); di=dist(a,b);do=dist(b,c); H.append(([-x/L*di/3 for x in t],[x/L*do/3 for x in t]))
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
    S=sample();n=len(S);tot=sum(dist(S[i-1],S[i]) for i in range(n)); print('length',tot)
    worst=[]
    for i in range(n):
        a,b,c=[(S[(i+d)%n][0],S[(i+d)%n][2]) for d in(-10,0,10)]
        A_=abs((b[0]-a[0])*(c[1]-a[1])-(c[0]-a[0])*(b[1]-a[1]))/2; r=dist(a,b)*dist(b,c)*dist(a,c)/(4*A_) if A_>1e-6 else 1e9
        g=(S[(i+1)%n][1]-S[i][1])/dist((S[i][0],S[i][2]),(S[(i+1)%n][0],S[(i+1)%n][2])); worst.append((r,i//40,abs(g)))
    best={}
    for r,k,g in worst: best[k]=min(best.get(k,1e9),r)
    print('tight',{k:round(v) for k,v in best.items() if v<48}); print('steep',round(max(w[2] for w in worst),3))
    # closest approach of far apart bits
    m=1e9
    acc=[0]
    for i in range(1,n): acc.append(acc[-1]+dist(S[i-1],S[i]))
    for i in range(0,n,6):
        for j in range(i,n,6):
            if min(acc[j]-acc[i],tot-acc[j]+acc[i])>90: m=min(m,(dist((S[i][0],S[i][2]),(S[j][0],S[j][2])),i//40,j//40)) if isinstance(m,tuple) else (dist((S[i][0],S[i][2]),(S[j][0],S[j][2])),i//40,j//40)
    print('nearest other road',m)
    from PIL import Image,ImageDraw
    im=Image.new('RGB',(1240,1100),'white');d=ImageDraw.Draw(im);f=lambda s:((s[0]+310)*2,(s[2]+275)*2)
    
    for i in range(n): x,y=f(S[i]); q=int(200-S[i][1]*6); d.ellipse((x-21,y-21,x+21,y+21),fill=(230,q,120))
    for i,p in enumerate(P): d.text(f(p),f'{i}:{round(at(i))}',fill='blue')
    im.save('highway_map.png')
