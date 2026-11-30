  // ==== hito: municipalidad ====
  // Municipalidad de Talca, 1 Norte 797, on the corner of 1 Oriente facing the plaza; drawn on S. What is measured
  // lives in its spec, config/hitos/municipalidad.json (hitoSpec; shared with the close-up model in 3D,
  // modelo3d/modelos/municipalidad.gd): the OSM ids (building w310186641, forecourt w813330084), the frame (from the
  // building's west side), the footprint, the colours, each body's box and heights, the windows of each front, the
  // terrace, steps, eave, palm and flag, with the photos that back each piece (dates and licences) and what is
  // approximate. Here is only the page's drawing: a white modernist block of three floors raised on a terrace of rough
  // grey stone with steps; a tall white portal frames the glazed entrance and the window above it, a column of square
  // windows each side; the top floor set back behind a ribbon of glass under a wide white eave; a hipped roof; a
  // Canary palm and the flag in front. On the plaza's level (MODELS[...].pad). Method: docs/METODOLOGIA.md §9.
  {const {F,pz,fp,col,own}=hitoSpec('municipalidad'),{G,R}=F,fa=own.fachadas,H=MODELS['plaza-de-armas'].pad;
    const K={...KH,white:col('blanco'),white2:col('blanco2'),stone:col('piedra'),stone2:col('piedra2'),
      door:col('puerta'),roof:col('techo'),pave:col('pavimento'),band:col('franja')};
    const {box,WU,WV,rect}=facade(S,F,K);
    const ex=pz.explanada,te=pz.terraza,es=pz.escalera,cu=pz.cuerpo.caja,al=pz.alto,po=pz.portal,ae=pz.alero;
    occMark(fp);occMark(R(...ex.occ));PADS.push([...own.pad,H]);S.dy=H;
    // forecourt: paving with darker bands, the stone terrace and its steps
    S.flat(R(...ex.caja),ex.h,K.pave);{const f=ex.franjas;for(let u=f.u[0];u<f.u[1];u+=f.paso)S.quadXY(R(u-f.ancho/2,ex.caja[1],u+f.ancho/2,ex.caja[3]),f.h,K.band);}
    box(...te.caja,te.h[0],te.h[1],K.stone,K.stone2);
    for(let i=0;i<2;i++)box(es.u[0],es.v[i],es.u[1],es.v[i+1],ex.h,es.h[i],K.step,K.step);
    // body: two floors of white wall over a stone plinth, the top floor set back behind a ribbon of glass
    box(...cu,...pz.cuerpo.h,K.white,K.white);box(...al.caja,...al.h,K.white2,K.white);
    const sides=[[o=>WV(cu[1],-1,o),cu[0],cu[2]],[o=>WU(cu[2],1,o),cu[1],cu[3]],[o=>WV(cu[3],1,o),cu[0],cu[2]],[o=>WU(cu[0],-1,o),cu[1],cu[3]]];
    const a=al.caja,top=[o=>WV(a[1],-1,o),o=>WU(a[2],1,o),o=>WV(a[3],1,o),o=>WU(a[0],-1,o)];
    const rib=fa.cinta,ribH=rib.vanos[0].h,sideH=fa.lado.vanos.map(v=>v.h[0]),sw=fa.lado.vanos[0].w/2;
    sides.forEach(([mk,s0,s1],i)=>{const w=mk(.06);rect(w,s0,s1,ex.h,fa.lado.zocalo[0],K.stone);
      for(let s=-10.8,k=0;s<10.7;s+=rib.bahia,k++)rect(top[i](.06),s,s+rib.bahia,ribH[0],ribH[1],k%2?K.glass2:K.glass);
      if(i===0)return;for(let s=s0+2.3;s<s1-1;s+=3.6)for(const h of sideH){rect(w,s-.95,s+.95,h-.2,h+2.2,K.white2);rect(mk(.12),s-sw,s+sw,h,h+2,K.glass);}});
    // the front: the portal (a white frame 0.4 m proud) round the doors and the window above, square windows each side
    box(...po.caja,...po.h,K.white,K.white);
    {const [dr,wn]=fa.portal.vanos,w=WV(po.caja[1],-1),wf=WV(po.caja[1],-1,.12),dw=dr.w/2;
      rect(w,-dw,dw,dr.h[0],dr.h[1],K.door);rect(wf,-dw,dw,dr.h[1],wn.h[0],K.white);rect(w,-dw,dw,wn.h[0],wn.h[1],K.glass);
      for(const u of [-1.2,1.2])rect(wf,u-.15,u+.15,wn.h[0],wn.h[1],K.white);
      const fv=fa.frente.vanos,ws=WV(cu[1],-1),wsf=WV(cu[1],-1,.12),fw=fv[0].w/2;
      for(const u of fv[0].en)for(const v of fv){const h=v.h[0];rect(ws,u-1.1,u+1.1,h-.25,h+2.25,K.white2);rect(wsf,u-fw,u+fw,h,h+2,K.glass);}}
    // eave: a white band all round, wider than the walls, and a hipped roof
    S.prism(R(...ae.caja),ae.h[0],ae.h[1],K.white,K.white,false);pyramid(S,R(...ae.caja),ae.h[1],ae.techo.alto,K.roof);
    {const p=pz.palmera,g=G(p.u,p.v);palmS(g[0],g[1],p.alto,p.giro);}
    {const p=pz.bandera,g=G(p.u,p.v);flagS(g[0],g[1],p.h0,p.alto);}
    MODELS.municipalidad={x:own.marco.x,y:own.marco.y,h:own.alto};S.dy=0;}
