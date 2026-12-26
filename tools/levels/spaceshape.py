# The haul road's line. Heights are kept well above 0, so that nothing on it is near where a level rescues people.
from math import *
P=[(252,62,60),(252,62,-20),(251,62,-95),(233,63,-165),(185,66,-212),(120,68,-226),(55,68,-226),(-5,68,-226),(-65,70,-226),(-128,72,-226),(-190,75,-214),(-234,79,-172),(-245,81,-115),(-222,81,-66),(-170,79,-42),(-112,76,-30),(-68,71,-4),(-44,66,36),(-6,61.5,62),(40,57,52),(68,52,14),(62,47,-30),(28,44,-62),(-22,43,-62),(-66,43,-38),(-108,43,-8),(-150,44,26),(-186,46,70),(-204,47.5,122),(-192,49,176),(-154,50.5,216),(-100,52,236),(-70,53.6,239),(-38,60,239),(82,51,239),(110,49.2,239),(160,50,234),(210,53,210),(243,58,160),(252,61.5,110)]
STRAIGHT=((6,7),(7,8),(8,9),(33,34),(34,35),(32,33))
LIP,LAND=33,34
def handles():
    n=len(P);H=[]
    for i in range(n):
        a,b,c=P[i-1],P[i],P[(i+1)%n]; di,do=dist(a,b),dist(b,c); u=[(b[j]-a[j])/di for j in range(3)]; v=[(c[j]-b[j])/do for j in range(3)]
        t=[u[j]*do+v[j]*di for j in range(3)]; L=sqrt(sum(x*x for x in t)); H.append(([-x/L*di/3 for x in t],[x/L*do/3 for x in t]))
    def aim(i,t): L=sqrt(sum(x*x for x in t)); H[i]=tuple([s*x/L*sqrt(sum(y*y for y in h)) for x in t] for s,h in((-1,H[i][0]),(1,H[i][1])))
    aim(LIP,(1,.27,0)); aim(LAND,(1,-.07,0)); aim(LIP-1,(1,.075,0)); aim(LAND+1,(1,-.03,0)); aim(5,(-1,.01,0)); aim(9,(-1,.035,0)); aim(0,(0,0,-1)); aim(1,(0,0,-1))
    return H
def sample(m=40):
    H=handles();n=len(P);S=[]
    for i in range(n):
        p0=P[i];p3=P[(i+1)%n];p1=[p0[j]+H[i][1][j] for j in range(3)];p2=[p3[j]+H[(i+1)%n][0][j] for j in range(3)]
        for s in range(m):
            t=s/m;u=1-t;S.append(tuple(u**3*p0[j]+3*u*u*t*p1[j]+3*u*t*t*p2[j]+t**3*p3[j] for j in range(3)))
    return S
if __name__=='__main__':
    S=sample();n=len(S);acc=[0]
    for i in range(n): acc.append(acc[-1]+dist(S[i],S[(i+1)%n]))
    print('length',round(acc[-1]))
    for i,p in enumerate(P):
        k=i*40; w=[]
        for q in range(k,k+40,4):
            a,b,c=[(S[(q+d)%n][0],S[(q+d)%n][2]) for d in(-10,0,10)]; A=abs((b[0]-a[0])*(c[1]-a[1])-(c[0]-a[0])*(b[1]-a[1]))/2; w.append(dist(a,b)*dist(b,c)*dist(a,c)/(4*A) if A>1e-3 else 9999)
        g=max(abs((S[(q+1)%n][1]-S[q][1])/hypot(S[(q+1)%n][0]-S[q][0],S[(q+1)%n][2]-S[q][2])) for q in range(k,k+40))
        print(i,p,'at',round(acc[k]),'radius',round(min(w)),'slope %.2f'%g)
    from PIL import Image,ImageDraw
    im=Image.new('RGB',(1000,1000),'white');d=ImageDraw.Draw(im);f=lambda s:((s[0]+290)*1.72,(s[2]+290)*1.72)
    d.ellipse([f((-112,0,-112)),f((112,0,112))],outline='brown'); d.ellipse([f((-82,0,-82)),f((82,0,82))],outline='orange')
    d.line([f(s) for s in S+S[:1]],fill='grey',width=34)
    for i,p in enumerate(P): d.text(f(p),f'{i}:{p[1]:g}',fill='red')
    im.save('wp/track.png')
