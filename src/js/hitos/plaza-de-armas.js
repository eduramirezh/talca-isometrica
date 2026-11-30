  // ==== hito: plaza-de-armas ====
  // Plaza de Armas, built on S in grid metres (the plaza is aligned with the grid). What it shares with the close-up
  // model in 3D (modelo3d/modelos/plaza.gd) lives in its spec, config/hitos/plaza-de-armas.json (hitoSpec; its frame
  // is the grid itself, so the numbers are read as they are): the outline (OSM park w479529034, rounded corners; the
  // spec keeps it counter-clockwise, drawn here in its old order), the fourteen lawn beds, the pad and the height of
  // the paving, where the fountains, the bandstand, the Carlos Spano memorial, the Monseñor Larraín statue and the
  // entrance palms stand, the radii both sides use and the row of trees along the edge, with the OSM ids and the
  // photos behind each piece. Here is only the page's drawing, in pixel art: the octagonal cast-iron bandstand on a
  // stone base under a scaled zinc dome, the central fountain's stone basin, painted blue, with a green iron two-tier
  // fountain, the Spano stone, tiled walks with darker bands, lawns edged with white curbs, Canary palms flanking the
  // diagonal entrances. The trees are the generic park trees, kept to the lawns and to the row along the edge, so the
  // walks stay clear. Approximate: the north and west fountains (no photos: plain basins), the bands' grid, the
  // kiosk's steps. The lamps' glow is real (the plaza is lit), their positions are not.
  // Method: docs/METODOLOGIA.md §9; style: docs/ESTETICA.md.
  {const {own}=hitoSpec('plaza-de-armas'),pp=own.piezas;
    const K={...KH,pave:C('#D6CDBD'),band:C('#C2B6A3'),sett:C('#ACA497'),curb:C('#ECE7DC'),
      bed:C('#4E7A3C'),bloom:C('#C77D8E'),stone:C('#A9A49A'),stone2:C('#BDB8AD'),water:C('#4F86B5'),iron:C('#2F2D2C'),
      green:C('#33544A'),zinc:C('#A9ADAB'),granite:C('#B3AEA4'),marble:C('#E4E0D6'),
      lamp:C('#F1E6C4')};
    const PZ=own.planta.slice().reverse(); // the spec's footprint runs counter-clockwise; drawn clockwise, as always
    const LAWNS=pp.prados.poligonos;
    // polygon tools: signed area, inset by d (mitred), a segment clipped to a convex polygon
    const inset=(q,d)=>{const s=ringArea(q)>0?1:-1,n=q.length;return q.map((p,i)=>{const a=q[(i+n-1)%n],b=q[(i+1)%n];
      const l1=Math.hypot(p[0]-a[0],p[1]-a[1])||1,l2=Math.hypot(b[0]-p[0],b[1]-p[1])||1;
      const n1=[-(p[1]-a[1])/l1*s,(p[0]-a[0])/l1*s],n2=[-(b[1]-p[1])/l2*s,(b[0]-p[0])/l2*s],k=Math.max(.35,1+n1[0]*n2[0]+n1[1]*n2[1]);
      return [p[0]+(n1[0]+n2[0])*d/k,p[1]+(n1[1]+n2[1])*d/k];});};
    const clip=(a,b,q)=>{let t0=0,t1=1;const s=ringArea(q)>0?1:-1,d=[b[0]-a[0],b[1]-a[1]];
      for(let i=0;i<q.length;i++){const p=q[i],r=q[(i+1)%q.length],nx=-(r[1]-p[1])*s,ny=(r[0]-p[0])*s;
        const num=nx*(a[0]-p[0])+ny*(a[1]-p[1]),den=nx*d[0]+ny*d[1];
        if(Math.abs(den)<1e-9){if(num<0)return null;continue;}const t=-num/den;if(den>0)t0=Math.max(t0,t);else t1=Math.min(t1,t);if(t0>=t1)return null;}
      return [[a[0]+d[0]*t0,a[1]+d[1]*t0],[a[0]+d[0]*t1,a[1]+d[1]*t1]];};
    const disc=(x,y,r,h,col,n=16)=>S.flat(ngon(x,y,r,n,Math.PI/n),h,col);
    // the ground is levelled. Its height is the level of the buildings round the plaza too (MODELS[...].pad): terrain
    // nodes are 40 m apart and the last pad pushed sets the ones it shares, so neighbouring pads at different heights
    // would tilt the plaza. The procedural park trees keep to the lawns and to a 4 m row along the edge
    S.dy=padAt(...pp.explanada.caja);
    {const row0=inset(PZ,pp.hilera.franja[0]),row1=inset(PZ,pp.hilera.franja[1]);
      for(let gx=Math.floor((-57-XMIN)/OC);gx<=Math.floor((57-XMIN)/OC);gx++)for(let gy=Math.floor((-56-YMIN)/OC);gy<=Math.floor((56-YMIN)/OC);gy++){
        const c=[XMIN+(gx+.5)*OC,YMIN+(gy+.5)*OC];if(!pip(c,PZ)||LAWNS.some(q=>pip(c,q))||(pip(c,row0)&&!pip(c,row1)))continue;occ.set(gx,gy,1);}}
    // paving, darker bands every 6 m, sett round the west fountain
    S.flat(PZ,pp.explanada.h,K.pave);const pin=inset(PZ,.6);
    for(let k=-54;k<=54;k+=6){for(const [a,b] of [[[k,-60],[k,60]],[[-60,k],[60,k]]]){const s=clip(a,b,pin);if(!s)continue;
      const v=k===s[0][0]&&k===s[1][0];S.quadXY(v?[[k-.25,s[0][1]],[k+.25,s[0][1]],[k+.25,s[1][1]],[k-.25,s[1][1]]]:[[s[0][0],k-.25],[s[1][0],k-.25],[s[1][0],k+.25],[s[0][0],k+.25]],0.33,K.band);}}
    disc(...pp.pileta_poniente.centro,pp.adoquines.r,0.36,K.sett,24);
    // lawns: a white curb round each bed, grass in two tones
    LAWNS.forEach((q,i)=>{S.flat(q,0.39,K.curb);S.flat(inset(q,.45),0.42,i%2?K.grass2:K.grass);});
    // central fountain: stone basin painted blue inside, green iron fountain in two tiers
    {const [x,y]=pp.pileta.centro;S.prism(ngon(x,y,pp.pileta.r,16,Math.PI/16),0.3,1.0,K.stone,K.stone2);disc(x,y,3.1,1.03,K.water);
      S.prism(ngon(x,y,.9,8),1.0,1.6,K.green,K.green);S.prism(ngon(x,y,1.7,8,Math.PI/8),1.6,1.95,K.green,K.green);
      S.prism(ngon(x,y,.32,6),1.95,3.3,K.green,K.green);S.prism(ngon(x,y,.95,8,Math.PI/8),3.3,3.55,K.green,K.green);S.prism(ngon(x,y,.28,6),3.55,4.4,K.green,K.green);}
    // north and west fountains: plain round basins with a spout (no photos)
    for(const {centro:[x,y],r} of [pp.pileta_norte,pp.pileta_poniente]){S.prism(ngon(x,y,r,16,Math.PI/16),0.3,0.95,K.stone,K.stone2);disc(x,y,2.15,0.98,K.water);
      S.prism(ngon(x,y,.4,6),0.98,2.2,K.stone2,K.stone2);}
    // bandstand (OSM octagon, r 4.4): stone base with steps toward the plaza's centre, eight iron columns, a railing,
    // the cornice with a stepped pediment on each face, a zinc dome in two tones and a finial
    {const [x,y]=pp.quiosco.centro,a0=Math.PI/8;S.prism(ngon(x,y,4.6,8,a0),0.3,1.6,K.stone,K.stone2);
      S.prism(rotRect(x-5.2,y,1.4,3.2),0.3,0.75,K.stone2,K.stone2);S.prism(rotRect(x-4.9,y,1,3.2),0.75,1.2,K.stone2,K.stone2);
      S.prism(ngon(x,y,4.15,8,a0),1.6,2.5,K.iron,K.iron,false);
      for(const c of ngon(x,y,4.15,8,a0))S.prism(rotRect(c[0],c[1],.4,.4),2.5,5.5,K.iron,K.iron,false);
      S.prism(ngon(x,y,4.8,8,a0),5.5,6.3,K.iron,K.iron);
      for(let i=0;i<8;i++){const t=i*Math.PI/4,cx=x+Math.cos(t)*4.3,cy=y+Math.sin(t)*4.3;
        S.prism(rotRect(cx,cy,.3,2.4,t),6.3,6.75,K.iron,K.iron);S.prism(rotRect(cx,cy,.3,1.2,t),6.75,7.2,K.iron,K.iron);}
      pyramid(S,ngon(x,y,3.9,8,a0),6.3,2.3,K.zinc);S.prism(ngon(x,y,.3,6),8.4,9.2,K.iron,K.iron);
      GLOW.push(x,S.dy+5,y);}
    // Carlos Spano memorial: a round flower bed with a white curb, a stone pedestal and the inscribed granite slab
    {const [x,y]=pp.spano.centro;disc(x,y,pp.spano.r,0.39,K.curb);disc(x,y,3.35,0.42,K.bed);
      for(let i=0;i<8;i++){const t=i*Math.PI/4+.3;S.quadXY(rotRect(x+Math.cos(t)*2.5,y+Math.sin(t)*2.5,.6,.6,t),0.45,K.bloom);}
      S.prism(ngon(x,y,.9,8,Math.PI/8),0.3,1.0,K.marble,K.marble);S.prism(rotRect(x,y,2.1,.55),1.0,3.1,K.granite,K.granite);}
    // Monseñor Larraín: a white statue on a stone plinth
    {const [x,y]=pp.larrain.centro;S.prism(rotRect(x,y,1.5,1.5),0.3,2.1,K.stone2,K.stone);S.prism(rotRect(x,y,.8,.6),2.1,3.6,K.marble,K.marble);
      S.prism(rotRect(x,y,.45,.45),3.6,4.1,K.marble,K.marble);}
    // Canary palms flanking the diagonal entrances
    pp.palmeras.puntos.forEach(([x,y],i)=>palmS(x,y,11+(i%3)*1.2,i*.4));
    // lamps on the inner ring at the diagonals and round the central fountain
    for(const [r,n,a] of [[23.6,8,Math.PI/8],[8.6,4,Math.PI/4]])for(const c of ngon(0.2,-1.2,r,n,a)){
      S.prism(rotRect(c[0],c[1],.3,.3),0.3,4.2,K.green,K.green);S.prism(rotRect(c[0],c[1],.7,.7),4.2,4.9,K.green,K.lamp);GLOW.push(c[0],S.dy+4.6,c[1]);}
    MODELS['plaza-de-armas']={x:0,y:0,h:9,pad:S.dy};S.dy=0;}
