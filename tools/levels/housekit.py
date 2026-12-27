"""Meshes for the house, made corner by corner and written straight into the scene. Every corner has its own paint, how
rough that is and what it is made of, so a whole sofa or kitchen is one mesh with one material."""
import base64,struct
from math import *
PLAIN,WOOD,CLOTH,GLOW,KNIT,METAL=0,1,2,3,4,5
def rot(rx=0,ry=0,rz=0):
    a,b,g=rx*pi/180,ry*pi/180,rz*pi/180
    X=[[1,0,0],[0,cos(a),-sin(a)],[0,sin(a),cos(a)]];Y=[[cos(b),0,sin(b)],[0,1,0],[-sin(b),0,cos(b)]];Z=[[cos(g),-sin(g),0],[sin(g),cos(g),0],[0,0,1]]
    m=lambda A,B:[[sum(A[i][k]*B[k][j] for k in range(3)) for j in range(3)] for i in range(3)]
    return m(Y,m(X,Z))
def mul(M,v): return tuple(M[i][0]*v[0]+M[i][1]*v[1]+M[i][2]*v[2] for i in range(3))
def sub(a,b): return tuple(x-y for x,y in zip(a,b))
def cross(a,b): return (a[1]*b[2]-a[2]*b[1],a[2]*b[0]-a[0]*b[2],a[0]*b[1]-a[1]*b[0])
def unit(a): l=sqrt(sum(x*x for x in a)) or 1; return tuple(x/l for x in a)
def shade(c,k): return tuple(min(max(x*k,0),1) for x in c)
class Mesh:
    def __init__(s): s.v=[];s.n=[];s.c=[];s.u=[];s.i=[]; s.stack=[((0,0,0),rot(),1.0)]
    # everything added until pop() is placed relative to this
    def push(s,at=(0,0,0),ry=0,rx=0,rz=0,k=1.0):
        o,M,q=s.stack[-1]; R=rot(rx,ry,rz); p=mul(M,at); s.stack.append((tuple(o[i]+p[i]*q for i in range(3)),[[sum(M[i][t]*R[t][j] for t in range(3)) for j in range(3)] for i in range(3)],q*k)); return s
    def pop(s): s.stack.pop(); return s
    def __enter__(s): return s
    def __exit__(s,*a): s.pop()
    def put(s,verts,norms,tris,c,rough=.7,kind=PLAIN,at=(0,0,0),rx=0,ry=0,rz=0):
        R=rot(rx,ry,rz); o,M,k=s.stack[-1]; b=len(s.v); many=isinstance(c,list)
        for j,(p,n) in enumerate(zip(verts,norms)):
            p=mul(M,tuple(x+y for x,y in zip(mul(R,p),at))); s.v.append(tuple(o[i]+p[i]*k for i in range(3))); s.n.append(unit(mul(M,mul(R,n)))); s.c.append(c[j] if many else c); s.u.append((rough,kind))
        for t in tris: # Godot wants them clockwise
            x,y,z=(verts[q] for q in t); f=cross(sub(y,x),sub(z,x)); w=[sum(norms[q][i] for q in t) for i in range(3)]
            s.i+=[b+t[0],b+t[2],b+t[1]] if sum(f[i]*w[i] for i in range(3))>0 else [b+q for q in t]
    def box(s,size,at,c,rough=.7,kind=PLAIN,r=0,k=2,**t):
        h=[x/2 for x in size]
        if r:
            r=min(r,*[x*.999 for x in h]); V=[];N=[];T=[]
            lat=[(-1,-90+90*i/k) for i in range(k+1)]+[(1,90*i/k) for i in range(k+1)]
            lon=[(q,90*q+90*i/k) for q in range(4) for i in range(k+1)]
            for sy,la in lat:
                for q,lo in lon:
                    n=(cos(la*pi/180)*cos(lo*pi/180),sin(la*pi/180),cos(la*pi/180)*sin(lo*pi/180)); sg=((1,1),(-1,1),(-1,-1),(1,-1))[q]
                    V.append((sg[0]*(h[0]-r)+n[0]*r,sy*(h[1]-r)+n[1]*r,sg[1]*(h[2]-r)+n[2]*r)); N.append(n)
            m=len(lon)
            for a in range(len(lat)-1):
                for b in range(m): p,q=a*m+b,a*m+(b+1)%m; T+=[(p,q,q+m),(p,q+m,p+m)]
            for a in (0,(len(lat)-1)*m): c4=[a+q*(k+1) for q in range(4)]; T+=[(c4[0],c4[1],c4[2]),(c4[0],c4[2],c4[3])]
            s.put(V,N,T,c,rough,kind,at,**t); return s
        V=[];N=[];T=[]
        for ax in range(3):
            for sg in (-1,1):
                n=[0,0,0];n[ax]=sg;u,w=(ax+1)%3,(ax+2)%3;b=len(V)
                for x,y in ((-1,-1),(1,-1),(1,1),(-1,1)): p=[0,0,0];p[ax]=sg*h[ax];p[u]=x*h[u];p[w]=y*h[w];V.append(tuple(p));N.append(tuple(n))
                T+=[(b,b+1,b+2),(b,b+2,b+3)]
        s.put(V,N,T,c,rough,kind,at,**t); return s
    # a profile of (radius, height) turned round. Neighbours are smoothed unless the bend is sharp
    def lathe(s,prof,at,c,rough=.6,kind=PLAIN,seg=20,sharp=40,part=360,**t):
        segs=[]
        for (r0,y0),(r1,y1) in zip(prof,prof[1:]): l=hypot(r1-r0,y1-y0) or 1; segs.append(((y1-y0)/l,-(r1-r0)/l))
        V=[];N=[];T=[]; closed=part==360; m=seg if closed else seg+1; cols=c if isinstance(c,list) else None; C=[]
        def join(a,b): return a[0]*b[0]+a[1]*b[1]>cos(sharp*pi/180)
        for i,((r0,y0),(r1,y1)) in enumerate(zip(prof,prof[1:])):
            n=segs[i]; na=n; nb=n
            if i and join(segs[i-1],n): na=(segs[i-1][0]+n[0],segs[i-1][1]+n[1])
            if i+1<len(segs) and join(segs[i+1],n): nb=(segs[i+1][0]+n[0],segs[i+1][1]+n[1])
            b=len(V)
            for (r,y),q in (((r0,y0),na),((r1,y1),nb)):
                for j in range(m): a=part*pi/180*j/seg; V.append((r*cos(a),y,r*sin(a))); N.append(unit((q[0]*cos(a),q[1],q[0]*sin(a)))); C.append(cols[i] if cols else c)
            for j in range(seg): p,q=b+j,b+(j+1)%m; T+=[(p,q,q+m),(p,q+m,p+m)]
        s.put(V,N,T,C,rough,kind,at,**t); return s
    def cyl(s,r1,r2,h,at,c,rough=.6,kind=PLAIN,seg=16,**t): return s.lathe([(0,-h/2),(r2,-h/2),(r1,h/2),(0,h/2)],at,c,rough,kind,seg,**t)
    def ball(s,r,at,c,rough=.6,kind=PLAIN,seg=14,sy=1.,sz=1.,**t):
        k=seg//2; V=[];N=[];T=[]
        for i in range(k+1):
            a=pi*i/k-pi/2
            for j in range(seg): q=2*pi*j/seg; n=(cos(a)*cos(q),sin(a),cos(a)*sin(q)); V.append((n[0]*r,n[1]*r*sy,n[2]*r*sz)); N.append(unit((n[0],n[1]/sy,n[2]/sz)))
        for i in range(k):
            for j in range(seg): p,q=i*seg+j,i*seg+(j+1)%seg; T+=[(p,q,q+seg),(p,q+seg,p+seg)]
        s.put(V,N,T,c,rough,kind,at,**t); return s
    def tube(s,pts,r,c,rough=.6,kind=PLAIN,seg=8,closed=False,caps=True):
        n=len(pts); V=[];N=[];T=[]; up=None; rs=r if isinstance(r,list) else [r]*n; cs=c if isinstance(c,list) else [c]*n; C=[]
        for i,p in enumerate(pts):
            a=pts[(i-1)%n] if closed or i else p; b=pts[(i+1)%n] if closed or i<n-1 else p; d=unit(sub(b,a))
            if up is None: up=unit(cross(d,(0,1,0) if abs(d[1])<.9 else (1,0,0)))
            up=unit(sub(up,tuple(x*sum(up[k]*d[k] for k in range(3)) for x in d))); w=cross(d,up)
            for j in range(seg): a=2*pi*j/seg; q=tuple(up[k]*cos(a)+w[k]*sin(a) for k in range(3)); V.append(tuple(p[k]+q[k]*rs[i] for k in range(3))); N.append(q); C.append(cs[i])
        for i in range(n if closed else n-1):
            for j in range(seg): a,b=i*seg+j,i*seg+(j+1)%seg; e=((i+1)%n)*seg; T+=[(a,b,e+(j+1)%seg),(a,e+(j+1)%seg,e+j)]
        if caps and not closed:
            for i,g in ((0,1),(n-1,-1)):
                q=unit(sub(pts[i],pts[i+g])); b=len(V); V.append(pts[i]);N.append(q);C.append(cs[i])
                for j in range(seg): V.append(V[i*seg+j]);N.append(q);C.append(cs[i])
                T+=[(b,b+1+j,b+1+(j+1)%seg) for j in range(seg)]
        s.put(V,N,T,C,rough,kind); return s
    def ring(s,R,r,at,c,rough=.6,kind=PLAIN,seg=24,sides=8,ry=0,rx=0,rz=0):
        with s.push(at,ry=ry,rx=rx,rz=rz): s.tube([(R*cos(2*pi*i/seg),0,R*sin(2*pi*i/seg)) for i in range(seg)],r,c,rough,kind,sides,True)
        return s
    # a sheet f(u, v) seen from both sides
    def sheet(s,f,nu,nv,c,rough=.9,kind=CLOTH,both=True,thick=.12,**t):
        P=[[f(i/nu,j/nv) for j in range(nv+1)] for i in range(nu+1)]; V=[];N=[];T=[];C=[]
        for i in range(nu+1):
            for j in range(nv+1):
                a=sub(P[min(i+1,nu)][j],P[max(i-1,0)][j]); b=sub(P[i][min(j+1,nv)],P[i][max(j-1,0)]); V.append(P[i][j]); N.append(unit(cross(a,b))); C.append(c(i/nu,j/nv) if callable(c) else c)
        for i in range(nu):
            for j in range(nv): p=i*(nv+1)+j; q=p+nv+1; T+=[(p,q,q+1),(p,q+1,p+1)]
        s.put(V,N,T,C,rough,kind,**t)
        if both: s.put([tuple(p[k]-n[k]*thick for k in range(3)) for p,n in zip(V,N)],[tuple(-x for x in n) for n in N],T,C,rough,kind,**t)
        return s
    # a flat outline pulled back by depth
    def slab(s,out,depth,c,rough=.7,kind=PLAIN,**t):
        n=len(out); V=[(x,y,0) for x,y in out]+[(x,y,-depth) for x,y in out]; N=[(0,0,1)]*n+[(0,0,-1)]*n; f=ears(out); T=f+[tuple(q+n for q in t_) for t_ in f]
        area=sum(out[i][0]*out[(i+1)%n][1]-out[(i+1)%n][0]*out[i][1] for i in range(n)); sg=1 if area>0 else -1
        for i in range(n):
            (x0,y0),(x1,y1)=out[i],out[(i+1)%n]; b=len(V); m=unit(((y1-y0)*sg,-(x1-x0)*sg,0)); V+=[(x0,y0,0),(x1,y1,0),(x1,y1,-depth),(x0,y0,-depth)]; N+=[m]*4; T+=[(b,b+1,b+2),(b,b+2,b+3)]
        s.put(V,N,T,c,rough,kind,**t); return s
    def bounds(s): return [min(p[i] for p in s.v) for i in range(3)],[max(p[i] for p in s.v) for i in range(3)]
    def resource(s,scene,material):
        lo,hi=s.bounds(); nv=len(s.v); vd=b''.join(struct.pack('<3f',*p) for p in s.v); nd=[]
        for n in s.n:
            l=abs(n[0])+abs(n[1])+abs(n[2]) or 1; x,y,z=(q/l for q in n)
            if z<0: x,y=(1-abs(y))*(1 if x>=0 else -1),(1-abs(x))*(1 if y>=0 else -1)
            nd.append(struct.pack('<2H',*[min(max(round((q*.5+.5)*65535),0),65535) for q in (x,y)]))
        ad=b''.join(struct.pack('<4B2f',*[min(max(round(q*255),0),255) for q in c],255,*u) for c,u in zip(s.c,s.u)); big=nv>65535
        ix=b''.join(struct.pack('<I' if big else '<H',q) for q in s.i); b=lambda q:'PackedByteArray("%s")'%base64.b64encode(q).decode()
        return scene.r('ArrayMesh',_surfaces='[{\n"aabb": AABB(%s),\n"attribute_data": %s,\n"format": %d,\n"index_count": %d,\n"index_data": %s,\n"material": %s,\n"primitive": 3,\n"uv_scale": Vector4(0, 0, 0, 0),\n"vertex_count": %d,\n"vertex_data": %s\n}]'%(', '.join(f'{v:.6g}' for v in [*lo,*[max(h-l,.001) for l,h in zip(lo,hi)]]),b(ad),(1<<35)|1|2|8|16|4096,len(s.i),b(ix),material,nv,b(vd+b''.join(nd))))
def ears(out):
    n=len(out); idx=list(range(n)); area=sum(out[i][0]*out[(i+1)%n][1]-out[(i+1)%n][0]*out[i][1] for i in range(n))
    if area<0: idx.reverse()
    T=[]; cr=lambda a,b,c:(b[0]-a[0])*(c[1]-a[1])-(b[1]-a[1])*(c[0]-a[0]); guard=0
    while len(idx)>3 and guard<9999:
        guard+=1
        for q in range(len(idx)):
            i,j,k=idx[q-1],idx[q],idx[(q+1)%len(idx)]; a,b,c=out[i],out[j],out[k]
            if cr(a,b,c)<=1e-9: continue
            if any(cr(a,b,out[m])>=0 and cr(b,c,out[m])>=0 and cr(c,a,out[m])>=0 for m in idx if m not in(i,j,k)): continue
            T.append((i,j,k)); idx.pop(q); break
        else: idx.pop(0)
    T.append(tuple(idx)); return T
