"""The lap through the house: straight lines with round corners, and how high each bit is."""
from math import *
LOW=.15
SILL,COUNTER,SHELF,DRESSER=31.,31.,38.,31.
# corners as x, z and how round
V=[(-25,160,32),(-140,160,32),(-140,62,30),(-238,62,33),(-238,200,30),(34,200,90),(84,189,90),(238,189,30),(238,-138,38),(118,-138,40),(94,-114,40),(-8,-114,40),(-42,-168,40),(-170,-168,33),(-170,-46,31),(-240,-46,31),(-240,-201,32),(27,-201,32),(27,-72,40),(-25,-30,40)]
START=(-25,78)
def plan(step=.5):
    n=len(V); segs=[]; cur=START
    out=[]
    def line(a,b):
        L=dist(a,b); k=max(1,round(L/step))
        for i in range(k): out.append((a[0]+(b[0]-a[0])*i/k,a[1]+(b[1]-a[1])*i/k))
    for i in range(n):
        x,z,r=V[i]; p=V[i-1][:2] if i else START; q=V[i+1][:2] if i+1<n else START
        a=(x-p[0],z-p[1]); b=(q[0]-x,q[1]-z); la,lb=hypot(*a),hypot(*b); a=(a[0]/la,a[1]/la); b=(b[0]/lb,b[1]/lb)
        cr=a[0]*b[1]-a[1]*b[0]; t=atan2(cr,a[0]*b[0]+a[1]*b[1]); cut=r*tan(abs(t)/2)
        s=(x-a[0]*cut,z-a[1]*cut); line(cur,s); sg=1 if t>0 else -1; c=(s[0]-a[1]*r*sg,s[1]+a[0]*r*sg); k=max(1,round(r*abs(t)/step))
        for j in range(k):
            w=t*j/k; dx,dz=s[0]-c[0],s[1]-c[1]; out.append((c[0]+dx*cos(w)-dz*sin(w),c[1]+dx*sin(w)+dz*cos(w)))
        cur=(x+b[0]*cut,z+b[1]*cut)
    line(cur,START); return out
F=plan(); A=[0.]
for i in range(1,len(F)+1): A.append(A[-1]+dist(F[i-1],F[i%len(F)]))
FLAT=A[-1]
def at(x,z,lo=0,hi=1e9): return min((dist(F[i],(x,z)),A[i]) for i in range(len(F)) if lo<=A[i]<=hi)[1]
K={}
K['climb1']=at(-196,62); K['sill']=at(-196,200); K['hole']=at(20,200); K['bridge1']=at(88,189); K['bridge']=at(122,189); K['bridge2']=at(156,189); K['down1']=at(227,184); K['floor2']=at(238,22); K['door2']=at(238,6)
K['basket']=at(170,-138); K['door3']=at(48,-114); K['bed1']=at(-60,-168); K['bed2']=at(-130,-168)
K['climb2']=at(-170,-105); K['shelf']=at(-240,-162); K['lip']=at(-136,-201); K['land']=at(-56,-201); K['down2']=at(16,-196); K['over']=at(27,-114); K['door4']=at(-25,6,2000); K['floor3']=at(-25,22,2000)
KEYS=[(0,LOW),(K['climb1'],LOW),(K['sill'],SILL),(K['bridge1'],COUNTER),(K['bridge'],COUNTER+5.5),(K['bridge2'],COUNTER),(K['down1'],COUNTER),(K['floor2'],LOW),(K['climb2'],LOW),(K['shelf'],SHELF),(K['lip'],SHELF),((K['lip']+K['land'])/2,23.),(K['land'],DRESSER),(K['down2'],DRESSER),(K['floor3'],LOW),(FLAT,LOW)]
def height(d):
    for (a,p),(b,q) in zip(KEYS,KEYS[1:]):
        if a<=d<=b:
            t=(d-a)/(b-a)
            if p==q: return p
            if b-a<50: return p+(q-p)*(t*t*(3-2*t))
            e=min(.16,18/(b-a)); m=1/(1-e) # straight, with round ends
            return p+(q-p)*(m*t*t/(2*e) if t<e else 1-m*(1-t)**2/(2*e) if t>1-e else m*(t-e/2))
    return LOW
S=[(x,height(A[i]),z) for i,(x,z) in enumerate(F)]
if __name__=='__main__':
    acc=[0]
    for i in range(1,len(S)+1): acc.append(acc[-1]+dist(S[i-1],S[i%len(S)]))
    print('length',round(acc[-1]),{k:round(v) for k,v in K.items()},'steepest',max(abs(S[i+1][1]-S[i][1])/max(dist(F[i],F[i+1]),.1) for i in range(len(S)-1) if not K['lip']<A[i]<K['land']))
    from PIL import Image,ImageDraw
    im=Image.new('RGB',(1100,960),'white'); d=ImageDraw.Draw(im); f=lambda x,z:((x+262)*2.1,(z+222)*2.1)
    for a,b in (((-255,-215),(255,215)),((17,9),(23,215)),((-255,3),(255,9)),((45,-215),(51,3))): d.rectangle([*f(*a),*f(*b)],outline='black',width=2)
    for i in range(0,len(S),4):
        c=int(S[i][1]*6); x,y=f(S[i][0],S[i][2]); d.ellipse([x-22,y-22,x+22,y+22],fill=(c,120,255-c))
    for i in range(0,len(S),100): d.text(f(S[i][0],S[i][2]),f'{A[i]:.0f}',fill='white')
    im.save('wp/plan.png')
