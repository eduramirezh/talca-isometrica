  // ==== hito: viejas-cochinas ====
  // Las Viejas Cochinas, the restaurant on the Río Claro's west bank across from the park. What is measured lives in its
  // spec, config/hitos/viejas-cochinas.json (hitoSpec; shared with the close-up model in 3D,
  // modelo3d/modelos/viejas_cochinas.gd): the plan read from the Esri imagery beside the road (a long one-storey hall
  // with a light zinc gable roof, two small red-roofed wings on the yard side, a gravel yard toward the river), the
  // press note behind the four chimneys, the sources and what is approximate (no photo has a free licence). On a pad,
  // though it is on the bank: its 40 m cell takes river nodes, and riversRelevel() puts them back. No lights.
  {const {F,pz,col,own}=hitoSpec('viejas-cochinas'),{G,Gs,R}=F,sa=pz.sala,al=pz.alas,ch=pz.chimeneas;
    const K={...KH,wall:col('muro'),wall2:col('muro2'),tile:col('zinc'),tile2:col('zinc2'),gable:col('muro'),
      brick:col('ladrillo'),gravel:col('ripio')};
    const {box,WU,WV,rect,roof}=facade(S,F,K),red=facade(S,F,{...K,tile:col('teja'),tile2:col('teja2'),gable:K.wall2});
    occMark(F.Gs(own.planta));NOLOTS.push(R(...pz.recinto.caja));
    // the pad (riversRelevel() puts the river's nodes back after it) and the gravel yard on it
    {const q=Gs(own.planta),xs=q.map(p=>p[0]),ys=q.map(p=>p[1]);S.dy=padAt(Math.min(...xs),Math.min(...ys),Math.max(...xs),Math.max(...ys));}
    S.flat(R(...pz.patio.caja),.3,K.gravel);occMark(R(...pz.patio.caja));
    // the hall: walls stop 3 cm under the eaves, zinc roof in 4 m bays of two tones
    const [hu0,hv0,hu1,hv1]=sa.caja;box(hu0,hv0,hu1,hv1,...sa.h,K.wall,K.wall,false);roof('v',hv0,hv1,hu0,hu1,...sa.techo);
    for(const [u,sg] of [[-5.5,-1],[5.5,1]]){const w=WU(u,sg,.06);
      for(let v=-17;v<=17;v+=4){if(sg>0&&((v>2&&v<12)||(v>-17&&v<-6)))continue;if(sg<0&&Math.abs(v)<2)continue;rect(w,v-.8,v+.8,1,2.2,K.glass);}}
    rect(WU(-5.5,-1,.06),-1.1,1.1,.3,2.5,K.door);
    for(const sg of [1,-1]){const w=WV(sg*19,sg,.06);rect(w,-3,-1.2,1,2.2,K.glass);rect(w,1.2,3,1,2.2,K.glass);}
    // the two wings on the yard side, red tile roofs whose ridges meet the hall
    for(const [v0,v1] of al.v){box(al.u[0],v0,al.u[1],v1,sa.h[0],al.h,K.wall2,K.wall2,false);red.roof('u',...al.u,v0,v1,...al.techo,2.25,[0,1]);
      rect(WU(al.u[1],1,.06),(v0+v1)/2-.6,(v0+v1)/2+.6,.3,2.3,K.door);}
    // four chimneys for the wood fireplaces on the road-side slope
    for(const v of ch.v){box(ch.u[0],v-.5,ch.u[1],v+.5,...ch.h,K.brick,K.brick);box(ch.u[0]-.15,v-.65,ch.u[1]+.15,v+.65,ch.h[1],6.6,K.white,K.white);}
    const mc=G(...own.centro);MODELS['viejas-cochinas']={x:mc[0],y:mc[1],h:own.alto};S.dy=0;}
