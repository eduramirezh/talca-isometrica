  // ==== hito: calles-plaza ====
  // The four streets around the Plaza de Armas (1 Norte, 1 Sur, 1 Oriente, 1 Poniente: Cardenal Raúl Silva
  // Henríquez) and their runs up to 132 m from the plaza (how far, and the lamps' spacing: the piece «calles» of the
  // plaza's spec, config/hitos/plaza-de-armas.json, which modelo3d/modelos/entorno/plano.gd reads too), as the game
  // reads them (modelo3d/modelos/calles.gd, which has the sources of each piece): concrete slabs on the carriageway
  // (OSM surface=concrete; the photo of 1 Norte, 2022), asphalt on 1 Oriente; dashed lane lines; cast-iron street lamps, dark green, every ~24 m on the blocks' side of
  // the plaza and on both sides of the runs (photos of 1 Norte, 2022, and of the Catedral, 2017–2024); the traffic
  // lights at OSM's highway=traffic_signals nodes, on the right-hand curb of the cars that arrive, facing them (the
  // four at the plaza's corners, on the pedestrian islands: the piece «islas» of the spec, below); the
  // street trees at OSM's natural=tree nodes (DATA.plaza, from data/plaza-osm.json; build.py) instead of
  // the generated ones. Drawn on the map's streets, not on the game's kerbs: the map's carriageways (by class, on the
  // graph's axis) lie up to ~2 m off the real ones. At the art pixel's scale (ESTETICA §2) the lamp and the light are
  // 0.4 m poles with a lantern or a head, the lane lines 0.4 m wide (real: 0.12). Approximate: where each lamp stands
  // (~24 m apart, as in the game), the lane lines (3 m every 8 m), the size of the trees (OSM gives no species).
  // The pads already registered are applied to the terrain while this block is drawn, as the Colegio De La Salle:
  // last in ORDER.
  onFinalTerrain(()=>{
    const PZS=hitoSpec('plaza-de-armas').own.piezas,{hasta:Z0,paso_faroles:LSTEP}=PZS.calles,inZ=(x,y)=>Math.abs(x)<=Z0&&Math.abs(y)<=Z0,ZONE=[[-Z0,-Z0],[Z0,-Z0],[Z0,Z0],[-Z0,Z0]];
    const K={...KH,concrete:C('#8E8C86'),iron:C('#24322B'),iron2:C('#2E3E35'),lantern:C('#E6DDB8'),grey:C('#3A3C3C'),black:C('#1D1D1D'),red:C('#D8452F'),
      yellow:C('#D9B23A'),zebra:C('#E4E0D6')};
    const NAMES=/^(Calle 1 Norte|Calle 1 Sur|Calle 1 Oriente|Cardenal Raúl Silva Henríquez)$/;
    const near=s=>s.pts.some(p=>inZ(p[0],p[1]));
    const sts=streets.filter(s=>s.c<=5&&!s.bridge&&NAMES.test(s.name||'')&&near(s));
    // the plaza's rounded corners (OSM secondary_link: unnamed in the graph), wholly within 70 m of the plaza
    const links=streets.filter(s=>s.c<=5&&!s.bridge&&s.name==='Calle sin nombre'&&s.pts.every(p=>Math.abs(p[0])<70&&Math.abs(p[1])<70));
    // concrete everywhere in the zone but on 1 Oriente (x between the plaza and its east facades), asphalt
    for(const s of sts.concat(links))s.paint=[[56,-Z0,71,Z0,null],[-Z0,-Z0,Z0,Z0,K.concrete]];
    for(const s of sts)s.lanes=[-Z0,-Z0,Z0,Z0];
    CLEAR_T.push([ZONE,NAMES]);LAMP_SKIP.push([[-Z0,-Z0,Z0,Z0],NAMES]);
    // the junctions: three street ends or more
    const ends=new Map();for(const s of streets){if(s.c>5)continue;for(const p of [s.pts[0],s.pts[s.pts.length-1]]){const k=Math.round(p[0])+','+Math.round(p[1]);ends.set(k,(ends.get(k)||0)+1);}}
    const J=[...ends].filter(([k,c])=>c>=3).map(([k])=>k.split(',').map(Number)).filter(([x,y])=>inZ(x,y));
    const nearJ=(x,y,r)=>J.some(j=>Math.hypot(j[0]-x,j[1]-y)<r);
    const curb=s=>swOf(s)/2-walkOf(s); // from the axis to the curb
    const walkY=(x,y)=>E(x,y)+WALK_Y;
    // a street lamp: a base, the pole, a cream lantern under a cap; its light in GLOW
    const lamp=(x,y)=>{S.dy=walkY(x,y);const sq=(r)=>[[x-r,y-r],[x+r,y-r],[x+r,y+r],[x-r,y+r]];
      S.prism(sq(.35),0,.7,K.iron2,K.iron2);S.prism(sq(.2),.7,3.7,K.iron,K.iron);S.prism(sq(.35),3.7,4.3,K.lantern,K.lantern);
      S.prism(sq(.45),4.3,4.5,K.iron,K.iron);S.prism(sq(.2),4.5,4.8,K.iron,K.iron);GLOW.push(x,S.dy+4,y);};
    // a traffic light: a grey pole and a black head facing (fx, fy), the red lamp lit; base: the height of its ground
    const light=(x,y,fx,fy,base=WALK_Y)=>{S.dy=E(x,y)+base;const sq=(r)=>[[x-r,y-r],[x+r,y-r],[x+r,y+r],[x-r,y+r]];S.prism(sq(.2),0,3.5,K.grey,K.grey);
      const lx=-fy,ly=fx,hx=x+fx*.3,hy=y+fy*.3,H=(u,v)=>[hx+lx*u+fx*v,hy+ly*u+fy*v];
      S.prism([H(-.3,-.25),H(.3,-.25),H(.3,.25),H(-.3,.25)],2.4,3.6,K.black,K.black);
      const f=(u,v,h)=>{const p=H(u,v);return [p[0],S.dy+h,-p[1]];};
      S.face([f(-.2,.31,3.05),f(.2,.31,3.05),f(.2,.31,3.45),f(-.2,.31,3.45)],[fx,0,-fy],K.red);};
    // the lamps: along each side of every segment in the zone (on the plaza's ring, the blocks' side only), from the
    // curb 0.6 m into the sidewalk, every LSTEP (24) m of the street, not within 9 m of a junction nor on a landmark
    let nl=0;
    for(const s of sts){const P=s.pts,off=curb(s)+.6;
      for(const side of [1,-1]){let acc=0;
        for(let i=0;i+1<P.length;i++){const a=P[i],b=P[i+1],L=Math.hypot(b[0]-a[0],b[1]-a[1]);if(L<0.01)continue;const tx=(b[0]-a[0])/L,ty=(b[1]-a[1])/L,nx=-ty*side,ny=tx*side;
          const mx=(a[0]+b[0])/2,my=(a[1]+b[1])/2,ring=Math.abs(mx)<70&&Math.abs(my)<70;
          if(ring&&nx*mx+ny*my<0){acc+=L;continue;} // the plaza's side of the ring: its own lamps
          for(let u=(LSTEP-acc%LSTEP)%LSTEP;u<=L;u+=LSTEP){const x=a[0]+tx*u+nx*off,y=a[1]+ty*u+ny*off;
            if(!inZ(x,y)||!inTerrain(x,y)||nearJ(x,y,9)||occAt(x,y)===1)continue;lamp(x,y);nl++;}
          acc+=L;}}}
    // The pedestrian islands of the four corners (the piece «islas» of the plaza's spec, with its sources: the 2015
    // image for the plans, the Mapillary photos of 2018 and 2025 for what stands on them), between the lane that
    // rounds each corner of the plaza and the two streets that meet there. The map's carriageways are not the 3D
    // model's kerbs (up to ~4 m off at these corners), so the page fits each island to its own streets: it is what
    // lies off every carriageway of the map (a street less its sidewalks: curb()) no farther than `margen` m from
    // the sheet's plan, the sheet's own uncertainty. At the art pixel's scale: the paving at the sidewalks' height
    // with a kerb of `solera_ancho`, painted yellow or plain (the map's kerb); the palm (a young one: a Canary palm
    // with a crown of `palmera_joven.copa`); the traffic light, moved here from the nearest OSM node; the zebra
    // from the plaza, along the sheet's axis and across the map's carriageway. A palm or a light that falls off
    // the fitted island moves to the nearest point that stands on it. Not drawn (under 0.4 m, or noise at this
    // size): the «ceda el paso» signs, the advertising totem, the bollards, the palm's planter, the stop lines
    let ns=0;
    const ISL=PZS.islas,ROADS=sts.concat(links),taken=new Set(),isles={};
    {const {margen:IM,solera_ancho:IW,cebra:ZB,palmera_joven:PJ}=ISL,L=groundLayer(S,1<<12);
      // the carriageways near a box, m wider, as convex pieces (counter-clockwise): a rectangle a segment, an octagon a vertex
      const road=(bb,m)=>{const o=[];for(const s of ROADS){const r=curb(s)+m,P=s.pts,hit=(x0,y0,x1,y1)=>x1>bb[0]-r&&x0<bb[2]+r&&y1>bb[1]-r&&y0<bb[3]+r;
          for(let i=0;i<P.length;i++){const a=P[i];if(hit(a[0],a[1],a[0],a[1]))o.push(ngon(a[0],a[1],r/Math.cos(Math.PI/8),8,Math.PI/8));
            if(i+1===P.length)break;const b=P[i+1],d=Math.hypot(b[0]-a[0],b[1]-a[1]);if(d<.01||!hit(Math.min(a[0],b[0]),Math.min(a[1],b[1]),Math.max(a[0],b[0]),Math.max(a[1],b[1])))continue;
            const nx=-(b[1]-a[1])/d*r,ny=(b[0]-a[0])/d*r;o.push([[a[0]-nx,a[1]-ny],[b[0]-nx,b[1]-ny],[b[0]+nx,b[1]+ny],[a[0]+nx,a[1]+ny]]);}}
        return o;};
      // the polygons Q less the convex R: of each one, what lies outside R's first edge, then inside it and outside the second…
      const minus=(Q,R)=>{const o=[];for(let q of Q)for(let i=0;i<R.length&&q.length>2;i++){const a=R[i],b=R[(i+1)%R.length],d=p=>(b[0]-a[0])*(p[1]-a[1])-(b[1]-a[1])*(p[0]-a[0]);
          const out=clipKeep(q,p=>-d(p));if(out.length>2&&Math.abs(ringArea(out))>.01)o.push(out);q=clipKeep(q,d);}
        return o;};
      // an island: the plan grown m (its hull, rounded) less the carriageways; w: that far inside its edge
      const isle=(q,m,w)=>{let Q=[toCCW(m-w>0?convexHull(q.flatMap(p=>ngon(p[0],p[1],m-w,8))):q)];for(const R of road(bbox(Q[0]),w))Q=minus(Q,R);return Q;};
      const inside=(Q,x,y)=>Q.some(q=>pipXY(x,y,q));
      for(const [k,e] of Object.entries(ISL.esquinas)){const out=isle(e.planta,IM,0);let A=0,mx=0,my=0;
        for(const q of out){const a=Math.abs(ringArea(q));A+=a;for(const p of q){mx+=p[0]*a/q.length;my+=p[1]*a/q.length;}}
        if(A<4)continue;mx/=A;my/=A; // (mx, my): its middle
        for(const q of out)L.lay(q,WALK_Y,e.solera==='amarilla'?K.yellow:CURB_K);
        for(const q of isle(e.planta,IM,IW))L.lay(q,CURB_Y,WALK_K);
        // p, or the nearest point to it that stands w inside the island, and how far that is
        const stand=(p,w)=>{const Q=isle(e.planta,IM,w);let best=inside(Q,p[0],p[1])?[p[0],p[1],0]:null;
          if(!best)for(const q of Q)for(let i=0;i<q.length;i++){const a=q[i],b=q[(i+1)%q.length],dx=b[0]-a[0],dy=b[1]-a[1];
            const t=Math.max(0,Math.min(1,((p[0]-a[0])*dx+(p[1]-a[1])*dy)/(dx*dx+dy*dy||1))),x=a[0]+dx*t,y=a[1]+dy*t,d=Math.hypot(x-p[0],y-p[1]);if(!best||d<best[2])best=[x,y,d];}
          return best;};
        const rec=isles[k]={area:+A.toFixed(1)}; // what the fit did, for tools/probe.py: m² and how far each thing moved
        if(e.palmera){const [x,y,h]=e.palmera,c=h<PJ.bajo?PJ.copa:1,p=stand([x,y],IW+.7);
          if(p){S.dy=E(p[0],p[1])+CURB_Y;palmS(p[0],p[1],h-.6*c,(x+y)%Math.PI,c);rec.palmera=+p[2].toFixed(2);}}
        if(e.semaforo){const p=stand(e.semaforo,IW+.3);let n=null;
          for(const q of (DATA.plaza&&DATA.plaza.sem)||[]){const d=Math.hypot(q[0]-e.semaforo[0],q[1]-e.semaforo[1]);if(d<10&&(!n||d<n.d))n={d,q};}
          if(p){if(n)taken.add(n.q);let best=null; // facing the cars of the nearest street of the zone, which come from its tip's side
            for(const st of sts)for(let i=0;i+1<st.pts.length;i++){const a=st.pts[i],b=st.pts[i+1],d=Math.hypot(b[0]-a[0],b[1]-a[1]);if(d<1)continue;
              const d2=segDist2(p[0],p[1],a[0],a[1],b[0],b[1]);if(!best||d2<best.d2)best={d2,tx:(b[0]-a[0])/d,ty:(b[1]-a[1])/d};}
            if(best){const sg=(p[0]-mx)*best.tx+(p[1]-my)*best.ty<0?-1:1;light(p[0],p[1],best.tx*sg,best.ty*sg,CURB_Y);rec.semaforo=+p[2].toFixed(2);ns++;}}}
        // the zebra: bars across the sheet's axis, each `franja` every `paso`, on the carriageway of the corner's lane
        if(e.cebra){const [za,zb]=e.cebra,zl=Math.hypot(zb[0]-za[0],zb[1]-za[1]),ux=(zb[0]-za[0])/zl,uy=(zb[1]-za[1])/zl,zm=[(za[0]+zb[0])/2,(za[1]+zb[1])/2];
          const dist2=(s,x,y)=>{let m=1e9;for(let i=0;i+1<s.pts.length;i++)m=Math.min(m,segDist2(x,y,s.pts[i][0],s.pts[i][1],s.pts[i+1][0],s.pts[i+1][1]));return m;};
          const lk=links.reduce((m,s)=>!m||dist2(s,zm[0],zm[1])<dist2(m,zm[0],zm[1])?s:m,null);
          if(lk){const r=curb(lk)-ZB.franja/2-.1,on=t=>dist2(lk,za[0]+ux*t,za[1]+uy*t)<r*r;let t0=null,t1=null,run=null,gap=1e9;
            for(let t=-10;t<=zl+10;t+=.05){if(on(t)){if(run===null)run=t;}else if(run!==null){const g=Math.max(0,run-zl/2,zl/2-t);if(g<gap){gap=g;t0=run;t1=t-.05;}run=null;}}
            if(t0!==null){const n=Math.floor((t1-t0)/ZB.paso)+1,tm=(t0+t1)/2,hw=ZB.ancho/2,hf=ZB.franja/2;
              for(let i=0;i<n;i++){const t=tm+(i-(n-1)/2)*ZB.paso,x=za[0]+ux*t,y=za[1]+uy*t,P=(a,b)=>[x+ux*a-uy*b,y+uy*a+ux*b];
                L.lay([P(-hf,-hw),P(hf,-hw),P(hf,hw),P(-hf,hw)],CURB_Y,K.zebra);}
              const end=t=>[+(za[0]+ux*t).toFixed(1),+(za[1]+uy*t).toFixed(1)],h=(n-1)/2*ZB.paso+hf;rec.cebra={n,de:end(tm-h),a:end(tm+h)};}}}}
      L.done();}
    // the traffic lights: on the nearest street of the zone, the cars arriving from the far side of the nearest
    // junction (its corner of the plaza); the pole on their right-hand curb, the head facing them
    for(const nd of (DATA.plaza&&DATA.plaza.sem)||[]){const [cx,cy]=nd;if(!inZ(cx,cy)||taken.has(nd))continue;let best=null;
      for(const st of sts)for(let i=0;i+1<st.pts.length;i++){const a=st.pts[i],b=st.pts[i+1],L=Math.hypot(b[0]-a[0],b[1]-a[1]);if(L<1)continue;const ux=(b[0]-a[0])/L,uy=(b[1]-a[1])/L;
        const u=Math.max(0,Math.min(L,(cx-a[0])*ux+(cy-a[1])*uy)),qx=a[0]+ux*u,qy=a[1]+uy*u,d=Math.hypot(cx-qx,cy-qy);if(!best||d<best.d)best={d,s:st,px:qx,py:qy,tx:ux,ty:uy};}
      if(!best||!J.length)continue;const {s,px,py}=best;let {tx,ty}=best;
      const j=J.reduce((m,q)=>Math.hypot(q[0]-cx,q[1]-cy)<Math.hypot(m[0]-cx,m[1]-cy)?q:m);
      if((cx-j[0])*tx+(cy-j[1])*ty<0){tx=-tx;ty=-ty;} // (tx, ty): toward where the cars come from
      const rx=-ty,ry=tx,o=curb(s)+.45;light(px+rx*o,py+ry*o,tx,ty);ns++;}
    // the street trees of OpenStreetMap: off the plaza, off the map's carriageways and the landmarks
    let nt=0;const rt=rng(5151);
    for(const [x,y] of (DATA.plaza&&DATA.plaza.arb)||[]){const sz=.8+rt()*.25,sd=.15+rt()*.3;
      if(!inZ(x,y)||(Math.abs(x)<57&&Math.abs(y)<56)||occAt(x,y)===1)continue;
      let road=false;for(const s of sts.concat(links))for(let i=0;i+1<s.pts.length&&!road;i++){const a=s.pts[i],b=s.pts[i+1];if(segDist2(x,y,a[0],a[1],b[0],b[1])<(curb(s)+.3)**2)road=true;}
      if(road)continue;TREES.push([x,y,sz,sd]);nt++;}
    window.__callesPlaza={lamps:nl,lights:ns,trees:nt,islas:isles};
    S.dy=0;});
