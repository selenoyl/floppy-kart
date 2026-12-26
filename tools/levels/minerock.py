# Carves the caves of Crumple Mine out of a block of numbers, turns their walls into a mesh and works out how
# lamps, crystals and the sky light them. Writes rock.bin (for bakerock.gd) and rock.npz (for gen_mine.py).
import numpy as np, struct, sys, os, bisect
from math import *
here=os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0,here)
import mineshape as ms
S=np.array(ms.sample()); acc=np.concatenate([[0],np.cumsum(np.linalg.norm(np.roll(S,-1,0)-S,axis=1))]); LEN=acc[-1]
JF,JT=ms.at(ms.LIP),ms.at(ms.LAND)
def on(d,side=0,up=0):
    d%=LEN; i=min(bisect.bisect_right(acc,d)-1,len(S)-1); a,b=S[i],S[(i+1)%len(S)]; f=(d-acc[i])/(acc[i+1]-acc[i]); p=a+(b-a)*f
    dx,dz=b[0]-a[0],b[2]-a[2]; h=hypot(dx,dz) or 1; return np.array((p[0]-dz/h*side,p[1]+up,p[2]+dx/h*side)),atan2(-dx,-dz)*180/pi
# the rails, straight and sloping, each from where the carts come out to where they go
def crossing(a,b,lo,hi):
    best=None
    for d in np.arange(lo,hi,.5):
        p,_=on(d); t=((p[0]-a[0])*(b[0]-a[0])+(p[2]-a[1])*(b[1]-a[1]))/((b[0]-a[0])**2+(b[1]-a[1])**2); q=(a[0]+(b[0]-a[0])*t,a[1]+(b[1]-a[1])*t); e=hypot(p[0]-q[0],p[2]-q[1])
        if best is None or e<best[0]: best=(e,d,t,p[1])
    return best
MOUTH=14.0 # rails lie level with the road this far to either side of its middle
def lay(a,b,ranges,ya=None,yb=None):
    a,b=np.array(a),np.array(b); w=b-a; pts=[]; ds=[]
    for lo,hi in ranges:
        _,d,t,y=crossing(a,b,lo,hi); ds.append(d); side=[]
        for g in(-1,1):
            best=min(np.arange(d-34,d+34,.25),key=lambda e:abs((on(e,g*MOUTH)[0][0]-a[0])*w[1]-(on(e,g*MOUTH)[0][2]-a[1])*w[0])); p=on(best,g*MOUTH)[0]; side.append((float(np.dot((p[0]-a[0],p[2]-a[1]),w)/np.dot(w,w)),p,best,g))
        side.sort(key=lambda q:q[0]); pts+=side
    P0=[q[1] for q in pts]
    if ya is None: # goes on as steeply as the long bit between the two crossings
        m=(P0[2][1]-P0[1][1])/(pts[2][0]-pts[1][0]); ya=P0[0][1]-m*pts[0][0]; yb=P0[-1][1]+m*(1-pts[-1][0])
    return [np.array((a[0],ya,a[1]))]+P0+[np.array((b[0],yb,b[1]))],ds,pts
RAIL1,_d1,MOUTHS1=lay((146,40),(-140,14),((670,790),(430,520)))
RAIL2,_d2,MOUTHS2=lay((300,-16),(172,2),((960,1040),),59.5,54.2)
CROSS=[(_d1[0],0),(_d1[1],0),(_d2[0],1)]
if __name__=='__main__': print('len',LEN,'jump',JF,JT,'crossings',CROSS,'rail1',RAIL1,'rail2',RAIL2)
C=3.0; O=np.array((-309.0,-15.0,-261.0)); N=(207,56,183)
rng=np.random.default_rng(5)
def noise(x,y,z,size,seed):
    r=np.random.default_rng(seed); G=r.random((48,48,48)).astype(np.float32)*2-1
    a=[x/size,y/size,z/size]; i=[np.floor(q).astype(np.int32) for q in a]; f=[(q-j).astype(np.float32) for q,j in zip(a,i)]; f=[q*q*(3-2*q) for q in f]; out=0
    for u in(0,1):
        for v in(0,1):
            for w in(0,1): out=out+G[(i[0]+u)%48,(i[1]+v)%48,(i[2]+w)%48]*(f[0] if u else 1-f[0])*(f[1] if v else 1-f[1])*(f[2] if w else 1-f[2])
    return out
def rbox(x,y,hw,h,r):  # an arch: flat floor at y=0, round shoulders. negative inside
    qx=np.abs(x)-(hw-r); qy=y-(h-r); top=np.hypot(np.maximum(qx,0),np.maximum(qy,0))+np.minimum(np.maximum(qx,qy),0)-r
    return np.maximum(top,-y)
CAVES=dict( # centre x,z, half sizes, floor (at the centre, slope in x and z), ceiling
  yard=(-80,206,152,57,-.1,0,0,36), crystal=(-196,90,86,64,8,0.02,-.02,54), works=(186,-8,94,114,48,0.0,-.055,93), gallery=(16,-158,74,54,87,0,0,124))
def cave_floor(n,x,z): c=CAVES[n]; return c[4]+c[5]*(x-c[0])+c[6]*(z-c[1])
GATE=[(0,30),(0,128)]
TRESTLE=[(415,800),(285,400),(1050,1225),(1240,1700),(1740,2130)]
def is_trestle(d): return any(a<=d<=b for a,b in TRESTLE)
def build():
    gx,gy,gz=np.meshgrid(*[(O[i]+np.arange(N[i])*C).astype(np.float32) for i in range(3)],indexing='ij')
    n1=noise(gx,gy,gz,26,1)*.65+noise(gx,gy,gz,11,2)*.35; n2=noise(gx,gy*2.2,gz,17,3); nf=noise(gx,gy*0,gz,19,4)
    void=np.full(N,60.0,np.float32)
    for name,(cx,cz,rx,rz,f,sx,sz,top) in CAVES.items():
        fl=cave_floor(name,gx,gz)+nf*(.25 if name=='yard' else 1.4); up=np.clip((gy-fl)/(top-fl),0,1.5); shrink=1-.45*up**2.4
        ang=np.arctan2(gz-cz,gx-cx); r=np.hypot((gx-cx)/(rx*shrink+.01),(gz-cz)/(rz*shrink+.01)); d=np.maximum((r-1)*min(rx,rz)*shrink+n1*7*np.clip(up*4,0,1),np.maximum(fl-gy,gy-top+n1*5)); void=np.minimum(void,d)
    r=np.hypot(gx,gz); lay=noise(gx*.35,gy,gz*.35,9,7); R=np.where(gy<112,ms.SHAFT,ms.SHAFT-46*np.clip((gy-112)/22,0,1)**.8)+2.5+n1*3.5+np.round(lay*2)*1.4
    void=np.minimum(void,np.maximum(r-R,-5+nf*.6-gy))
    t=np.clip(gz,GATE[0][1],GATE[1][1]); void=np.minimum(void,np.maximum(rbox(np.hypot(gx,gz-t)+n1*2,gy+1.0,21.5-(t-30)*.05,28-(t-30)*.06+n1*2,9),-.7-gy))
    fill=np.full(N,-60.0,np.float32); must=np.full(N,60.0,np.float32); wide=np.full(N,60.0,np.float32)
    def near(a,b,m,below,above):
        lo=np.minimum(a,b)-(m,below,m); hi=np.maximum(a,b)+(m,above,m); i0=np.maximum(np.floor((lo-O)/C).astype(int),0); i1=np.minimum(np.ceil((hi-O)/C).astype(int)+1,N); return tuple(slice(p,q) for p,q in zip(i0,i1))
    def along(a,b,s):
        ax,az=b[0]-a[0],b[2]-a[2]; L=ax*ax+az*az or 1; t=np.clip(((gx[s]-a[0])*ax+(gz[s]-a[2])*az)/L,0,1); return np.hypot(gx[s]-a[0]-ax*t,gz[s]-a[2]-az*t),gy[s]-(a[1]+(b[1]-a[1])*t)
    ds=[d for d in np.arange(0,LEN,3.0) if not JF+2<d<JT-6]
    for d in ds:
        a,b=on(d)[0],on(d+3)[0]
        if JF-2<d<JF+2: b=on(JF)[0]
        s=near(a,b,20,6,20); lat,y=along(a,b,s); must[s]=np.minimum(must[s],rbox(lat,y+.45,13.6,11.6,4.5)); wide[s]=np.minimum(wide[s],rbox(lat,y+.45,15.6,13.2,5.5)+n1[s]*1.9-np.maximum(n2[s],0)*1.5)
        wide[s]=np.maximum(wide[s],-(y+.45))
        if not is_trestle(d): s=near(a,b,45,36,2); lat,y=along(a,b,s); fill[s]=np.maximum(fill[s],-(y+.45)-np.maximum(lat-13.2+n1[s]*1.2,0)*.9)
    for a,b,hw in[(p,q,3.7) for p,q in zip(RAIL1,RAIL1[1:])]+[(p,q,3.5) for p,q in zip(RAIL2,RAIL2[1:])]:
        n=int(np.linalg.norm(b-a)/3)
        for i in range(n):
            p,q=a+(b-a)*i/n,a+(b-a)*(i+1)/n; s=near(p,q,9,5,10); lat,y=along(p,q,s); must[s]=np.minimum(must[s],rbox(lat,y+.35,hw,6.2,2.2))
    void=np.maximum(np.minimum(void,wide),np.minimum(fill,3.0)); void=np.minimum(void,must)
    # A shell of rock all round, but open at the top of the shaft.
    void[0]=void[-1]=9; void[:,0]=9; void[:,:,0]=void[:,:,-1]=9
    return void
def nets(F):
    inside=F<0; nx,ny,nz=F.shape
    pos=np.zeros((nx-1,ny-1,nz-1,3),np.float32); cnt=np.zeros((nx-1,ny-1,nz-1),np.float32)
    corner=[(i,j,k) for i in(0,1) for j in(0,1) for k in(0,1)]
    def cut(o): return F[o[0]:nx-1+o[0],o[1]:ny-1+o[1],o[2]:nz-1+o[2]]
    for a in corner:
        for ax in range(3):
            if a[ax]: continue
            b=list(a); b[ax]=1; fa,fb=cut(a),cut(b); m=(fa<0)!=(fb<0); t=np.where(m,fa/np.where(m,fa-fb,1),0)
            for q in range(3): pos[...,q]+=m*((a[q]+t) if q==ax else a[q])
            cnt+=m
    has=cnt>0; idx=np.full(cnt.shape,-1,np.int32); idx[has]=np.arange(has.sum()); cell=np.argwhere(has); V=(cell+pos[has]/cnt[has][:,None])*C+O
    T=[]
    for ax in range(3):
        u,v=[(1,2),(2,0),(0,1)][ax]
        sl0=[slice(None)]*3; sl1=[slice(None)]*3; sl0[ax]=slice(0,-1); sl1[ax]=slice(1,None); A,B=inside[tuple(sl0)],inside[tuple(sl1)]
        e=np.argwhere(A!=B); e=e[(e[:,u]>0)&(e[:,v]>0)&(e[:,u]<F.shape[u]-1)&(e[:,v]<F.shape[v]-1)]; flip=A[tuple(e.T)]
        q=[]
        for du,dv in((0,0),(1,0),(1,1),(0,1)): w=e.copy(); w[:,u]-=du; w[:,v]-=dv; q.append(idx[tuple(w.T)])
        q=np.stack(q,1); q[flip]=q[flip][:,::-1]; T.append(q)
    return V.astype(np.float32),np.concatenate(T)
def sampler(F):
    def f(p):
        a=(np.asarray(p,np.float32)-O)/C; i=np.clip(np.floor(a).astype(int),0,np.array(N)-2); t=np.clip(a-i,0,1); out=0
        for u in(0,1):
            for v in(0,1):
                for w in(0,1): out=out+F[i[...,0]+u,i[...,1]+v,i[...,2]+w]*(t[...,0] if u else 1-t[...,0])*(t[...,1] if v else 1-t[...,1])*(t[...,2] if w else 1-t[...,2])
        return out
    return f
def grad(f,p,e=1.5): return np.stack([f(p+np.eye(3)[i]*e)-f(p-np.eye(3)[i]*e) for i in range(3)],-1)
LAMP_GAP=27.0
def lamps(f):
    out=[]; k=0
    for j in range(int(LEN//LAMP_GAP)+1):
        d=j*LAMP_GAP+6
        if d>LEN-8 or JF-6<d<JT+3 or any(abs(d-c)<9 for c,_ in CROSS): continue
        roof=next((u for u in np.arange(6,40,1.0) if f(on(d,0,u)[0])>0),40); w=[next((s for s in np.arange(11,30,1.0) if f(on(d,s*g,5)[0])>0),30) for g in(-1,1)]
        kind='frame' if roof<15 and max(w)<18 and not is_trestle(d) else 'post'; side=0
        if kind=='post':
            k+=1; side=1 if k%2 else -1
            r=np.hypot(*on(d)[0][[0,2]])
            if r<76 and is_trestle(d): side=1 if np.hypot(*on(d,5)[0][[0,2]])>r else -1
        out.append((d,kind,side,on(d,side*8.6,5.6 if side else 7.2)[0]))
    return out
COLORS=[(.15,.85,1.0),(.85,.25,1.0),(.2,1.0,.55),(1.0,.35,.55),(.35,.45,1.0)]
def crystals(f,V,G):
    r=np.random.default_rng(11); road=np.array([on(d)[0] for d in np.arange(0,LEN,3) if not JF+3<d<JT-3]); out=[]; taken=[]
    def ok(p,tip,k):
        for q in(p,(p+tip)/2,tip):
            d=np.hypot(road[:,0]-q[0],road[:,2]-q[2]); y=q[1]-road[:,1]
            if np.any((d<13.0+k*.4)&(y>-3-k*.3)&(y<10+k*.4)): return False
        for a,b in[*zip(RAIL1,RAIL1[1:]),*zip(RAIL2,RAIL2[1:])]:
            t=np.clip(np.dot((p+tip)/2-a,b-a)/np.dot(b-a,b-a),0,1)
            if np.linalg.norm(a+(b-a)*t-(p+tip)/2)<7+k: return False
        return hypot(p[0],p[2]-(-6))>30 or p[1]>112
    def cluster(p,n,k,c,many):
        for _ in range(many):
            w=n+r.normal(0,.42,3); w/=np.linalg.norm(w); h=k*r.uniform(.5,1.15); a=np.cross(w,(0,1,.01)); q=p+a/np.linalg.norm(a)*r.uniform(-.35,.35)*k*.6+np.cross(w,a)*r.uniform(-.25,.25)*k*.5
            out.append((q-w*.12*h,w,h,h*r.uniform(.13,.2),c))
    def scatter(count,box,size,colors,gap,up=(-1,.75)):
        lo,hi=np.array(box[0]),np.array(box[1]); pick=np.where(np.all((V>lo)&(V<hi),1)&(G[:,1]>up[0])&(G[:,1]<up[1]))[0]; done=0
        for i in r.permutation(pick):
            p,n=V[i],G[i]; k=r.uniform(*size)
            if any(np.linalg.norm(p-q)<gap+e*.6 for q,e in taken) or not ok(p,p+n*k*1.2,k) or f(p+n*k*.9)>-1: continue
            taken.append((p,k)); cluster(p,n,k,colors[r.integers(len(colors))],r.integers(3,7)); done+=1
            if done>=count: break
        return done
    print('crystals',scatter(14,((-262,4,44),(-135,22,142)),(11,20),COLORS[:2]+COLORS[4:],17,(.8,1.01)),scatter(46,((-285,4,25),(-108,60,155)),(3,7.5),COLORS[:2]+COLORS[4:],9,(-1,1.01)),
      scatter(26,((-80,4,-80),(80,112,80)),(4,8),COLORS,17),scatter(12,((94,45,-125),(280,95,105)),(3,7),COLORS[2:4],24),scatter(20,((-60,86,-212),(92,124,-100)),(3,7),COLORS[1:4],14,(-1,1.01)),scatter(9,((-235,-1,150),(75,36,265)),(2.5,5),COLORS[:1],30),
      scatter(26,((-300,0,-240),(300,120,270)),(2,4.5),COLORS,30))
    return out,taken
def light_at(P,L,K): # for things that face every way
    P=np.asarray(P,float).reshape(-1,3); warm=np.zeros(len(P)); rgb=np.zeros((len(P),3))
    for (d,kind,side,p) in L: r=np.linalg.norm(P-p,axis=1); warm+=1.1/(1+(r/8.5)**2)*np.clip(1-r/44,0,1)
    for p,axis,h,rad,c in K: r=np.linalg.norm(P-p-axis*h*.6,axis=1)+.3; reach=6+h*2.6; rgb+=np.array(c)[None]*((.2+h*.03)/(1+(r/(1.5+h*.55))**2)*np.clip(1-r/reach,0,1))[:,None]
    inside=np.clip((92-np.hypot(P[:,0],P[:,2]))/14,0,1); rgb+=(inside*np.clip(.1+(P[:,1]/140)**2*.75,0,.8))[:,None]*np.array((.75,.95,1.1)); return warm,rgb
def bake(f,V,G,L,K):
    n=len(V); warm=np.zeros(n); rgb=np.zeros((n,3))
    for (d,kind,side,p) in L:
        w=p-V; q=np.einsum('ij,ij->i',w,w); m=q<60**2; r=np.sqrt(q[m]); ndl=np.clip((np.einsum('ij,ij->i',w[m],G[m])/r)*.8+.2,0,1)
        warm[m]+=(1.25 if kind=='frame' else 1.6)*(ndl*.85+.15*np.exp(-r/20))/(1+(r/12)**2)*np.clip(1-r/60,0,1)
    for p,axis,h,rad,c in K:
        s=p+axis*h*.6; w=s-V; q=np.einsum('ij,ij->i',w,w); reach=9+h*3.4; m=q<reach**2; r=np.sqrt(q[m])+.3; ndl=np.clip((np.einsum('ij,ij->i',w[m],G[m])/r)*.6+.4,0,1)
        rgb[m]+=(np.array(c)[None]*(ndl*(.3+h*.05)/(1+(r/(2+h*.8))**2)*np.clip(1-r/reach,0,1))[:,None])
    # daylight comes down the shaft
    sky=np.zeros(n); pts=[(rr*cos(a),139.0,rr*sin(a)) for rr,m in((6,1),(24,7)) for a in[2*pi*k/m for k in range(m)]]
    for s in pts:
        w=np.array(s)-V; r=np.linalg.norm(w,axis=1); u=w/r[:,None]; ndl=np.clip(np.einsum('ij,ij->i',u,G),0,1); m=np.where(ndl>.02)[0]; see=np.ones(len(m),bool); p0=V[m]+G[m]*2.5
        for t in np.linspace(.02,.98,44): see&=f(p0+(np.array(s)-p0)*t)<.3
        sky[m]+=see*ndl[m]*u[m,1]/len(pts)*1.0/(1+(r[m]/120)**2)
    ao=np.clip(.35-f(V+G*3.5)/6.5,0,1)*.6+.4*np.clip(.3-f(V+G*9)/14,0,1)
    rgb+=sky[:,None]*np.array((1.25,1.45,1.6)); return warm*(.45+.55*ao),rgb*(.5+.5*ao[:,None]),ao
if __name__=='__main__':
    F=build(); V,Q=nets(F); f=sampler(F); G=-grad(f,V); G/=np.linalg.norm(G,axis=1)[:,None]+1e-9; print('corners',len(V),'triangles',len(Q)*2)
    bad=[]
    for d in np.arange(0,LEN,3):
        if JF<d<JT: continue
        for sd in(-11,-6,0,6,11):
            for up in(.15,3,8):
                if f(on(d,sd,up)[0])>-.05: bad.append((round(d),sd,up))
    print('blocked',len(bad),bad[:20])
    L=lamps(f); K,_=crystals(f,V,G); warm,rgb,ao=bake(f,V,G,L,K); print('lamps',len(L),sum(l[1]=='frame' for l in L),'crystals',len(K),'warm',np.percentile(warm,[5,50,95]),'rgb',np.percentile(rgb.max(1),[5,50,95]))
    np.savez_compressed(here+'/rock.npz',F=F,V=V,Q=Q,G=G,warm=warm,rgb=rgb,ao=ao)
    import pickle; pickle.dump((L,K),open(here+'/rock.pkl','wb'))
    # pieces of 80 m, for the graphics card to skip what is out of view
    mid=V[Q].mean(1); key=np.floor((mid-O)/(80,64,80)).astype(int); key=key[:,0]*10000+key[:,1]*100+key[:,2]; keys=np.unique(key); col=np.concatenate([np.clip(rgb/2,0,1),np.clip(warm/2,0,1)[:,None]],1)*255; aob=np.clip(ao,0,1)
    with open(here+'/rock.bin','wb') as o:
        o.write(struct.pack('<i',len(keys)))
        for k in keys:
            q=Q[key==k]; u,inv=np.unique(q,return_inverse=True); inv=inv.reshape(-1,4)
            # cut each square along its shorter side
            p=V[u][inv]; s=np.linalg.norm(p[:,0]-p[:,2],axis=1)<=np.linalg.norm(p[:,1]-p[:,3],axis=1); t=np.where(s[:,None],inv[:,[0,1,2,0,2,3]],inv[:,[0,1,3,1,2,3]]).reshape(-1,3)[:,::-1].reshape(-1)
            o.write(struct.pack('<ii',len(u),len(t))); o.write(V[u].astype('<f4').tobytes()); o.write(col[u].astype('u1').tobytes()); o.write(aob[u].astype('<f4').tobytes()); o.write(t.astype('<i4').tobytes())
    print('pieces',len(keys))
