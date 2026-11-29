  // ==== hito: catedral ====
  // Catedral de San Agustín, on the plaza's west side, facing east; built on S (its windows are drawn, not shaded).
  // What is measured is in config/hitos/catedral.json (hitoSpec; shared with the close-up model in 3D,
  // modelo3d/modelos/catedral.gd): the OSM ids (church w114237041, bell tower w798980080, front steps w799225255),
  // the frame (landmark.py frame catedral 114237041: v runs along the nave toward the apse, west, u toward 1 Norte),
  // the footprint, each piece's extents and heights with the dated photos that back it (Wikimedia Commons,
  // 2017–2024, measured against the tower's OSM width; `python3 pipeline/hitos_spec.py catedral` lists them) and
  // what is approximate: the nave's and aisles' exact widths, the transept ends, apse and sacristy (no photos of the
  // west side), the roofs' pitch. Here, only how the page draws it: at its 0.5 m grain (the façade's arches and the
  // tower's bands differ from the 3D's: `hitos_spec.py difs`). Night glow in the façade windows is licence.
  // Method: docs/METODOLOGIA.md §9; style: docs/ESTETICA.md.
  {const {F,pz,fp,col,own}=hitoSpec('catedral'),{G,Gs,V,N3,R}=F;
    const K={...KH,brick:col('ladrillo'),brick2:col('ladrillo2'),whiteSh:col('blanco_s'),
      tile:col('teja'),tile2:col('teja2'),
      bell:col('campana'),spire:col('chapitel')};
    const {box,WL,WV,WU,rect,arch,glass,roof}=facade(S,F,K);
    // footprint (OSM church + tower + steps); it levels the ground and keeps the city off it. The pad takes the plaza's
    // level: pads within ~80 m share terrain nodes and the last one registered wins, which tilted the plaza's west side
    occMark(fp);S.dy=MODELS['plaza-de-armas'].pad;PADS.push([Math.min(...fp.map(p=>p[0])),Math.min(...fp.map(p=>p[1])),Math.max(...fp.map(p=>p[0])),Math.max(...fp.map(p=>p[1])),S.dy]);
    // front steps (OSM stairs): a landing and two treads, in two tones
    {const e=pz.escalinata,[a,b]=e.u;
      box(a,e.v[2],b,e.fondo,0.3,e.h[2],K.step2,K.step);box(a,e.v[1],b,e.v[2],0.3,e.h[1],K.step2,K.step2);box(a,e.v[0],b,e.v[1],0.3,e.h[0],K.step2,K.step);}
    // aisles: brick to their height under a shed roof that climbs to the nave; arched windows in bays between white
    // pilasters, a white band and plinth. South aisle from its outer wall to the nave, north likewise
    const LA=pz.naves_laterales,NV=pz.nave,[NU0,NU1]=NV.u,[V0,V1]=LA.v,AH=LA.alto,BAY=(V1-V0)/LA.tramos;
    for(const [u0,u1,uo,sg] of [[LA.u[0],NU0,LA.u[0],-1],[NU1,LA.u[1],LA.u[1],1]]){const hi=u=>AH+LA.sube*Math.abs(u-uo)/(u1-u0);
      box(u0,V0,u1,V1,0.3,AH,K.brick,K.brick,false);
      for(let v=V0,k=0;v<V1-1e-6;v+=BAY,k++){const e=v+BAY,ui=sg<0?NU0:NU1,c=k%2?K.tile2:K.tile;
        S.face([V(uo+sg*.5,v,AH-.1),V(uo+sg*.5,e,AH-.1),V(ui,e,AH+LA.sube),V(ui,v,AH+LA.sube)],N3(sg*LA.sube,0,u1-u0),c);}
      const w=WU(uo,sg);rect(w,V0,V1,0.3,1.1,K.plinth);rect(WU(uo,sg,.09),V0,V1,6.3,6.75,K.white);
      for(let v=V0;v<=V1+1e-6;v+=BAY)rect(WU(uo,sg,.12),Math.max(V0,v-.3),Math.min(V1,v+.3),0.3,AH,K.white);
      for(let v=V0+BAY/2;v<V1;v+=BAY)glass(w,v,1.2,3,5.8);
      // the aisle's front: brick up to the roof's slope, white coping along it, a door in a white frame
      const f=WV(V0,-1,0),fc=WV(V0,-1,.1),a0=sg<0?u0:u1,a1=sg<0?u1-1:u0+1;
      S.face([f.q(a0,AH),f.q(a1,AH),f.q(a1,hi(a1))],f.n,K.brick);
      S.face([fc.q(a0,hi(a0)-.4),fc.q(a1,hi(a1)-.4),fc.q(a1,hi(a1)+.1),fc.q(a0,hi(a0)+.1)],fc.n,K.white);
      const fd=WV(V0,-1),dc=(u0+u1)/2+(sg<0?-.5:.3);rect(fd,Math.min(a0,a1),Math.max(a0,a1),0.3,1.0,K.plinth);rect(WV(V0,-1,.09),Math.min(a0,a1),Math.max(a0,a1),6.3,6.75,K.white);
      rect(WV(V0,-1,.12),uo-sg*.7,uo,0.3,AH,K.white);rect(fd,dc-1.5,dc+1.5,1.0,4.4,K.white);rect(WV(V0,-1,.1),dc-1.1,dc+1.1,0.9,4.0,K.door);}
    // nave: brick to its eaves, clerestory pairs between white pilasters above the aisles, white cornice, tiled roof
    const NH=NV.alto,[RV0,RV1]=NV.techo_v;
    box(NU0,NV.v[0],NU1,NV.v[1],0.3,NH,K.brick,K.brick,false);
    for(const [u,sg] of [[NU0,-1],[NU1,1]]){const w=WU(u,sg);rect(WU(u,sg,.12),RV0,V1,NH-.6,NH,K.white);
      for(let v=V0;v<=V1+1e-6;v+=BAY)rect(w,Math.max(RV0,v-.3),Math.min(V1,v+.3),AH+LA.sube,NH-.6,K.white);
      for(let v=V0+BAY/2;v<V1;v+=BAY)for(const d of [-.75,.75])arch(w,v+d,.8,11,13.6,K.glass);}
    roof('v',RV0,RV1,NU0,NU1,NH,NV.cumbrera,BAY,[0,1]);
    // transept: arms beyond the aisles, ridge across the nave; tall windows
    const CR=pz.crucero,[CU0,CU1]=CR.u,[CV0,CV1]=CR.v;
    box(CU0,CV0,CU1,CV1,0.3,CR.alto,K.brick,K.brick,false);roof('u',CU0,CU1,CV0,CV1,CR.alto,CR.cumbrera,BAY);
    for(const [u,sg] of [[CU0,-1],[CU1,1]]){const w=WU(u,sg);rect(w,CV0,CV1,0.3,1.1,K.plinth);glass(w,(CV0+CV1)/2,2.6,4,11);
      for(const v of [CV0,CV1-.6])rect(WU(u,sg,.1),v,v+.6,0.3,CR.alto,K.white);}
    for(const [v,sg,us,h0] of [[CV0,-1,[-14,20],3.5],[CV1,1,[-13.5,18.5],8]]){const w=WV(v,sg);
      for(const u of us)glass(w,u,1.4,h0,12);}
    // chancel and apse: a lower block with a hipped roof and a segmental apse (OSM) under a half cone, white plinth,
    // band and cornice, a window in each face of the curve
    const AB=pz.abside,[c0,c1,c2,c3]=AB.caja;
    box(c0,c1,c2,c3,0.3,AB.alto,K.brick,K.brick,false);pyramid(S,R(c0-.4,c1-.4,c2+.4,c3+.4),AB.alto,3,K.tile);
    {const [cu,cv]=AB.centro,r=AB.radio,[t0,t1]=AB.arco,n=AB.caras,ah=AB.alto_abside,arc=[];
      for(let i=0;i<=n;i++){const t=(t0+(t1-t0)*i/n)*Math.PI/180;arc.push([cu+r*Math.cos(t),cv+r*Math.sin(t)]);}
      S.prism(Gs(arc),0.3,ah,K.brick,K.brick,false);
      for(let i=0;i<n;i++){const a=arc[i],b=arc[i+1],m=[(a[0]+b[0])/2-cu,(a[1]+b[1])/2-cv],L=Math.hypot(...m),out=[m[0]/L,m[1]/L];
        const w=WL(a,b,out),wl=WL(a,b,out,.1),A0=[a[0]+out[0]*.4,a[1]+out[1]*.4],B0=[b[0]+out[0]*.4,b[1]+out[1]*.4];
        rect(w,0,w.L,0.3,1.3,K.plinth);rect(w,0,w.L,5.8,6.3,K.white);rect(wl,0,w.L,ah-.6,ah,K.white);glass(w,w.L/2,.9,7,9.8);
        S.face([V(...A0,ah),V(...B0,ah),V(cu,...AB.cuspide)],null,i%2?K.tile2:K.tile);}}
    // sacristy (OSM, north of the chancel): flat roof behind a white cornice
    {const [s0,s1,s2,s3]=pz.sacristia.caja,sh=pz.sacristia.alto;
      box(s0,s1,s2,s3,0.3,sh,K.brick,K.flat);rect(WV(s3,1),s0,s2,6.5,sh,K.white);rect(WU(s2,1),s1,s3,6.5,sh,K.white);
      for(const u of [16,20])rect(WV(s3,1),u-.6,u+.6,3,5,K.glass);}
    // round baptistery south of the façade (OSM): half drum with a white plinth and cornice
    {const BA=pz.bautisterio,[bu,bv]=BA.centro,br=BA.radio;
      const half=(r,a0=90)=>{const o=[];for(let i=0;i<=8;i++){const t=(a0+BA.giro*i/8)*Math.PI/180;o.push([bu+r*Math.cos(t),bv+r*Math.sin(t)]);}return Gs(o);};
      S.prism(half(br+.1),0.3,1.2,K.plinth,K.plinth);S.prism(half(br),1.2,BA.alto,K.brick,K.brick);S.prism(half(br+.3),BA.alto,BA.cornisa,K.white,K.flat);}
    // façade: a white frontispiece, 3 m proud of the aisles, with three arched bays (doors under stained glass) and
    // a pediment that stands above the nave roof, an emblem and an iron cross
    const FR=pz.frontis,[FU0,FU1]=FR.u,FM=FR.eje,[FV0,FV1]=FR.v,FH=FR.hombros,FA=FR.vertice;
    box(FU0,FV0,FU1,FV1,0.3,FH,K.white,K.white);
    {const Q=(u,v,h)=>V(u,v,h);S.face([Q(FU0,FV0,FH),Q(FU1,FV0,FH),Q(FU1,FV0,FH+.3),Q(FM,FV0,FA),Q(FU0,FV0,FH+.3)],N3(0,-1),K.white);
      S.face([Q(FU0,FV1,FH),Q(FU1,FV1,FH),Q(FU1,FV1,FH+.3),Q(FM,FV1,FA),Q(FU0,FV1,FH+.3)],N3(0,1),K.white);
      S.face([Q(FU0-.3,FV0-.3,FH+.1),Q(FM,FV0-.3,FA+.1),Q(FM,FV1+.3,FA+.1),Q(FU0-.3,FV1+.3,FH+.1)],N3(-3.3,0,7),K.whiteSh);
      S.face([Q(FU1+.3,FV0-.3,FH+.1),Q(FM,FV0-.3,FA+.1),Q(FM,FV1+.3,FA+.1),Q(FU1+.3,FV1+.3,FH+.1)],N3(3.3,0,7),K.whiteSh);}
    const fw=WV(FV0,-1);
    for(const [u,wd,top] of FR.arcos){arch(fw,u,wd,0.3,top,K.whiteSh);
      glass(WV(FV0,-1,.12),u,wd-.6,6,top-.5);rect(WV(FV0,-1,.12),u-wd/2+.4,u+wd/2-.4,0.3,3.7,K.door);}
    rect(WV(FV0,-1,.12),FM-.5,FM+.5,4.3,5.7,K.white);rect(fw,FM-.5,FM+.5,18.1,19.1,K.whiteSh);
    box(FM-.2,-30.4,FM+.2,-30,20.2,FR.cruz,K.iron,K.iron);box(FM-.7,-30.4,FM+.7,-30,21.4,21.8,K.iron,K.iron);
    // bell tower (OSM, ~5.6 × 6.3 m, drawn square): white plinth; brick shaft with white corner piers and bands in
    // stages, a pair of slit windows per stage and face; a setback at 15 m; balustrade, white belfry with three
    // arched openings a side, cornice and spire
    {const TW=pz.campanario,[tu,tv]=TW.centro,sq=(h0,h1,a,wall,top)=>box(tu-a,tv-a,tu+a,tv+a,h0,h1,wall,top);
      const faces=(a,o)=>[[[tu-a,tv-a],[tu+a,tv-a],[0,-1]],[[tu+a,tv-a],[tu+a,tv+a],[1,0]],[[tu+a,tv+a],[tu-a,tv+a],[0,1]],[[tu-a,tv+a],[tu-a,tv-a],[-1,0]]].map(([a0,b0,out])=>WL(a0,b0,out,o));
      sq(0.3,TW.zocalo[1],TW.zocalo[0],K.white,K.white);
      for(const [h0,h1,a,st] of TW.cuerpos){sq(h0,h1,a,K.brick,K.brick);
        for(const [x,y] of [[-1,-1],[1,-1],[1,1],[-1,1]])box(tu+x*(a+.08)-(x>0?.9:0),tv+y*(a+.08)-(y>0?.9:0),tu+x*(a+.08)+(x<0?.9:0),tv+y*(a+.08)+(y<0?.9:0),h0,h1,K.white,K.white);
        const bands=[h0,...st,h1];for(const b of st)sq(b-.22,b+.22,a+.1,K.white,K.white);sq(h1-.45,h1,a+.12,K.white,K.white);
        for(const w of faces(a,.06))for(let k=0;k<bands.length-1;k++){const m=(bands[k]+bands[k+1])/2;for(const d of [-.45,.45])rect(w,w.L/2+d-.22,w.L/2+d+.22,m-.3,m+.8,K.bell);}}
      const [l0,l1,la]=TW.balaustrada,[g0,g1,ga]=TW.campanas,[k0,k1,ka]=TW.cornisa,[p0,,pa]=TW.chapitel;
      sq(l0,l1,la,K.white,K.white);for(const w of faces(la,.06))for(let k=0;k<5;k++){const s=.8+k*(w.L-1.6)/4;rect(w,s-.22,s+.22,l0+.3,l1-.35,K.whiteSh);}
      sq(g0,g1,ga,K.white,K.white);for(const w of faces(ga,.06))for(const d of [-1.15,0,1.15])arch(w,w.L/2+d,.62,g0+.6,g1-.6,K.bell);
      sq(k0,k1,ka,K.white,K.white);pyramid(S,R(tu-pa,tv-pa,tu+pa,tv+pa),p0,TW.chapitel_alto,K.spire);}
    // the façade's windows glow at night
    for(const [u] of FR.arcos){const g=G(u,FV0-.8);GLOW.push(g[0],S.dy+10,g[1]);}
    const mc=G(...own.centro);MODELS.catedral={x:mc[0],y:mc[1],h:own.alto};S.dy=0;}
