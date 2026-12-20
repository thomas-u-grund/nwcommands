/* nwcommands landing: a drifting network on a canvas. Options: {dark, parallax, story} */
(function(){
  var P=['#7f15f3','#009392','#e29204']; // brand purple, teal, orange
  window.NWNet=function(canvas,o){
    o=o||{}; var c=canvas.getContext('2d'), W,H,dpr=Math.min(2,window.devicePixelRatio||1);
    var reduce=window.matchMedia('(prefers-reduced-motion: reduce)').matches;
    var N=o.n||90, nodes=[], edges=[], mx=0,my=0,sx=0, t0=performance.now(), mode=0, targets=null;
    function rnd(a,b){return a+Math.random()*(b-a)}
    // three clusters, a few bridges: looks like a friendship network
    var cen=[[.64,.30],[.80,.58],[.56,.74]];
    for(var i=0;i<N;i++){var k=i%3, cc=cen[k];
      nodes.push({k:k,x:cc[0]+rnd(-.17,.17),y:cc[1]+rnd(-.17,.17),z:rnd(.25,1),r:rnd(2,6),ph:rnd(0,6.3),vx:0,vy:0});}
    nodes.forEach(function(a,i){nodes.forEach(function(b,j){ if(j<=i)return;
      var d=Math.hypot(a.x-b.x,a.y-b.y), same=a.k==b.k;
      if(Math.random()<(same?.10:.012)*Math.max(0,1.2-d*3.5)*3) edges.push([i,j]);});});
    function size(){var r=canvas.getBoundingClientRect(); W=r.width;H=r.height; canvas.width=W*dpr;canvas.height=H*dpr; c.setTransform(dpr,0,0,dpr,0,0);}
    size(); window.addEventListener('resize',size);
    window.addEventListener('pointermove',function(e){mx=(e.clientX/innerWidth-.5);my=(e.clientY/innerHeight-.5)});
    window.addEventListener('scroll',function(){sx=window.scrollY});
    var api={setMode:function(m){mode=m}, nodes:nodes};
    function layoutTargets(m){
      // 0 scatter (as drawn) | 1 clusters by colour | 2 circle | 3 sized by degree
      var deg=nodes.map(function(){return 0}); edges.forEach(function(e){deg[e[0]]++;deg[e[1]]++});
      nodes.forEach(function(n,i){
        if(m==0){n.tx=n.x;n.ty=n.y;n.ts=n.r}
        if(m==1){var cc=[[.6,.28],[.84,.55],[.6,.76]][n.k]; n.tx=cc[0]+(n.x-cen[n.k][0])*.8; n.ty=cc[1]+(n.y-cen[n.k][1])*.8; n.ts=n.r}
        if(m==2){var a=i/N*6.283; n.tx=.5+Math.cos(a)*.34; n.ty=.5+Math.sin(a)*.4; n.ts=n.r*.8}
        if(m==3){n.tx=n.x;n.ty=n.y;n.ts=2+deg[i]*1.6}
      });
    }
    layoutTargets(0); nodes.forEach(function(n){n.cx=n.tx;n.cy=n.ty;n.cs=n.ts});
    var cur=-1;
    function frame(now){
      var t=(now-t0)/1000; c.clearRect(0,0,W,H);
      if(cur!=mode){layoutTargets(mode);cur=mode}
      var par=o.parallax||0;
      var pos=nodes.map(function(n){
        n.cx+=(n.tx-n.cx)*.045; n.cy+=(n.ty-n.cy)*.045; n.cs+=(n.ts-n.cs)*.06;
        var dr=reduce?0:1, ox=Math.sin(t*.4+n.ph)*.008*dr, oy=Math.cos(t*.35+n.ph)*.008*dr;
        var px=(n.cx+ox)*W - mx*par*n.z*60, py=(n.cy+oy)*H - my*par*n.z*40 - sx*par*(n.z-.5)*.18;
        return [px,py];});
      edges.forEach(function(e){var a=pos[e[0]],b=pos[e[1]], z=(nodes[e[0]].z+nodes[e[1]].z)/2;
        c.strokeStyle=(o.dark?'rgba(200,180,255,':'rgba(90,70,140,')+(.10+.22*z)*(o.edge||1)+')'; c.lineWidth=.6+z*.9;
        c.beginPath();c.moveTo(a[0],a[1]);c.lineTo(b[0],b[1]);c.stroke();});
      nodes.forEach(function(n,i){var p=pos[i]; c.globalAlpha=.35+.65*n.z; c.fillStyle=P[n.k]; c.beginPath();c.arc(p[0],p[1],n.cs*(.6+n.z*.6),0,6.283);c.fill();
        if(o.glow&&n.z>.8){c.globalAlpha=.18;c.beginPath();c.arc(p[0],p[1],n.cs*2.6,0,6.283);c.fill()}});
      c.globalAlpha=1; if(!reduce)requestAnimationFrame(frame);
    }
    requestAnimationFrame(frame); return api;
  };
})();
