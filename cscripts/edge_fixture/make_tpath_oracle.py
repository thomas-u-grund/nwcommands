"""Independent reference for nwtpath (edge-case fuzz): random temporal networks (events, snapshots, intervals; directed and
undirected; fractional, negative, huge and tiny times; duplicates, self-loops, open ends, zero-length spells, windows, step
times) and, for every network, the earliest arrival times of all pairs (a fixpoint iteration), the fewest steps among the
earliest paths (layers of at most k steps), reachable sets, closeness, tie durations and (events, step time > 0) the
brute-force temporal betweenness.  Writes tpath_cases.csv, tpath_exp.csv, tpath_expm.csv ('NA' written as empty).
   python3 make_tpath_oracle.py <seed> <number of networks>
"""
import random, math, sys, csv, os
here = os.path.dirname(os.path.abspath(__file__))
INF=float('inf')
def contacts_for(kind, directed, rows, T0, T1):
    cs=[]
    for (a,b,s,e) in rows:
        if a==b or s is None: continue
        if kind=='int':
            ee = INF if e is None else e
        else:
            ee = s
            if not (s>=T0 and s<T1): continue
        cs.append((a,b,s,ee))
        if not directed: cs.append((b,a,s,ee))
    return cs
def search(n,cs,kind,T0,T1,delta,src):
    arr=[INF]*(n+1); arr[src]=T0
    # earliest arrival: relax to fixpoint
    ch=True
    while ch:
        ch=False
        for (u,v,s,e) in cs:
            a=arr[u]
            if a==INF: continue
            if kind=='int':
                d=max(a,s)
                if not (d<e and d<T1): continue
            else:
                d=s
                if a>d: continue
            na=d+delta
            if na<arr[v]: arr[v]=na; ch=True
    # fewest hops among earliest: layers
    hops=[-1]*(n+1); hops[src]=0
    cur=[INF]*(n+1); cur[src]=T0
    for k in range(1,n+1):
        nxt=cur[:]
        for (u,v,s,e) in cs:
            a=cur[u]
            if a==INF: continue
            if kind=='int':
                d=max(a,s)
                if not (d<e and d<T1): continue
            else:
                d=s
                if a>d: continue
            na=d+delta
            if na<nxt[v]: nxt[v]=na
        for v in range(1,n+1):
            if hops[v]<0 and nxt[v]==arr[v]: hops[v]=k
        if nxt==cur: break
        cur=nxt
    return arr,hops
def betw(n,cs,directed,T0,T1,delta):
    out={}
    for c in cs: out.setdefault(c[0],[]).append(c)
    bet=[0.0]*(n+1)
    for s in range(1,n+1):
        best={}
        def dfs(node,avail,steps,inner):
            for (i,j,t,_) in out.get(node,[]):
                if t>=avail:
                    arr=t+delta
                    if j!=s:
                        b=best.get(j)
                        if b is None or (arr,steps+1)<(b[0],b[1]): best[j]=[arr,steps+1,[tuple(inner)]]
                        elif (arr,steps+1)==(b[0],b[1]): b[2].append(tuple(inner))
                    if steps+1<n: dfs(j,arr,steps+1,inner+[j])
        dfs(s,T0,0,[])
        for tgt,(arr,steps,paths) in best.items():
            for p in paths:
                for v in set(p):
                    if v!=tgt: bet[v]+=1.0/len(paths)
    if not directed: bet=[b/2 for b in bet]
    return bet
def dur(n,rows,kind,directed,T0,T1,closed):
    D=[[0.0]*4 for _ in range(n+1)]
    for (a,b,s,e) in rows:
        if s is None: continue
        if kind!='int':
            if s<T0 or s>T1 or (s==T1 and not closed): continue
            d=0
        else:
            ee=INF if e is None else e
            if ee<s: continue
            ee=min(ee,T1)
            if not ((s<T1 or (closed and s==T1)) and ee>T0): continue
            d=ee-max(s,T0)
        if directed:
            D[a][0]+=d; D[a][2]+=1; D[b][1]+=d; D[b][3]+=1
        else:
            D[a][0]+=d; D[a][2]+=1; D[b][0]+=d; D[b][2]+=1
    return D
def fmt(x): return '' if x is None or x==INF else repr(x)
def R(x): return None if x is None else float('%.12g'%x)
def main(seed,ncase):
    random.seed(seed)
    cf=open(os.path.join(here,'tpath_cases.csv'),'w',newline=''); w=csv.writer(cf); w.writerow(['case','kind','directed','n','delta','t0','t1','src','a','b','s','e'])
    ef=open(os.path.join(here,'tpath_exp.csv'),'w',newline=''); we=csv.writer(ef); we.writerow(['case','node','reach','reachback','close','closeback','betw','tdist','steps','tied','spells','tiedin','spellsin'])
    mf=open(os.path.join(here,'tpath_expm.csv'),'w',newline=''); wm=csv.writer(mf); wm.writerow(['case','i','j','val'])
    for cid in range(1,ncase+1):
        kind=random.choice(['ev','ev','snap','int','int'])
        directed=random.random()<0.5
        n=random.choice([2,3,4,5,6,8,10,12])
        m=random.choice([1,2,3,5,8,15,25,40])
        style=random.choice(['int','frac','neg','big','same','tiny'])
        def rt():
            if style=='int': return float(random.randint(1,8))
            if style=='frac': return round(random.random()*8,random.choice([1,3,9]))
            if style=='neg': return float(random.randint(-6,3))
            if style=='big': return 1e9+random.randint(0,6)
            if style=='same': return 5.0
            return random.randint(0,6)*1e-9
        rows=[]
        for _ in range(m):
            a=random.randint(1,n); b=random.randint(1,n)
            s=rt()
            e=None
            if kind=='int':
                r=random.random()
                if r<0.15: e=None
                elif r<0.25: e=s
                else: e=s+abs(rt()-rt())+random.choice([0,0.5,1,2])*(1 if style!='tiny' else 1e-9)
            if random.random()<0.1 and rows: rows.append(rows[-1]); continue  # duplicate
            if not directed and random.random()<0.3: a,b=min(a,b),max(a,b)
            rows.append((a,b,R(s),R(e)))
        if kind!='ev':
            seen=set(); rr=[]
            for (a,b,s_,e_) in rows:
                key=(a,b,s_) if directed else (min(a,b),max(a,b),s_)
                if kind=='snap' and key in seen: continue
                if kind=='int' and key in seen: continue
                seen.add(key); rr.append((a,b,s_,e_))
            rows=rr
        # labelled nodes appear only when in data
        used=sorted({x for r in rows for x in r[:2]})
        ts=[r[2] for r in rows]+[r[3] for r in rows if r[3] is not None]
        tmin=min(ts); tmax=max(ts)
        t0=None; t1=None
        random.seed(random.random())
        if random.random()<0.5: t0=random.choice(ts)+random.choice([0,0,-1,0.5]) if style!='tiny' else random.choice(ts)
        if random.random()<0.4:
            base=(t0 if t0 is not None else tmin)
            t1=base+random.choice([0.5,1,3,100]) if style!='tiny' else base+random.choice([2e-9,1e-8])
        t0=R(t0); t1=R(t1)
        delta=random.choice([0,0,0.5,1,3,1e-12]) if style not in('tiny',) else random.choice([0,1e-9,5e-9])
        if style=='big' and delta==1e-12: delta=0.25
        T0=t0 if t0 is not None else tmin
        T1p=t1 if t1 is not None else 1e300
        # the nodes of the network = those in rows with a,b non-selfloop? nwset includes all labels
        src=random.choice(used)
        for (a,b,s,e) in rows: wr=[cid,kind,int(directed),n,repr(delta),'' if t0 is None else repr(t0),'' if t1 is None else repr(t1),src,a,b,repr(s),'' if e is None else repr(e)]; w.writerow(wr)
        # nodes: labels in order of sorted? matrix uses node order; we output by label n<k>
        cs=contacts_for(kind,directed,rows,T0,T1p)
        names=used  # label ids
        N=len(names)  # network size = number of distinct labels used (self-loop labels included)
        idx={x:i+1 for i,x in enumerate(names)}
        csi=[(idx[a],idx[b],s,e) for (a,b,s,e) in cs]
        rowsi=[(idx[a],idx[b],s,e) for (a,b,s,e) in rows]
        A=[None]*(N+1); H=None
        for sidx in range(1,N+1):
            arr,hops=search(N,csi,'int' if kind=='int' else 'ev',T0,T1p,delta,sidx)
            A[sidx]=arr
            if names[sidx-1]==src: H=(arr,hops)
        Tmax=max(ts); Tdur=t1 if t1 is not None else Tmax
        closed=t1 is None
        dd=dur(N,rowsi,'int' if kind=='int' else 'ev',directed,T0,Tdur,closed)
        bt=None
        if kind!='int' and delta>0:
            bt=betw(N,csi,directed,T0,T1p,delta)
        for i in range(1,N+1):
            f=sum(1 for j in range(1,N+1) if A[i][j]<INF)
            b=sum(1 for j in range(1,N+1) if A[j][i]<INF)
            sf=sum(A[i][j]-T0 for j in range(1,N+1) if A[i][j]<INF)
            sb=sum(A[j][i]-T0 for j in range(1,N+1) if A[j][i]<INF)
            cl=None if (f==1 or sf==0) else ((f-1)/(N-1))*((f-1)/sf) if N>1 else None
            cb=None if (b==1 or sb==0) else ((b-1)/(N-1))*((b-1)/sb) if N>1 else None
            we.writerow([cid,names[i-1],f,b,fmt(cl),fmt(cb),fmt(bt[i]) if bt else '',
               fmt(H[0][i]-T0) if H[0][i]<INF else '', H[1][i] if H[0][i]<INF else '', repr(dd[i][0]),int(dd[i][2]),repr(dd[i][1]) if directed else '',int(dd[i][3]) if directed else ''])
            for j in range(1,N+1):
                wm.writerow([cid,names[i-1],names[j-1],fmt(A[i][j]-T0) if A[i][j]<INF else ''])
main(int(sys.argv[1]),int(sys.argv[2]))
