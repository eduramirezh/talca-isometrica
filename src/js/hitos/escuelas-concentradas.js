  // ==== hito: escuelas-concentradas ====
  // Escuelas Concentradas (1939–1941, Monumento Histórico 2013), on the north half of the block between 3 and 4
  // Oriente, facing Plaza Cienfuegos and 1 Sur; drawn on S. Closed since the 2010 earthquake. What is measured lives
  // in its spec, config/hitos/escuelas-concentradas.json (hitoSpec; shared with the close-up model in 3D,
  // modelo3d/modelos/escuelas_concentradas.gd): the OSM ids (the U-shaped school w110971696, open to 1 Norte, and the
  // plaza w107754260), the frame (u = grid x, east; v = grid y, north), each wing's box, the one-storey red block with
  // its rounded corner, the clock tower, the plaza, the yard and its courts, with the dated photos that back each piece
  // (Commons 2013–2018, Mapillary 2018, the Esri imagery) and what is approximate. Here, only the page's drawing:
  // a red ground floor and a cream upper floor with ribbon windows under a pale coping (the page draws the wings lower
  // than measured: `hitos_spec.py difs`), the tower's orange piers, slit windows, round clock and sign band, the
  // plaza's paving, lawn and amphitheatre in two-tone steps, the yard's courts. No lights.
  {const {F,pz,fp,col,own}=hitoSpec('escuelas-concentradas'),{G,Gs,V,R}=F,fa=own.fachadas,RT=own.ritmo;
    const K={...KH,red:col('rojo'),red2:col('rojo2'),cream:col('crema'),white:col('blanco'),roof:col('techo'),orange:col('naranja'),
      board:col('tablero'),dark:col('oscuro'),sign:col('letrero'),
      yard:col('patio'),clay:col('arcilla'),court:col('cancha'),line:col('linea'),pave:col('baldosa'),pave2:col('baldosa2'),lawn:col('pasto')};
    const {box,WL,WV,rect}=facade(S,F,K);
    const quad=([u0,v0,u1,v1])=>[[u0,v0],[u1,v0],[u1,v1],[u0,v1]],ext=(q,i,f)=>f(...q.map(p=>p[i]));
    const wings=[pz.ala_sur,pz.ala_suroeste,pz.ala_poniente,pz.ala_sureste,pz.ala_oriente],BL=pz.bloque,bq=BL.planta;
    NOLOTS.push(fp);
    const occs=[...wings.map(w=>quad(w.caja)),quad([ext(bq,0,Math.min),ext(bq,1,Math.min),ext(bq,0,Math.max),ext(bq,1,Math.max)]),quad(pz.plaza.occ)];
    occs.forEach(q=>occMark(Gs(q)));
    {const p=own.planta;S.dy=padAt(G(ext(p,0,Math.min),0)[0],G(0,ext(p,1,Math.min))[1],G(ext(p,0,Math.max),0)[0],G(0,ext(p,1,Math.max))[1]);}
    // Plaza Cienfuegos in front: paving, a lawn strip with a central walk, the amphitheatre in two-tone steps
    S.flat(Gs(quad(pz.plaza.caja)),pz.plaza.h,K.pave);
    for(const p of [pz.pasto_poniente,pz.pasto_oriente])S.quadXY(R(...p.caja),p.h,K.lawn);
    {const AN=pz.anfiteatro,[cu,cv]=AN.centro;
      for(let k=0;k<AN.gradas;k++){const r0=AN.r-k*AN.paso,r1=r0-AN.paso,h=AN.h+k*AN.sube,arc=[];for(let i=0;i<=AN.n;i++){const t=Math.PI*i/AN.n;arc.push([Math.cos(t),Math.sin(t)]);}
        for(let i=0;i<AN.n;i++)S.face([V(cu+arc[i][0]*r0,cv+arc[i][1]*r0,h),V(cu+arc[i+1][0]*r0,cv+arc[i+1][1]*r0,h),V(cu+arc[i+1][0]*r1,cv+arc[i+1][1]*r1,h),V(cu+arc[i][0]*r1,cv+arc[i][1]*r1,h)],[0,1,0],k%2?K.pave2:K.pave);}}
    // schoolyard with two courts
    S.flat(Gs(quad(pz.patio.caja)),pz.patio.h,K.yard);
    for(const [n,c] of [['cancha_poniente_borde',K.line],['cancha_poniente',K.clay],['cancha_oriente_borde',K.line],['cancha_oriente',K.court]])S.quadXY(R(...pz[n].caja),pz[n].h,c);
    // the U: a red ground floor and a cream upper floor under a flat roof with a pale cornice
    const GF=own.pb,TOP=pz.ala_sur.h[1];
    for(const w of wings){const [u0,v0,u1,v1]=w.caja;box(u0,v0,u1,v1,w.h[0],GF,K.red,K.red,false);box(u0,v0,u1,v1,GF,w.h[1],K.cream,K.roof);}
    // a façade from a to b (u,v) facing out: boarded and glazed windows below, ribbon windows above between piers
    const floors=(a,b,out,skip)=>{const w=WL(a,b,out),wb=WL(a,b,out,.09),n=Math.max(1,Math.round(w.L/RT.bahia)),bw=w.L/n,[bW,b0,b1]=RT.bajo;
      rect(wb,0,w.L,TOP-RT.remate,TOP,K.white);rect(w,0,w.L,RT.zocalo[0],RT.zocalo[1],K.red2);
      for(let k=0;k<n;k++){const c=(k+.5)*bw;if(skip&&c>skip[0]&&c<skip[1])continue;
        rect(w,c-bw/2+RT.margen,c+bw/2-RT.margen,RT.alto[0],RT.alto[1],k%2?K.glass2:K.glass);rect(w,c-bW/2,c+bW/2,b0,b1,k%3===1?K.glass:K.board);}};
    for(const [a,b,out,skip] of own.caras)floors(a,b,out,skip);
    // the one-storey red block with a rounded corner at the south-east end
    {S.prism(Gs(bq),BL.h[0],BL.h[1],K.red,K.roof);const w=WV(bq[0][1],-1),wb=WV(bq[0][1],-1,.09),s0=bq[0][0],s1=bq[1][0],vn=fa.bloque.vanos[0];
      rect(wb,s0,s1,BL.h[1]-.5,BL.h[1],K.white);rect(w,s0,s1,RT.zocalo[0],RT.zocalo[1],K.red2);
      for(const e of vn.en){const c=(s0+s1)/2+e;rect(w,c-vn.w/2,c+vn.w/2,RT.bloque[0],RT.bloque[1],K.glass);}}
    // clock tower: orange piers framing two slit windows, a round clock and a sign band at the top
    {const TW=pz.torre,[u0,v0,u1,v1]=TW.caja,pl=fa.torre.pilastras,sl=fa.torre.vanos[0],RL=pz.reloj;
      box(u0,v0,u1,v1,TW.h[0],TW.h[1],K.cream,K.roof);
      const w=WV(v0,-1),wp=WV(v0,-1,.12);rect(w,u0,u1,TW.h[0],GF,K.red);
      for(const e of pl.en){const s=e-pl.w/2;rect(wp,s,s+pl.w,TW.h[0],TW.h[1],K.orange);}
      for(const e of sl.en){const s=e-sl.w/2;rect(WV(v0,-1,.09),s,s+sl.w,TW.ranuras[0],TW.ranuras[1],K.dark);}
      for(const d of RL.discos)rect(w,...d,K.dark);rect(wp,...RL.centro,K.white);rect(w,...RL.letrero,K.sign);}
    const mc=G(...own.centro);MODELS['escuelas-concentradas']={x:mc[0],y:mc[1],h:own.alto};S.dy=0;}
