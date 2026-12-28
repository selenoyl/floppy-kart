"""The road and the ground of Lunar Impact. python3 moonshape.py draws both."""
from math import *
import numpy as np
P=[(40,3,167),(-20,3,167),(-78,3.5,162),(-128,5,144),(-168,8.5,114),(-196,5,74),(-208,9,30),(-203,8,-14),(-172,2.5,-46),(-128,-5,-42),(-92,-6.5,-14),(-56,-4.5,-26),(-44,1.5,-70),(-46,8,-118),(-22,13,-160),(24,16,-182),(74,18,-184),(124,20,-172),(160,22,-142),(172,23.5,-98),
(172,23,2),(166,19.5,40),(140,16.5,58),(94,14,54),(46,11.5,53),(18,9.5,80),(45,8,108),(82,7,110),(121,6,108),(150,4.6,137),(121,3.4,167),(80,3,168)]
BIG=19           # the road jumps between this point and the next
STEP=3.0
X0,X1,Z0,Z1=-261,261,-231,261
EDGE=10.5        # from the middle of the road to the outside of its wall
BOWL=(-118.0,-22.0); BOWL_R=66.0
def handles():
    n=len(P);H=[]
    for i in range(n):
        a,b,c=P[i-1],P[i],P[(i+1)%n]; t=[c[j]-a[j] for j in range(3)]; L=sqrt(sum(x*x for x in t))
        di=dist(a,b);do=dist(b,c); H.append(([-x/L*di/3 for x in t],[x/L*do/3 for x in t]))
    a,b=P[BIG],P[BIG+1]; L=dist(a,b); u=[(b[j]-a[j])/L for j in range(3)]
    for i in (BIG,BIG+1):
        back,out=[sqrt(sum(x*x for x in h)) for h in H[i]]; H[i]=([-x*back for x in u],[x*out for x in u])
    return H
def sample(m=40):
    H=handles();n=len(P);S=[]
    for i in range(n):
        p0=P[i];p3=P[(i+1)%n];p1=[p0[j]+H[i][1][j] for j in range(3)];p2=[p3[j]+H[(i+1)%n][0][j] for j in range(3)]
        for s in range(m):
            t=s/m;u=1-t;S.append(tuple(u**3*p0[j]+3*u*u*t*p1[j]+3*u*t*t*p2[j]+t**3*p3[j] for j in range(3)))
    return S
S=sample(); ACC=np.r_[0,np.cumsum([dist(S[i],S[(i+1)%len(S)]) for i in range(len(S))])]; LEN=float(ACC[-1])
def at_point(i): return float(ACC[i*40])
def smooth(a,b,x): t=np.clip((x-a)/(b-a),0,1); return t*t*(3-2*t)
def noise(x,z): return .5*np.sin(x*.047+1)*np.cos(z*.041)+.3*np.sin(x*.093+z*.07)+.2*np.sin(z*.16-x*.13+2)
SP=np.array(S); OFF=ACC[:-1]
def off_road(x,z):
    q=np.stack([np.ravel(x),np.ravel(z)],1).astype(float); return np.sqrt(((q[:,None,:]-SP[None,::4,[0,2]])**2).sum(2)).min(1).reshape(np.shape(x))
# Craters: where, how wide, how deep. None of them reaches the road.
def pick():
    rng=np.random.default_rng(11); out=[]
    for r in [30,26,24,22,20,18,17,16,15,14,14,13,12,12,11,11,10,10,10,9,9,9,9,9,8,8,8,8,8,8]:
        for _ in range(400):
            x,z=rng.uniform(-235,235),rng.uniform(-205,230)
            if off_road(np.array([x]),np.array([z]))[0]<r*1.35+EDGE+5: continue
            if hypot(x-BOWL[0],z-BOWL[1])<BOWL_R+r+12 or (x>RIFT_FROM-30-r and abs(z-RIFT_Z)<34+r): continue
            if any(hypot(x-a,z-b)<(r+c)*1.35 for a,b,c in out) or any(hypot(x-a,z-b)<r+c for a,b,c in KEEP_FLAT): continue
            out.append((x,z,float(r))); break
    return out
# Room for what stands there: the base, the launch pad, the landing pad, the golfer.
KEEP_FLAT=[(20,206,30),(-45,206,30),(72,-38,34),(-95,196,24),(90,199,28),(-20,128,18),(70,20,14)]
# A crack in the ground, full of something warm, under the big jump.
RIFT_Z=-61.0; RIFT_FROM=112.0; RIFT_TO=226.0; RIFT_HALF=11.5; RIFT_EDGE=6.0; FONDUE=6.0
def rift(x,z): return np.hypot(x-np.clip(x,RIFT_FROM,RIFT_TO),z-rift_z(x))
def rift_z(x): return RIFT_Z+7*np.sin((x-172)*.045)*smooth(0,30,np.abs(x-172))
CRATERS=pick()
def ring(d,r,deep):
    """A crater: a bowl, and what was thrown out of it all around."""
    t=d/r; return np.where(t<1,-deep+(deep*1.28)*t**2.6,deep*.28*np.exp(-(t-1)*3.2)*np.clip(1.6-t*.35,0,1))
def wild(x,z):
    h=5+3.2*noise(x,z)+10*smooth(-60,-190,z)*smooth(-120,-10,x)+9*smooth(40,-60,z)*smooth(40,150,x)
    for a,b,r in CRATERS: h=h+ring(np.hypot(x-a,z-b),r,r*.3)
    d=np.hypot(x-BOWL[0],z-BOWL[1]); w=smooth(BOWL_R*1.7,BOWL_R*1.05,d); h=h*(1-w)+6*w; h=h+ring(d,BOWL_R,12.5)
    for a,b,r in KEEP_FLAT:
        w=1-smooth(r*.8,r*1.25,np.hypot(x-a,z-b)); h=h*(1-w)+flat_at(a,b)*w
    return h
def flat_at(a,b): return FLATS.setdefault((a,b),float(np.interp(0,[0],[SP[np.hypot(SP[:,0]-a,SP[:,2]-b).argmin()][1]]))-.3)
FLATS={(72,-38):11.0}
def ground(x,z,whole=False):
    x=np.asarray(x,float); z=np.asarray(z,float); h=wild(x,z); shape=h.shape; q=np.stack([x.ravel(),z.ravel()],1); h=h.ravel()
    A=SP[::4]; d=np.sqrt(((q[:,None,:]-A[None,:,[0,2]])**2).sum(2)); m=d.min(1); w=np.exp(-(d-m[:,None])/3.0); road=(w*A[None,:,1]).sum(1)/w.sum(1)
    gap=np.abs(h-road); wide=np.maximum(9,gap*1.75); f=1-smooth(0,1,(m-EDGE-3.2)/wide)
    h=h*(1-f)+(road-.12)*f; h=h-1.05*(1-smooth(EDGE+.2,EDGE+2.6,m))
    # flat at the very edge, where the rest of the moon takes over
    e=np.minimum(np.minimum(q[:,0]-X0,X1-q[:,0]),np.minimum(q[:,1]-Z0,Z1-q[:,1])); h=h*smooth(0,26,e)
    if whole: return h.reshape(shape)
    r=rift(q[:,0],q[:,1]); cut=1-smooth(RIFT_HALF,RIFT_HALF+RIFT_EDGE,r); h=np.where(cut>0,h*(1-cut)+np.minimum(h,FONDUE-3)*cut,h)
    return h.reshape(shape)
def grid():
    xs=np.arange(X0,X1+.1,STEP); zs=np.arange(Z0,Z1+.1,STEP); X,Z=np.meshgrid(xs,zs); return xs,zs,ground(X,Z)
if __name__=='__main__':
    n=len(S);print('length',round(LEN)); worst=[]
    for i in range(n):
        a,b,c=[(S[(i+d)%n][0],S[(i+d)%n][2]) for d in(-8,0,8)]
        A=abs((b[0]-a[0])*(c[1]-a[1])-(c[0]-a[0])*(b[1]-a[1]))/2; r=dist(a,b)*dist(b,c)*dist(a,c)/(4*A) if A>1e-6 else 1e9
        g=(S[(i+1)%n][1]-S[i][1])/dist((S[i][0],S[i][2]),(S[(i+1)%n][0],S[(i+1)%n][2])); worst.append((r,i//40,abs(g)))
    print('tightest',[(round(r),k) for r,k,_ in sorted(worst)[:200:16]],'steepest',round(max(w[2] for w in worst),2))
    print([(i,round(at_point(i))) for i in range(len(P))])
    xs,zs,H=grid(); print(H.shape,H.min(),H.max())
    from PIL import Image,ImageDraw
    gy,gx=np.gradient(H,STEP); lit=np.clip(1-.8*gx-.5*gy,.25,1.7)[...,None]; X,Z=np.meshgrid(xs,zs)
    base=np.full(H.shape+(3,),150.); base[(rift(X,Z)<RIFT_HALF+2)&(H<FONDUE)]=[250,200,40]
    im=Image.fromarray(np.clip(base*lit,0,255).astype('uint8')).resize((len(xs)*6,len(zs)*6)); d=ImageDraw.Draw(im); f=lambda s:((s[0]-X0)/STEP*6,(s[2]-Z0)/STEP*6); d.line([f(s) for s in S+S[:1]],fill='#556',width=40)
    for a,b,r in KEEP_FLAT: d.ellipse([*f((a-r,0,b-r)),*f((a+r,0,b+r))],outline='cyan')
    for i,p in enumerate(P): d.text(f(p),f'{i} y{p[1]} d{at_point(i):.0f}',fill='red')
    im.save('../wp/moon.png')
