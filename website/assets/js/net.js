/* nwcommands landing: a drifting network on a canvas. Options: {dark, parallax, story} */
(function(){
  var P=['#2c4a73','#5d7b99','#98a6b5']; // muted blues and grey (sober home page)
  window.NWNet=function(canvas,o){
    o=o||{}; var c=canvas.getContext('2d'), W,H,dpr=Math.min(2,window.devicePixelRatio||1);
    var reduce=window.matchMedia('(prefers-reduced-motion: reduce)').matches;
    var N=o.n||90, nodes=[], edges=[], mx=0,my=0,sx=0, t0=performance.now(), mode=0, targets=null, treeEdges=[], tm=0;
    function rnd(a,b){return a+Math.random()*(b-a)}
    // three clusters, a few bridges: looks like a friendship network
    var cen=[[.64,.30],[.80,.58],[.56,.74]];
    for(var i=0;i<N;i++){var k=i%3, cc=cen[k];
      nodes.push({k:k,x:cc[0]+rnd(-.17,.17),y:cc[1]+rnd(-.17,.17),z:rnd(.25,1),r:rnd(2,6),ph:rnd(0,6.3),vx:0,vy:0});}
    nodes.forEach(function(a,i){nodes.forEach(function(b,j){ if(j<=i)return;
      var d=Math.hypot(a.x-b.x,a.y-b.y), same=a.k==b.k;
      if(Math.random()<(same?.10:.012)*Math.max(0,1.2-d*3.5)*3) edges.push([i,j]);});});
    // a Christmas tree for the festive weeks: the nodes line up along the outline of a tree (three tiers and a trunk),
    // neighbours along the outline are tied, a few nodes inside are baubles, the top node is the star
    var treeBuilt=false;
    function buildTree(){
      treeBuilt=true; var u=H/W, TC=.70, SC=.85, pts=[], k;
      function X(dx){return TC+dx*u*SC} 
      var half=[[0,.08],[.20,.30],[.12,.30],[.30,.50],[.17,.50],[.40,.70],[.06,.70],[.06,.84]];  // right side, top to trunk, in height units
      var poly=[]; half.forEach(function(h){poly.push([X(h[0]),h[1]])}); poly.push([X(0),.84]);
      for(k=half.length-1;k>=0;k--)poly.push([X(-half[k][0]),half[k][1]]);
      var len=[0],tot=0; for(k=1;k<poly.length;k++){tot+=Math.hypot((poly[k][0]-poly[k-1][0])*W,(poly[k][1]-poly[k-1][1])*H); len.push(tot)}
      var nb=Math.round(N*.1), nOut=N-nb-1; // one star, some baubles, the rest on the outline
      function at(d){d=((d%tot)+tot)%tot; var q=1; while(q<len.length-1&&len[q]<d)q++; var f=(d-len[q-1])/(len[q]-len[q-1]||1); return [poly[q-1][0]+(poly[q][0]-poly[q-1][0])*f, poly[q-1][1]+(poly[q][1]-poly[q-1][1])*f]}
      var order=nodes.map(function(n,i){return i}).sort(function(){return Math.random()-.5});
      var cols=['#d7263d','#e29204','#7f15f3'], out=[];
      treeEdges=[];
      order.forEach(function(i,r){ var n=nodes[i];
        if(r==0){ n.tt=[X(0),.065,11]; n.tcol='#f5b400'; n.star=true; return }
        if(r<=nOut){ var d=(r-1)/nOut*tot, pt=at(d+rnd(-.2,.2)*tot/nOut); var trunk=pt[1]>.7&&Math.abs(pt[0]-TC)<.07*u+.001&&pt[1]>.7;
          n.tt=[pt[0],pt[1],rnd(3.2,4.4)]; n.tcol=(pt[1]>.7&&Math.abs(pt[0]-TC)<.08*u)?'#7a4b22':(r%2?'#0b8a4a':'#16a05a'); out.push(i); return }
        // baubles inside the tiers
        var tier=r%3, yy=[.26,.44,.62][tier]+rnd(-.05,.05), w=[.10,.20,.28][tier]*(.4+rnd(0,.5));
        n.tt=[X((Math.random()<.5?-1:1)*w*.8),yy,rnd(5,6.6)]; n.tcol=cols[r%3]; n.bauble=true; });
      var oi=out; for(k=0;k<oi.length;k++){ treeEdges.push([oi[k],oi[(k+1)%oi.length]]); if(k%2==0)treeEdges.push([oi[k],oi[(k+2)%oi.length]]); }
      treeEdges.push([order[0],oi[0]]); treeEdges.push([order[0],oi[oi.length-1]]);
      order.forEach(function(i){var n=nodes[i]; if(!n.bauble)return; var best=[],a=n.tt; oi.slice().sort(function(p,q){return Math.hypot(nodes[p].tt[0]-a[0],(nodes[p].tt[1]-a[1])*.8)-Math.hypot(nodes[q].tt[0]-a[0],(nodes[q].tt[1]-a[1])*.8)}).slice(0,2).forEach(function(j){treeEdges.push([i,j])}); });
    }
    function size(){var r=canvas.getBoundingClientRect(); W=r.width;H=r.height; canvas.width=W*dpr;canvas.height=H*dpr; c.setTransform(dpr,0,0,dpr,0,0);}
    size(); window.addEventListener('resize',function(){size();treeBuilt=false;if(mode==4){cur=-1}});
    window.addEventListener('pointermove',function(e){mx=(e.clientX/innerWidth-.5);my=(e.clientY/innerHeight-.5)});
    window.addEventListener('scroll',function(){sx=window.scrollY});
    var api={setMode:function(m){mode=m}, nodes:nodes, tree:function(on){mode=on?4:0}, treeStart:function(){mode=4;cur=4;layoutTargets(4);nodes.forEach(function(q){q.cx=q.tx;q.cy=q.ty;q.cs=q.ts});tm=1}};
    function layoutTargets(m){
      // 0 scatter (as drawn) | 1 clusters by colour | 2 circle | 3 sized by degree
      var deg=nodes.map(function(){return 0}); edges.forEach(function(e){deg[e[0]]++;deg[e[1]]++});
      nodes.forEach(function(n,i){
        if(m==0){n.tx=n.x;n.ty=n.y;n.ts=n.r}
        if(m==1){var cc=[[.6,.28],[.84,.55],[.6,.76]][n.k]; n.tx=cc[0]+(n.x-cen[n.k][0])*.8; n.ty=cc[1]+(n.y-cen[n.k][1])*.8; n.ts=n.r}
        if(m==2){var a=i/N*6.283; n.tx=.5+Math.cos(a)*.34; n.ty=.5+Math.sin(a)*.4; n.ts=n.r*.8}
        if(m==3){n.tx=n.x;n.ty=n.y;n.ts=2+deg[i]*1.6}
        if(m==4){ if(!treeBuilt)buildTree(); n.tx=n.tt[0];n.ty=n.tt[1];n.ts=n.tt[2]}
      });
    }
    layoutTargets(0); nodes.forEach(function(n){n.cx=n.tx;n.cy=n.ty;n.cs=n.ts});
    function hex(h){return [parseInt(h.substr(1,2),16),parseInt(h.substr(3,2),16),parseInt(h.substr(5,2),16)]}
    function mix(a,b,f){a=hex(a);b=hex(b);return 'rgb('+Math.round(a[0]+(b[0]-a[0])*f)+','+Math.round(a[1]+(b[1]-a[1])*f)+','+Math.round(a[2]+(b[2]-a[2])*f)+')'}
    function star(x,y,R,rot){c.beginPath();for(var q=0;q<10;q++){var rr=q%2?R*.45:R,a=rot+q*Math.PI/5-Math.PI/2;c.lineTo(x+Math.cos(a)*rr,y+Math.sin(a)*rr)}c.closePath();c.fill()}
    var cur=-1;
    function frame(now){
      var t=(now-t0)/1000; c.clearRect(0,0,W,H);
      if(cur!=mode){layoutTargets(mode);cur=mode}
      tm+=((mode==4?1:0)-tm)*.075; if(Math.abs(tm)<.002)tm=0;
      var par=o.parallax||0;
      var pos=nodes.map(function(n){
        var ee=tm>0||mode==4?.1:.045; n.cx+=(n.tx-n.cx)*ee; n.cy+=(n.ty-n.cy)*ee; n.cs+=(n.ts-n.cs)*.06;
        var dr=reduce?0:1, ox=Math.sin(t*.4+n.ph)*.008*dr, oy=Math.cos(t*.35+n.ph)*.008*dr;
        var px=(n.cx+ox)*W - mx*par*n.z*60, py=(n.cy+oy)*H - my*par*n.z*40 - sx*par*(n.z-.5)*.18;
        return [px,py];});
      edges.forEach(function(e){var a=pos[e[0]],b=pos[e[1]], z=(nodes[e[0]].z+nodes[e[1]].z)/2;
        c.strokeStyle=(o.dark?'rgba(200,180,255,':'rgba(70,90,120,')+(.10+.22*z)*(o.edge||1)*Math.max(0,1-tm*3)+')'; c.lineWidth=.6+z*.9;
        c.beginPath();c.moveTo(a[0],a[1]);c.lineTo(b[0],b[1]);c.stroke();});
      if(tm>.78){c.lineWidth=1.5; c.strokeStyle='rgba(18,110,64,'+(.75*Math.max(0,Math.min(1,(tm-.78)*4.5)))+')'; treeEdges.forEach(function(e){var a=pos[e[0]],b=pos[e[1]]; c.beginPath();c.moveTo(a[0],a[1]);c.lineTo(b[0],b[1]);c.stroke();});}
      nodes.forEach(function(n,i){var p=pos[i]; c.globalAlpha=(.35+.65*n.z)*(1-tm)+tm*.95; c.fillStyle=tm>.01?mix(P[n.k],n.tcol,tm):P[n.k]; c.beginPath();c.arc(p[0],p[1],n.cs*(.6+n.z*.6),0,6.283);c.fill();
        if(n.star&&tm>.3){c.globalAlpha=tm; c.fillStyle='#f5b400'; star(p[0],p[1],n.cs*1.7*(1+.08*Math.sin(t*3)),t*.2); c.globalAlpha=.25*tm; c.beginPath();c.arc(p[0],p[1],n.cs*3.2,0,6.283);c.fill()}
        else if(tm>.8&&n.bauble){c.globalAlpha=tm*(.12+.1*Math.sin(t*2+n.ph*3)); c.fillStyle=n.tcol; c.beginPath();c.arc(p[0],p[1],n.cs*2.4,0,6.283);c.fill()}
        if(o.glow&&n.z>.8){c.globalAlpha=.18;c.beginPath();c.arc(p[0],p[1],n.cs*2.6,0,6.283);c.fill()}});
      c.globalAlpha=1; if(!reduce)requestAnimationFrame(frame);
    }
    requestAnimationFrame(frame); return api;
  };
})();
