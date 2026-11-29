  // ==== hito: mercado-central ====
  // Mercado Central (1890, Monumento Histórico 1998), the whole block between 4 and 5 Oriente, 1 Sur and 1 Norte;
  // drawn on S. What is measured lives in its spec, config/hitos/mercado-central.json (hitoSpec; shared with the
  // close-up model in 3D, modelo3d/modelos/mercado_central.gd): the OSM ids (the perimeter range w114237042, the
  // central hall w110971686, the north shed w798984630 and the corner shops), the frame (u = grid x, east; v = grid
  // y, north), the footprint, the colours, each body's box and heights, the bay and the bands of each front, the
  // hall's roof profile and the mural, with the photos that back each piece (dates and licences) and what is
  // approximate. Here is only the page's drawing, in pixel art: since the 2010 earthquake and the fires of 2014 the
  // market is closed, fenced and roofed with rusty iron; white stucco range with a cornice, pilasters, shop fronts
  // and mezzanine windows; entrance pavilions with a big arch closed by an iron grille between two smaller arches;
  // corner pavilions on 1 Sur; a hall in three roof bays, each a lantern and a curved slope; the mural of the north
  // wall as colour blocks. No night lights: the building is closed.
  {const {F,pz,fp,col,own}=hitoSpec('mercado-central'),{G,Gs,V,N3}=F,fa=own.fachadas;
    const K={...KH,wall:col('muro'),wallIn:col('muro_int'),white:col('blanco'),whiteSh:col('blanco_s'),plinth:col('zocalo'),
      tile:col('oxido'),tile2:col('oxido2'),gable:col('muro'),shed:col('galpon'),shed2:col('galpon2'),
      hall:col('nave'),lantern:col('linterna'),slope:col('faldon'),slope2:col('faldon2'),
      shutter:col('cortina'),yard:col('patio'),mural:pz.mural.colores.map(h=>C('#'+h))};
    const {box,WL,WV,WU,rect,arch,roof}=facade(S,F,K),shedRoof=facade(S,F,{...K,tile:K.shed,tile2:K.shed2}).roof;
    // the bodies' boxes [u0,v0,u1,v1]: south, west and east wings, north shed, hall, passage, courtyard; the block
    const bS=pz.ala_sur.caja,bW=pz.ala_poniente.caja,bE=pz.ala_oriente.caja,bN=pz.galpon_norte.caja,bH=pz.nave.caja,
      bP=pz.pasaje.caja,bY=pz.patio.caja,U0=bW[0],U1=bE[2],V0=bS[1],V1=bW[3],eq=pz.esquina_sw.planta;
    occMark(fp);S.dy=padAt(G(U0,0)[0],G(0,V0)[1],G(U1,0)[0],G(0,V1)[1]);
    // edges of a convex (u,v) polygon as walls facing out, details o metres in front
    const edges=(q,o)=>{let cu=0,cv=0;q.forEach(p=>{cu+=p[0]/q.length;cv+=p[1]/q.length;});
      return q.map((a,i)=>{const b=q[(i+1)%q.length],du=b[0]-a[0],dv=b[1]-a[1],L=Math.hypot(du,dv);let out=[dv/L,-du/L];
        if(out[0]*((a[0]+b[0])/2-cu)+out[1]*((a[1]+b[1])/2-cv)<0)out=[-out[0],-out[1]];return WL(a,b,out,o);});};
    const H=pz.ala_sur.h[1],PH=fa.frente.alto,hN=pz.galpon_norte.h[1]; // eaves of the range, top of its street parapet, the shed
    // courtyard (rubble and gravel since the market closed)
    S.flat(F.R(...bY),pz.patio.h,K.yard);
    // the range: south wing with the chamfered corners, west and east wings, north shed; rusty iron roofs behind a
    // white parapet on the street side
    S.prism(Gs([eq[0],eq[1],[-eq[1][0],eq[1][1]],[-eq[0][0],eq[0][1]],[U1,bS[3]],[U0,bS[3]]]),0.3,H,K.wall,K.wall,false);
    box(bW[0],bS[3],bW[2],bW[3],0.3,H,K.wall,K.wall,false);box(bE[0],bS[3],bE[2],bE[3],0.3,H,K.wall,K.wall,false);
    box(...bN,0.3,hN,K.wall,K.wall,false);
    {const rs=pz.ala_sur.techo.alto,rn=pz.galpon_norte.techo.alto;
      roof('v',-34,V1,-53.4,bW[2],H,rs,6,[0,1]);roof('v',-34,V1,bE[0],53.4,H,rs,6,[0,1]);roof('u',-47.5,47.5,-43.4,bS[3],H,rs,6,[0,0]);
      shedRoof('u',-47.5,47.5,bN[1],61.4,hN,rn,8,[0,0]);}
    box(-45,V0,45,-43.6,H-.2,PH,K.wall,K.white);box(U0,bW[1],-53.6,V1,H-.2,PH,K.wall,K.white);box(53.6,bE[1],U1,V1,H-.2,PH,K.wall,K.white);
    // street fronts in bays: white pilasters, plinth, shop fronts (shuttered), a band, mezzanine windows, cornice
    const front=(a,b,out,skip)=>{const tp=fa.frente,[sh,wn]=tp.vanos,zp=tp.zocalo[0];
      const w=WL(a,b,out),wb=WL(a,b,out,.09),wp=WL(a,b,out,.12),n=Math.round(w.L/tp.bahia),bw=w.L/n;
      rect(w,0,w.L,0.3,zp,K.plinth);rect(wb,0,w.L,tp.bandas[0][0],tp.bandas[0][1],K.white);rect(wb,0,w.L,tp.cornisa.h[0],tp.cornisa.h[1],K.white);rect(wb,0,w.L,PH-.35,PH,K.white);
      for(let k=0;k<=n;k++)rect(wp,Math.max(0,k*bw-.3),Math.min(w.L,k*bw+.3),0.3,PH-.35,K.white);
      for(let k=0;k<n;k++){const c=(k+.5)*bw;if(skip&&c>skip[0]&&c<skip[1])continue;
        rect(w,c-sh.w/2,c+sh.w/2,sh.h[0],sh.h[1],K.shutter);rect(w,c-1.05,c+1.05,wn.h[0],wn.h[1],k%2?K.glass2:K.glass);}};
    front([bS[0],V0],[bS[2],V0],[0,-1],[34,54]);front([U0,V1],[U0,bW[1]],[-1,0],[44,64]);front([U1,bE[1]],[U1,V1],[1,0],[33,53]);
    // entrance pavilions: a block above the range with a big arch closed by an iron grille between two smaller
    // arches, white pilasters, cornice and a stepped attic; the 1 Sur one opens the passage to the hall
    const pav=(a,b,out,dp,hp)=>{const tp=fa.pabellon,[gr,sd]=tp.vanos,zp=tp.zocalo[0],[c0,c1]=tp.cornisa.h;
      const L=Math.hypot(b[0]-a[0],b[1]-a[1]),du=(b[0]-a[0])/L,dv=(b[1]-a[1])/L,bk=[-out[0]*dp,-out[1]*dp];
      const q=[a,b,[b[0]+bk[0],b[1]+bk[1]],[a[0]+bk[0],a[1]+bk[1]]];
      box(Math.min(...q.map(p=>p[0])),Math.min(...q.map(p=>p[1])),Math.max(...q.map(p=>p[0])),Math.max(...q.map(p=>p[1])),0.3,hp,K.wall,K.flat);
      const w=WL(a,b,out),wb=WL(a,b,out,.09),wp=WL(a,b,out,.12),m=L/2;
      rect(w,0,L,0.3,zp,K.plinth);rect(wb,0,L,tp.bandas[0][0],tp.bandas[0][1],K.white);rect(wb,0,L,c0,c1,K.white);
      for(const s of [0,L-1])rect(wp,s,s+1,0.3,c0,K.white);
      arch(w,m,6,zp,tp.bandas[0][0],K.white);arch(wp,m,gr.w,zp,gr.h[1],K.iron);
      for(const d of sd.en){arch(w,m+d,2.8,zp,7.2,K.white);arch(wp,m+d,sd.w,zp,sd.h[1],K.glass);}
      const c=[a[0]+du*m,a[1]+dv*m],t=[du,dv];
      for(const [hw,h0,h1] of tp.remate){const p0=[c[0]-t[0]*hw,c[1]-t[1]*hw],p1=[c[0]+t[0]*hw,c[1]+t[1]*hw],k=[-out[0]*.8,-out[1]*.8];
        const qq=[p0,p1,[p1[0]+k[0],p1[1]+k[1]],[p0[0]+k[0],p0[1]+k[1]]];
        box(Math.min(...qq.map(p=>p[0])),Math.min(...qq.map(p=>p[1])),Math.max(...qq.map(p=>p[0])),Math.max(...qq.map(p=>p[1])),h0,h1,K.white,K.white);}};
    {const s=pz.pabellon_sur,w=pz.pabellon_poniente,e=pz.pabellon_oriente,cs=s.caja,cw=w.caja,ce=e.caja;
      pav([cs[0],cs[1]],[cs[2],cs[1]],[0,-1],cs[3]-cs[1],s.h[1]);pav([cw[0],cw[3]],[cw[0],cw[1]],[-1,0],cw[2]-cw[0],w.h[1]);
      pav([ce[2],ce[1]],[ce[2],ce[3]],[1,0],ce[2]-ce[0],e.h[1]);}
    // corner pavilions on 1 Sur: chamfered, a door under an arch on the chamfer, arched windows on the streets
    for(const sg of [-1,1]){const tp=fa.esquina,zp=tp.zocalo[0],hc=pz.esquina_sw.h[1],q=eq.map(p=>[p[0]*sg,p[1]]);if(sg>0)q.reverse();
      S.prism(Gs(q),0.3,hc,K.wall,K.flat);
      const ew=edges(q,.06),eb=edges(q,.09),ep=edges(q,.12);
      for(let i=0;i<q.length;i++){const w=ew[i],a=q[i],b=q[(i+1)%q.length];
        if(Math.abs(a[0])===44&&Math.abs(b[0])===44||a[1]===-35&&b[1]===-35)continue; // the inner sides
        rect(w,0,w.L,0.3,zp,K.plinth);rect(eb[i],0,w.L,tp.bandas[0][0],tp.bandas[0][1],K.white);rect(eb[i],0,w.L,tp.cornisa.h[0],tp.cornisa.h[1],K.white);
        if(a[0]!==b[0]&&a[1]!==b[1]){arch(w,w.L/2,3.6,zp,7.6,K.white);arch(ep[i],w.L/2,2.6,zp,7.1,K.door);}
        else{arch(w,w.L/2,2.6,zp,7.2,K.white);arch(ep[i],w.L/2,1.8,1.2,6.8,K.glass);}}}
    // inner faces on the courtyard: plain, with doors
    for(const [w,s0,s1] of [[WV(bY[1],1),bY[0],bY[2]],[WU(bY[0],1),bY[1],bY[3]],[WU(bY[2],-1),bY[1],bY[3]],[WV(bY[3],-1),bY[0],bY[2]]])
      for(let s=s0+4;s<s1-2;s+=8)rect(w,s-1,s+1,0.3,3,K.door);
    // passage from 1 Sur to the hall
    box(...bP,0.3,pz.pasaje.h[1],K.wallIn,K.flat);
    // the hall: plain walls with a row of arched windows and a cornice, three roof bays from south to north, each a
    // curved slope (three facets in two tones) up to a flat lantern with a skylight strip and a clerestory facing north
    {const tp=fa.nave,wn=tp.vanos[0],HH=pz.nave.h[1],R=pz.nave.techo,ua=bH[0]-R.alero,ub=bH[2]+R.alero,[lw,lh]=R.linterna,vn=R.frente.ventanas;
      box(...bH,0.3,HH,K.hall,K.hall,false);
      for(const [w,s0,s1] of [[WV(bH[1],-1),bH[0],bH[2]],[WV(bH[3],1),bH[0],bH[2]],[WU(bH[0],-1),bH[1],bH[3]],[WU(bH[2],1),bH[1],bH[3]]]){
        rect(w,s0,s1,0.3,tp.zocalo[0],K.plinth);for(let s=s0+3;s<s1-2;s+=tp.bahia)arch(w,s,wn.w,wn.h[0],wn.h[1],K.glass);}
      for(const [w,s0,s1] of [[WV(bH[1],-1,.09),bH[0],bH[2]],[WV(bH[3],1,.09),bH[0],bH[2]],[WU(bH[0],-1,.09),bH[1],bH[3]],[WU(bH[2],1,.09),bH[1],bH[3]]])rect(w,s0,s1,tp.cornisa.h[0],tp.cornisa.h[1],K.white);
      const L=(bH[3]-bH[1])/R.n;for(let k=0;k<R.n;k++){const va=bH[1]+k*L,vb=va+L,pr=R.faldon.map(([d,h])=>[va+d,h]).concat([[vb-lw,lh],[vb,lh]]);
        for(let i=0;i<pr.length-2;i++){const [v0,h0]=pr[i],[v1,h1]=pr[i+1];S.face([V(ua,v0,h0),V(ub,v0,h0),V(ub,v1,h1),V(ua,v1,h1)],N3(0,-(h1-h0),v1-v0),i%2?K.slope2:K.slope);}
        S.face([V(ua,vb-lw,lh),V(ub,vb-lw,lh),V(ub,vb,lh),V(ua,vb,lh)],[0,1,0],K.lantern);
        for(let u=-24;u<26;u+=6)S.face([V(u,vb-3.6,13.63),V(u+3.6,vb-3.6,13.63),V(u+3.6,vb-2.6,13.63),V(u,vb-2.6,13.63)],[0,1,0],K.glass);
        const cw=WV(vb,1,.02);rect(cw,ua,ub,HH,lh,K.wallIn);for(let u=-25;u<26;u+=vn[0])rect(WV(vb,1,.06),u,u+vn[1],vn[2],vn[3],K.glass);
        for(const [u,sg] of [[ua,-1],[ub,1]])S.face(pr.concat([[vb,HH]]).map(([v,h])=>V(u,v,h)),N3(sg,0),K.hall);}}
    // the mural on the 1 Norte wall, in blocks of colour; plain corner shops at both ends
    {const M=pz.mural,tp=fa.local_norte,sh=tp.vanos[0],w=WV(M.v,1),wb=WV(M.v,1,.09);let s=M.u[0],k=0;const ws=M.anchos;
      while(s<M.u[1]){const e=Math.min(M.u[1],s+ws[k%8]);rect(w,s,e,M.h[0],M.h[1],K.mural[k%8]);rect(w,s,e,M.h[1],M.h[2],K.mural[(k*3+5)%8]);s=e;k++;}
      rect(w,bN[0],bN[2],0.3,0.9,K.plinth);rect(wb,bN[0],bN[2],5.8,hN,K.white);
      for(const [a,b] of [[U0,bN[0]],[bN[2],U1]]){rect(w,a,b,0.3,0.9,K.plinth);for(let u=a+2.2;u<b-1;u+=tp.bahia){rect(w,u-1.4,u+1.4,sh.h[0],sh.h[1],K.shutter);rect(w,u-1,u+1,4.5,6.3,K.glass);}}}
    const mc=G(...own.centro);MODELS['mercado-central']={x:mc[0],y:mc[1],h:own.alto};S.dy=0;}
