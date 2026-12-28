"""The road and the ground of Whiplash Bay. python3 bayshape.py draws both."""
from math import *
import numpy as np
# Where the road goes. The sea is at 0.
P=[(120,1.7,160),(60,1.6,161),(0,1.5,161),(-58,1.6,156),(-108,2.2,136),(-146,2.7,98),(-172,2.8,50),(-160,2.8,4),(-184,2.8,-42),(-172,3.4,-92),(-136,6,-128),(-92,10.5,-146),(-44,15,-150),(6,19,-146),(56,23,-136),(100,26.5,-112),(121,28,-72),(121,26,-38),(121,23,0),(121,20.3,28),(100,17.8,60),(56,14.8,66),(12,12.2,64),(-32,9.4,60),(-68,6.6,68),(-81,5.2,91),(-67,4.0,113),(-32,3.4,121),(14,3,119),(64,2.8,114),(112,2.6,100),(156,2.3,76),(200,2.1,80),(216,2,116),(186,1.8,152)]
BIG=16           # the road jumps from this point to the next
SEA=0.0; STEP=3.0
X0,X1,Z0,Z1=-261,261,-225,225
PEAK=(38.0,-42.0); CRATER=15.0; TOP=62.0
EDGE=10.5        # from the middle of the road to the outside of its wall
# Metres along the road that stand on stilts over the lagoon.
PIER=(300.0,512.0)
def handles():
    n=len(P);H=[]
    for i in range(n):
        a,b,c=P[i-1],P[i],P[(i+1)%n]; t=[c[j]-a[j] for j in range(3)]; L=sqrt(sum(x*x for x in t))
        di=dist(a,b);do=dist(b,c); H.append(([-x/L*di/3 for x in t],[x/L*do/3 for x in t]))
    # dead straight across the big jump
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
def smooth(a,b,x): t=np.clip((x-a)/(b-a),0,1); return t*t*(3-2*t)
# The coast, as how far it is from the middle at each angle, and a lagoon bitten out of the west.
def coast(x,z):
    """About how many metres inland, below 0 at sea."""
    a=np.arctan2(z/.84,x); r=np.hypot(x,z/.84)
    edge=228+9*np.sin(3*a+1)+6*np.sin(5*a+.4)+3*np.sin(11*a)
    inland=edge-r
    lagoon=np.hypot((x+196)/1.0,(z-14)/1.32)-84
    return np.minimum(inland,lagoon)
def noise(x,z): return .5*np.sin(x*.071+1)*np.cos(z*.063)+.3*np.sin(x*.13+z*.09)+.2*np.sin(z*.21-x*.17+2)
def wild(x,z):
    """The ground before the road was built."""
    c=coast(x,z); h=np.where(c>0,np.minimum(c*.09,1.5),np.maximum(c*.12,-4.2))
    h=h+smooth(26,70,c)*(2.2+2.0*noise(x,z)); far=np.hypot(x-PEAK[0],z-PEAK[1]); a=np.arctan2(z-PEAK[1],x-PEAK[0])
    foot=112+10*np.sin(3*a+.6)+6*np.sin(7*a); t=np.clip((foot-far)/(foot-CRATER),0,1); cone=TOP*(.45*t+.55*t**2.1)*(1+.035*np.sin(9*a+far*.05))
    cone=np.where(far<CRATER,TOP-17*np.sqrt(np.clip(1-(far/CRATER)**2,0,1)),cone)
    return h+cone*smooth(2,40,c)
SP=np.array(S); OFF=ACC[:-1]
# The lava that runs down the east side, under the big jump and into the sea.
JUMP_X=121.0; RIVER_Z=-55.0; RIVER_HALF=7.5; RIVER_EDGE=3.0
def river(x,z):
    """How far from the middle of the lava, which starts at the crater."""
    zz=RIVER_Z+5*np.sin((x-JUMP_X)*.05)*smooth(0,30,np.abs(x-JUMP_X))+(PEAK[1]-RIVER_Z)*smooth(100,55,x)
    return np.where(x>PEAK[0]+8,np.abs(z-zz),99.)
def ground(x,z,dry=False):
    x=np.asarray(x,float); z=np.asarray(z,float); h=wild(x,z); shape=h.shape; q=np.stack([x.ravel(),z.ravel()],1); h=h.ravel()
    ok=~((OFF>PIER[0])&(OFF<PIER[1])); A=SP[ok][::4]; d=np.sqrt(((q[:,None,:]-A[None,:,[0,2]])**2).sum(2)); m=d.min(1); w=np.exp(-(d-m[:,None])/3.0); road=(w*A[None,:,1]).sum(1)/w.sum(1)
    gap=np.abs(h-road); wide=np.maximum(9,gap*1.75); f=1-smooth(0,1,(m-EDGE-3.2)/wide)
    h=h*(1-f)+(road-.12)*f; h=h-1.05*(1-smooth(EDGE+.2,EDGE+2.6,m))
    # no puddle inside the last bend
    dry_=1-smooth(30,46,np.hypot(q[:,0]-172,q[:,1]-146)); h=np.where(h<1.3,h+(np.maximum(h,1.3)-h)*dry_*(m>EDGE+2.6),h)
    # nothing of the island under the pier
    pier=SP[(OFF>PIER[0]+16)&(OFF<PIER[1]-16)][::4]; mp=np.sqrt(((q[:,None,:]-pier[None,:,[0,2]])**2).sum(2)).min(1); h=np.minimum(h,np.where(mp<16,-1.6,99))
    # the bed of the lava is cut out last, through everything
    if dry: return h.reshape(shape)
    r=river(q[:,0],q[:,1]); bed=np.interp(q[:,0],LAVA_X,LAVA_Y)-2.2; cut=1-smooth(RIVER_HALF,RIVER_HALF+RIVER_EDGE,r)*(q[:,0]>PEAK[0]+8); cut=np.where(r>90,0,cut); h=np.where(cut>0,np.minimum(h,h*(1-cut)+bed*cut),h)
    return h.reshape(shape)
# How high the lava stands: a little below the lower of its banks, and never uphill.
LAVA_X=np.arange(PEAK[0]+9,206,4.0)
def river_z(x): return RIVER_Z+5*np.sin((x-JUMP_X)*.05)*smooth(0,30,np.abs(x-JUMP_X))+(PEAK[1]-RIVER_Z)*smooth(100,55,x)
_banks=np.array([ground(LAVA_X,river_z(LAVA_X)+q,True) for q in(-11,-9.5,9.5,11)]); _under=np.abs(LAVA_X-JUMP_X)<EDGE+4
LAVA_Y=np.minimum.accumulate(np.minimum(_banks.min(0)-.9,np.where(LAVA_X>JUMP_X-14,16.5,99))); LAVA_Y=np.minimum(LAVA_Y,TOP-8.1)
def grid():
    xs=np.arange(X0,X1+.1,STEP); zs=np.arange(Z0,Z1+.1,STEP); X,Z=np.meshgrid(xs,zs); return xs,zs,ground(X,Z)
if __name__=='__main__':
    n=len(S);print('length',round(LEN)); worst=[]
    for i in range(n):
        a,b,c=[(S[(i+d)%n][0],S[(i+d)%n][2]) for d in(-8,0,8)]
        A=abs((b[0]-a[0])*(c[1]-a[1])-(c[0]-a[0])*(b[1]-a[1]))/2; r=dist(a,b)*dist(b,c)*dist(a,c)/(4*A) if A>1e-6 else 1e9
        g=(S[(i+1)%n][1]-S[i][1])/dist((S[i][0],S[i][2]),(S[(i+1)%n][0],S[(i+1)%n][2])); worst.append((r,i//40,abs(g)))
    print('tightest',[(round(r),k) for r,k,_ in sorted(worst)[:200:16]],'steepest',round(max(w[2] for w in worst),2))
    print([(i,round(float(ACC[i*40]))) for i in range(len(P))])
    xs,zs,H=grid(); print(H.shape,H.min(),H.max())
    from PIL import Image,ImageDraw
    c=np.zeros(H.shape+(3,)); gy,gx=np.gradient(H,STEP); lit=np.clip(1-.55*gx-.35*gy,.35,1.5)[...,None]
    base=np.where((H<0)[...,None],[60,170,190],np.where((H<2.2)[...,None],[235,215,160],np.where((H<32)[...,None],[80,150,70],[95,80,80]))); X,Z=np.meshgrid(xs,zs); base=np.where((river(X,Z)<RIVER_HALF)[...,None]&(H>0)[...,None],[250,110,20],base)
    im=Image.fromarray(np.clip(base*lit,0,255).astype('uint8')).resize((len(xs)*7,len(zs)*7)); d=ImageDraw.Draw(im); f=lambda s:((s[0]-X0)/STEP*7,(s[2]-Z0)/STEP*7); d.line([f(s) for s in S+S[:1]],fill='grey',width=46)
    for i,p in enumerate(P): d.text(f(p),f'{i} y{p[1]} d{ACC[i*40]:.0f}',fill='red')
    im.save('../wp/bay.png')
