  // ==== hito: liceo-abate-molina ====
  // Liceo Abate Molina, on the Alameda between 5 and 6 Oriente, drawn on S. What is measured lives in its spec,
  // config/hitos/liceo-abate-molina.json (hitoSpec; shared with the close-up model in 3D,
  // modelo3d/modelos/liceo_abate_molina.gd): the OSM ids (the historic building r9394557, the new range w798161251
  // rebuilt after the 2010 earthquake, the school grounds w798996848), the frame (u east, v north; the front range's
  // face is v=-19, the pavilion's -21), the grounds, the colours, each range's box and which of its sides face a
  // street or the patio, the roofs, the pavilion, the halls, the fence and the statue, with the photos that back each
  // piece (dates and licences) and what is approximate. Here is only the page's drawing, in pixel art: white ranges
  // between cream piers with a window below and an arched one above in each bay, hipped grey metal roofs, a raised
  // cream pavilion with a white centre bay, the "Liceo de Hombres" panel and a flag, the new range plain with a
  // terracotta band, the covered courts with pale green ribbed roofs, the pool hall, the patio with its court, the
  // forecourt's white wall with iron railings, and the Abate Molina statue (1861) on its pedestal in front. The page
  // keeps its own heights (ranges 10 m, pavilion 12.7: `pagina` in the spec; the 2024 photo gives ~9.6 and ~11.8).
  {const {F,pz,fp,col,own}=hitoSpec('liceo-abate-molina'),{G,V,N3,R}=F,fa=own.fachadas;
    const K={...KH,whiteSh:col('blanco_s'),cream:col('crema'),cream2:col('crema2'),
      roof:col('techo'),roof2:col('techo2'),
      newWall:col('nueva'),newBand:col('terracota'),court:col('cancha'),court2:col('cancha2'),hall:col('galpon'),
      pave:col('patio'),pave2:col('antepatio'),pitch:col('multicancha'),line:col('linea'),
      red:col('rojo'),blue:col('azul'),stone:col('piedra'),stone2:col('piedra2'),bronze:col('bronce'),bronze2:col('bronce2'),
      tile:col('techo'),tile2:col('techo2')};
    const {box,WV,WU,rect,arch,hipped}=facade(S,F,K);
    // the grounds: no procedural lots inside the school's fence; level pad under all of it
    const site=fp;
    NOLOTS.push(site);
    S.dy=padAt(Math.min(...site.map(p=>p[0])),Math.min(...site.map(p=>p[1]))-3,Math.max(...site.map(p=>p[0])),Math.max(...site.map(p=>p[1])));
    const bld=(u0,v0,u1,v1)=>occMark(R(u0,v0,u1,v1));
    // hipped roof over a rectangle, eaves at h (0.4 m overhang), ridge rh higher, along its longer side
    const hip=(u0,v0,u1,v1,h,rh,o=.4)=>hipped(u0,v0,u1,v1,h,rh,K.roof,K.roof2,{o});
    // the historic façade: white wall, cream piers between bays, plinth and cornice; a window below and an arched
    // one above in each bay. mk(o) gives the wall at offset o; s0..s1 along it; H the eaves
    const bays=(mk,s0,s1,H,piers=true)=>{const w=mk(.06),n=Math.max(1,Math.round((s1-s0)/fa.frente.bahia)),d=(s1-s0)/n;
      rect(w,s0,s1,0.3,1.1,K.plinth);rect(mk(.09),s0,s1,H-.6,H,K.white);
      if(piers)for(let k=0;k<=n;k++){const s=s0+k*d;rect(mk(.12),Math.max(s0,s-.45),Math.min(s1,s+.45),0.3,H-.6,K.cream);}
      for(let k=0;k<n;k++){const c=s0+(k+.5)*d;rect(w,c-.7,c+.7,1.6,3.6,K.glass);arch(w,c,1.4,5.2,8.2,K.glass);rect(mk(.09),c-.85,c+.85,4.9,5.2,K.whiteSh);}};
    const fU=(u,sg)=>o=>WU(u,sg,o),fV=(v,sg)=>o=>WV(v,sg,o);
    // a range of the historic building (the crujia_* pieces, in the spec's order): its box, the bays on the sides that
    // face a street or the patio («frente» or «lateral» in the spec, in the order of `orden` or S, E, N, W), its roof
    const SIDES='SENW',FRONTS=['frente','lateral'];
    const range=p=>{const [u0,v0,u1,v1]=p.caja,H=p.h[1];box(u0,v0,u1,v1,0.3,H,K.white,K.flat);bld(u0,v0,u1,v1);
      for(const sd of p.orden||SIDES){const l=p.lados[SIDES.indexOf(sd)];if(!FRONTS.includes(l.fachada||l))continue;
        if(sd==='S')bays(fV(v0,-1),u0,u1,H);if(sd==='N')bays(fV(v1,1),u0,u1,H);if(sd==='W')bays(fU(u0,-1),v0,v1,H);if(sd==='E')bays(fU(u1,1),v0,v1,H);}
      hip(u0,v0,u1,v1,H,p.techo.alto);};
    for(const [n,p] of Object.entries(pz))if(n.startsWith('crujia_'))range(p);
    // pavilion: cream mass with a white centre bay, the doorway, the panel and the flag, a little higher
    {const pv=pz.pabellon,[u0,v0,u1,v1]=pv.caja,PH=pv.h[1];box(u0,v0,u1,v1,0.3,PH,K.cream,K.flat);bld(u0,v0,u1,v1);
      const w=WV(v0,-1),w2=WV(v0,-1,.09),w3=WV(v0,-1,.12);
      rect(w,u0,u1,0.3,1.1,K.plinth);rect(w2,u0,u1,PH-.5,PH,K.white);rect(w2,u0,u1,10,10.4,K.cream2);
      rect(w,12.4,19.6,1.1,10,K.white);rect(w,9.7,11.7,1.1,10,K.white);rect(w,20.3,22.3,1.1,10,K.white);
      for(const c of [14.6,17.4])arch(w3,c,1.9,5.3,8.9,K.glass);for(const c of [10.7,21.3])arch(w3,c,1.1,5.3,8.6,K.glass);
      for(const c of [10.7,21.3])rect(w3,c-.55,c+.55,1.7,3.7,K.glass);
      rect(w3,14.8,17.2,1.1,3.8,K.door);rect(w2,13.6,18.4,11.05,11.95,K.white);
      for(const [u,sg] of [[u0,-1],[u1,1]]){const s=WU(u,sg);rect(s,v0,v1,0.3,1.1,K.plinth);rect(WU(u,sg,.09),v0,v1,PH-.5,PH,K.white);}
      // steps to the door
      const st=pz.portada.peldanos;box(st.u[0],st.v,st.u[1],v0,0.3,0.55,K.plinth,K.pave);box(st.u[0],-22.6,st.u[1],v0,0.55,0.8,K.plinth,K.pave);
      // flag on the parapet (Chile: white over red, blue canton)
      box(15.85,-13.6,16.15,-13.3,PH,20,K.mast,K.mast);
      const fw=WV(-13.45,-1,.2),fq=(s,h)=>fw.q(s,h);
      S.face([fq(16.15,19.2),fq(18.45,19.2),fq(18.45,19.8),fq(16.15,19.8)],fw.n,K.white);S.face([fq(16.15,18.6),fq(18.45,18.6),fq(18.45,19.2),fq(16.15,19.2)],fw.n,K.red);
      const fb=WV(-13.45,-1,.23);S.face([fb.q(16.15,19.2),fb.q(16.85,19.2),fb.q(16.85,19.8),fb.q(16.15,19.8)],fb.n,K.blue);}
    // new range (2 storeys, plain, a terracotta band; look approximate): north bar and two legs, and the band and
    // the windows on their outer walls
    {const nb=p=>{const [u0,v0,u1,v1]=p.caja;box(u0,v0,u1,v1,0.3,p.h[1],K.newWall,K.flat);bld(u0,v0,u1,v1);hip(u0,v0,u1,v1,p.h[1],p.techo.alto);};
      nb(pz.nueva_norte);nb(pz.nueva_poniente);nb(pz.nueva_oriente);
      const bN=pz.nueva_norte.caja,bW=pz.nueva_poniente.caja,bE=pz.nueva_oriente.caja,nt=fa.nueva,bd=nt.bandas[0],[w0,w1]=nt.vanos,hw=w0.w/2;
      for(const [w,a,b] of [[WV(bN[1],-1),bW[2],bE[0]],[WV(bN[3],1),bN[0],bN[2]],[WU(bN[0],-1),bW[1],bN[3]],[WU(bN[2],1),bE[1],bN[3]],[WU(bW[2],1),bW[1],bN[1]],[WU(bE[0],-1),bE[1],bN[1]]]){
        rect(w,a,b,bd[0],bd[1],K.newBand);for(let s=a+2;s<b-1.5;s+=nt.bahia){rect(w,s-hw,s+hw,w0.h[0],w0.h[1],K.glass);rect(w,s-hw,s+hw,w1.h[0],w1.h[1],K.glass);}}}
    // covered courts (pale green, ribbed) and the pool hall to the north (satellite)
    {const hall=(p,wall,c1,c2)=>{const [u0,v0,u1,v1]=p.caja,h=p.h[1],rh=p.techo.alto,o=p.techo.alero;box(u0,v0,u1,v1,0.3,h,wall,K.flat,false);bld(u0,v0,u1,v1);
        for(let u=u0,k=0;u<u1-.01;u+=3,k++){const e=Math.min(u+3,u1),c=k%2?c2:c1;const vm=(v0+v1)/2;
          S.face([V(u,v0-o,h),V(e,v0-o,h),V(e,vm,h+rh),V(u,vm,h+rh)],null,c);S.face([V(e,v1+o,h),V(u,v1+o,h),V(u,vm,h+rh),V(e,vm,h+rh)],null,c);}
        for(const [u,sg] of [[u0,-1],[u1,1]])S.face([V(u,v0,h),V(u,v1,h),V(u,(v0+v1)/2,h+rh)],N3(sg,0),wall);};
      hall(pz.cancha_poniente,K.hall,K.court,K.court2);hall(pz.cancha_oriente,K.hall,K.court,K.court2);
      const pc=pz.piscina.caja,pw=fa.piscina.vanos[0],ph=pw.w/2;box(...pc,0.3,pz.piscina.h[1],K.hall,K.hall);bld(...pc);
      for(const [w,a,b] of [[WV(pc[1],-1),pc[0],pc[2]],[WU(pc[2],1),pc[1],pc[3]]])for(let s=a+2;s<b-1;s+=fa.piscina.bahia)rect(w,s-ph,s+ph,pw.h[0],pw.h[1],K.glass);}
    // main patio: paving and the basketball court
    S.quadXY(R(...pz.patio.caja),pz.patio.h,K.pave);
    {const mk=pz.multicancha,[ca,cb,cc,cd]=mk.caja,lw=mk.linea,cm=(ca+cc)/2;S.quadXY(R(ca,cb,cc,cd),mk.h,K.pitch);
      for(const q of [R(ca,cb,cc,cb+lw),R(ca,cd-lw,cc,cd),R(ca,cb,ca+lw,cd),R(cc-lw,cb,cc,cd),R(cm-lw/2,cb,cm+lw/2,cd)])S.quadXY(q,0.39,K.line);}
    // forecourt: paving, the white wall with iron railings and piers along the Alameda, the gate
    S.quadXY(R(...pz.antepatio.caja),pz.antepatio.h,K.pave2);occMark(R(-9,-37,42,-19));
    {const rj=pz.reja,[rv0,rv1]=rj.v,[al0,al1]=rj.alto;
      const fw=(a,b)=>{box(a,rv0,b,rv1,0.3,al0,K.white,K.white);box(a,-33.15,b,-33.05,al0,al1,K.iron,K.iron);
        for(let u=a;u<=b+.01;u+=(b-a)/Math.max(1,Math.round((b-a)/rj.pilares)))box(u-.3,-33.4,u+.3,-32.8,0.3,2.4,K.white,K.white);};
      for(const [a,b] of rj.tramos)fw(a,b);for(const u of rj.puerta)box(u-.4,-33.5,u+.4,-32.7,0.3,3,K.white,K.white);}
    // the Abate Molina statue on its pedestal, on the pavement in front of the gate
    {const [su,sv]=pz.estatua.en;box(su-.9,sv-.9,su+.9,sv+.9,0.3,0.8,K.stone2,K.stone2);box(su-.7,sv-.7,su+.7,sv+.7,0.8,3,K.stone,K.stone);
      box(su-.85,sv-.85,su+.85,sv+.85,3,3.35,K.stone2,K.stone);
      box(su-.45,sv-.35,su+.45,sv+.35,3.35,4.6,K.bronze,K.bronze2);box(su-.35,sv-.3,su+.35,sv+.3,4.6,5.4,K.bronze2,K.bronze);
      box(su-.2,sv-.2,su+.2,sv+.2,5.4,5.85,K.bronze,K.bronze);box(su-.85,sv-.3,su-.45,sv+.3,3.35,4.1,K.bronze2,K.bronze2);}
    const mc=G(...own.centro);MODELS['liceo-abate-molina']={x:mc[0],y:mc[1],h:own.alto};S.dy=0;}
