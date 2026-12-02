  // ==== hito: parque-rio-claro ====
  // Parque Río Claro, on the old Balneario Río Claro along the river's east bank, rebuilt by MINVU in two stages
  // (December 2020 and May 2023, 11 ha in all). What is measured lives in its spec, config/hitos/parque-rio-claro.json
  // (hitoSpec; shared with the close-up model in 3D, modelo3d/modelos/parque_rio_claro.gd): OpenStreetMap's park,
  // walks, ciclovía, lawns, beds, playgrounds, water play, pools, car park, buildings, table-tennis shelters, palms,
  // floating jetties and boat landing (mapped after the works: the Esri imagery still shows the site before them), the
  // rowing boats of the photos, the eucalyptus wood, the colours, the sources of each piece and what is approximate
  // (everything above the ground: no photo of the renovated park has a free licence). Here is only the page's drawing.
  {const H=hitoSpec('parque-rio-claro'),pz=H.pz,own=H.own,
      N={suelo:'ground',flores:'bloom',adoquin:'pave',placas:'plates',tierra:'dirt',ciclovia:'cycle',asfalto:'asph',linea:'line',caucho:'rubber',
        caucho2:'rubber2',losa_agua:'splash',mojado:'wet',chorro:'jet',piedra:'stone',agua:'water',muro:'wall',muro2:'wall2',techo:'roof',
        madera:'wood',madera2:'wood2',borde:'edge',bita:'post',acero:'steel',rojo:'red',amarillo:'yellow',mesa:'table'},K={...KH};
    for(const n in own.colores)K[N[n]]=H.col(n);
    const shrink=(q,f)=>{const c=q.reduce((s,p)=>[s[0]+p[0]/q.length,s[1]+p[1]/q.length],[0,0]);return q.map(p=>[c[0]+(p[0]-c[0])*f,c[1]+(p[1]-c[1])*f]);};
    // the park's ground stops 8 m short of the water: the gravel strip along the shore lies at the same height (0.11)
    const shore=CLARO[0]||[],offShore=(p,d)=>{let best=1e9,q=null;
      for(let i=0;i<shore.length;i++){const a=shore[i],b=shore[(i+1)%shore.length],dx=b[0]-a[0],dy=b[1]-a[1];let t=((p[0]-a[0])*dx+(p[1]-a[1])*dy)/(dx*dx+dy*dy||1);t=t<0?0:t>1?1:t;
        const c=[a[0]+dx*t,a[1]+dy*t],e=Math.hypot(p[0]-c[0],p[1]-c[1]);if(e<best){best=e;q=c;}}
      const wet=inClaro(p[0],p[1]);if(!q||(best>=d&&!wet))return p;const s=(wet?-1:1)/(best||1);return [q[0]+(p[0]-q[0])*s*d,q[1]+(p[1]-q[1])*s*d];};
    const PARK=pairs(pz.recinto.anillo);
    const GRD=PARK.map(p=>offShore(p,pz.recinto.orilla));NOLOTS.push(PARK);
    // footways [width, colour, line]: the promenade, the riverside walk (paving stones), the loop (concrete plates),
    // the dirt walk in the wood, the entrance from the Alameda end, the cross walks
    const PWALKS=pz.senderos.lineas.map(([w,c,a])=>[w,K[N[c]],a]);
    const CYCLE=pz.ciclovia.linea;
    const LAWNS=pz.prados.poligonos.map(pairs);
    const BEDS=[...pz.canteros.poligonos.map(pairs),ngon(...pz.canteros.redondo)];
    const PLAY=pz.juegos.poligonos.map(pairs);
    const SPLASH=pz.juegos_agua.poligonos.map(pairs);
    const POOLS=pz.piletas.poligonos.map(pairs);
    const CARS=pairs(pz.estacionamiento.poligono);
    const occPath=(a,w)=>{const p=pairs(a);for(let i=0;i<p.length-1;i++){const [x0,y0]=p[i],[x1,y1]=p[i+1],L=Math.hypot(x1-x0,y1-y0);if(L<.1)continue;
      occMark(rotRect((x0+x1)/2,(y0+y1)/2,L+w,w+1.5,Math.atan2(y1-y0,x1-x0)));}};
    // a polygon cut into bands w wide across its longest side (half-plane clips: Sutherland-Hodgman), for two tones
    const half=(q,d,k,sg)=>{const o=[];for(let i=0;i<q.length;i++){const p=q[i],r=q[(i+1)%q.length],fp=(p[0]*d[0]+p[1]*d[1]-k)*sg,fr=(r[0]*d[0]+r[1]*d[1]-k)*sg;
      if(fp>=0)o.push(p);if(fp*fr<0){const t=fp/(fp-fr);o.push([p[0]+(r[0]-p[0])*t,p[1]+(r[1]-p[1])*t]);}}return o;};
    const bands=(fp,w)=>{let L0=0,d=[1,0];for(let i=0;i<fp.length;i++){const a=fp[i],b=fp[(i+1)%fp.length],l=Math.hypot(b[0]-a[0],b[1]-a[1]);if(l>L0){L0=l;d=[(b[0]-a[0])/l,(b[1]-a[1])/l];}}
      const pr=fp.map(p=>p[0]*d[0]+p[1]*d[1]),o=[];for(let k=Math.min(...pr);k<Math.max(...pr);k+=w)o.push(half(half(fp,d,k,1),d,k+w,-1));return o;};
    // ground, draped on the terrain (no pad: the park follows the river's terrace): park ground 0.11, lawns 0.13 (mown
    // in 4 m stripes), beds 0.145, walks 0.16, the ciclovía, play surfaces, water play, pools and the car park 0.175,
    // their details 0.19
    {const {G:Lg,lay,done}=groundLayer(S,1<<14);
      lay(GRD,.11,K.ground);LAWNS.forEach(q=>bands(q,pz.prados.franjas).forEach((b,n)=>lay(b,.13,n%2?K.grass2:K.grass)));BEDS.forEach(q=>lay(q,.145,K.bloom));
      for(const [w,c,a] of PWALKS)ribbon(Lg,pairs(a),w,.16,c);
      ribbon(Lg,pairs(CYCLE),pz.ciclovia.ancho,.175,K.cycle);
      // playgrounds: rubber in two colours with a band of the other every 4 m; water play: a pale pad with wet discs
      PLAY.forEach((q,i)=>{lay(q,.175,i?K.rubber2:K.rubber);const c=shrink(q,.55);lay(c,.19,i?K.rubber:K.rubber2);});
      SPLASH.forEach(q=>{lay(q,.175,K.splash);const c=q.reduce((s,p)=>[s[0]+p[0]/q.length,s[1]+p[1]/q.length],[0,0]);lay(ngon(c[0],c[1],2.6,12),.19,K.wet);});
      POOLS.forEach(q=>{lay(q,.175,K.stone);lay(shrink(q,.8),.19,K.water);});
      lay(CARS,.175,K.asph);for(let t=.12;t<.95;t+=.11){const a=[CARS[0][0]+(CARS[3][0]-CARS[0][0])*t,CARS[0][1]+(CARS[3][1]-CARS[0][1])*t],b=[CARS[1][0]+(CARS[2][0]-CARS[1][0])*t,CARS[1][1]+(CARS[2][1]-CARS[1][1])*t];
        lay(rotRect((a[0]*.7+b[0]*.3),(a[1]*.7+b[1]*.3),5,.4,Math.atan2(b[1]-a[1],b[0]-a[0])),.19,K.line);}
      done();}
    // the city's trees keep off the walks, lawns, play areas and buildings
    for(const [w,,a] of PWALKS)occPath(a,w);occPath(CYCLE,pz.ciclovia.ancho);[...LAWNS,...PLAY,...SPLASH,...POOLS,CARS].forEach(q=>occMark(q));
    // a building in its own frame: v along its longest side; walls, a white band at the top, a grey flat roof
    const hut=(fp,h,wall,doors)=>{let L=0,A=0;for(let i=0;i<fp.length;i++){const a=fp[i],b=fp[(i+1)%fp.length],l=Math.hypot(b[0]-a[0],b[1]-a[1]);if(l>L){L=l;A=Math.atan2(b[1]-a[1],b[0]-a[0]);}}
      const c=fp.reduce((s,p)=>[s[0]+p[0]/fp.length,s[1]+p[1]/fp.length],[0,0]),F=localFrame(c[0],c[1],A),{box,WU,WV,rect}=facade(S,F,K);
      const uv=fp.map(p=>{const dx=p[0]-c[0],dy=p[1]-c[1];return [dx*Math.sin(A)-dy*Math.cos(A),dx*Math.cos(A)+dy*Math.sin(A)];});
      const u1=Math.max(...uv.map(p=>Math.abs(p[0]))),v1=Math.max(...uv.map(p=>Math.abs(p[1])));occMark(fp);S.dy=groundMin(fp);
      box(-u1,-v1,u1,v1,.3,h-.03,wall,wall,false);box(-u1-.12,-v1-.12,u1+.12,v1+.12,h-.5,h+.1,K.white,K.white,false);S.flat(F.R(-u1,-v1,u1,v1),h,K.roof);
      for(const sg of [1,-1]){const w=WU(sg*u1,sg,.06);for(const s of doors)rect(w,s-.6,s+.6,.3,2.4,K.door);}
      for(const sg of [1,-1])rect(WV(sg*v1,sg,.06),-u1*.6,u1*.6,1,2.2,K.glass);};             // a window on each end
    for(const n of ['banos','edificio']){const b=pz[n];hut(pairs(b.planta),b.alto,K[N[b.color]],b.puertas);}   // toilets and services; the building by the car park
    // table-tennis shelters: four posts, a flat roof, two green tables under it
    for(const fp of pz.ping_pong.plantas.map(pairs)){S.dy=groundMin(fp);occMark(fp);
      const sh=shrink(fp,.85);for(const p of sh)S.prism(rotRect(p[0],p[1],.3,.3),.3,3,K.steel,K.steel);S.prism(fp,3,3.25,K.white,K.roof);
      const c=fp.reduce((s,p)=>[s[0]+p[0]/4,s[1]+p[1]/4],[0,0]),a=Math.atan2(fp[1][1]-fp[0][1],fp[1][0]-fp[0][0]);
      for(const o of [-2.3,2.3])S.prism(rotRect(c[0]+Math.cos(a)*o,c[1]+Math.sin(a)*o,2.7,1.5,a),.75,.85,K.table,K.table);}
    // play equipment: towers with pyramid roofs, a slide, a swing frame (pixel-sized, on the rubber)
    {const tower=(x,y,a,col)=>{S.dy=E(x,y);S.prism(rotRect(x,y,2.2,2.2,a),.3,2.4,K.wood,K.wood2);S.prism(rotRect(x,y,2.4,2.4,a),2.4,2.6,K.white,K.white);pyramid(S,rotRect(x,y,2.6,2.6,a),2.6,1.6,col);
        const c=Math.cos(a),s=Math.sin(a);S.prism(rotRect(x+c*2.4,y+s*2.4,2.6,.9,a),.3,1.2,K.yellow,K.yellow);};
      const swing=(x,y,a)=>{S.dy=E(x,y);const c=Math.cos(a),s=Math.sin(a);for(const o of [-2.2,2.2])S.prism(rotRect(x+c*o,y+s*o,.3,1.6,a),.3,2.6,K.steel,K.steel);
        S.prism(rotRect(x,y,4.8,.3,a),2.6,2.85,K.red,K.red);for(const o of [-1,1])S.prism(rotRect(x+c*o,y+s*o,.6,.4,a),.7,.85,K.post,K.post);};
      for(const [t,x,y,a,c] of pz.juegos.equipos)t==='torre'?tower(x,y,a,K[N[c]]):swing(x,y,a);}
    // water play: low jets on the wet discs
    SPLASH.forEach(q=>{const c=q.reduce((s,p)=>[s[0]+p[0]/q.length,s[1]+p[1]/q.length],[0,0]);S.dy=E(c[0],c[1]);for(const p of ngon(c[0],c[1],1.7,6))S.prism(rotRect(p[0],p[1],.35,.35),.3,1.1,K.jet,K.jet);});
    // palms (OSM heights; the young Jubaea are 4 m)
    pz.palmeras.lista
      .forEach(([x,y,h],i)=>{S.dy=E(x,y);palmS(x,y,Math.max(5,h),i*.7);});
    // floating jetties: a wooden deck half a metre over the water, in 2 m float modules of two tones across its longest
    // side, its edge darker and reaching under the water, bollards at the ends. The deck follows the water's surface
    // (the draped terrain plus 0.11), which climbs toward the bank in the shore cells: it is draped too
    {const WY=(x,y)=>E(x,y)+.11,post=(x,y,h)=>{S.dy=WY(x,y);S.prism(rotRect(x,y,.35,.35),.5,h,K.post,K.post);};
      const deck=fp=>{const {lay,done}=groundLayer(S,1<<10);bands(fp,2).forEach((q,n)=>lay(q,.61,n%2?K.wood2:K.wood));done();S.dy=0; // the edges: absolute heights
        const s=ringArea(fp)>0?1:-1;for(let i=0;i<fp.length;i++){const a=fp[i],b=fp[(i+1)%fp.length],L=Math.hypot(b[0]-a[0],b[1]-a[1]);if(L<.05)continue;
          const nx=(b[1]-a[1])/L*s,ny=-(b[0]-a[0])/L*s,ha=WY(a[0],a[1]),hb=WY(b[0],b[1]);
          S.face([[a[0],ha-1.5,-a[1]],[b[0],hb-1.5,-b[1]],[b[0],hb+.5,-b[1]],[a[0],ha+.5,-a[1]]],[nx,0,-ny],K.edge);}};
      const M=pz.muelles,MAIN=pairs(M.principal);
      deck(MAIN);for(const [x,y,h] of M.bitas)post(x,y,h);
      deck(pairs(M.norte));
      for(const a of M.dedos){const p=pairs(a);
        for(let i=0;i<p.length-1;i++){const [x0,y0]=p[i],[x1,y1]=p[i+1],L=Math.hypot(x1-x0,y1-y0);S.dy=WY((x0+x1)/2,(y0+y1)/2);S.prism(rotRect((x0+x1)/2,(y0+y1)/2,L+1,2,Math.atan2(y1-y0,x1-x0)),0,.5,K.edge,i%2?K.wood2:K.wood);}
        post(p[p.length-1][0],p[p.length-1][1],1.3);}}
    // rowing boats at the landing and on the pool above the bridge: open hulls in the balneario's colours
    {const hull=(x,y,a,col)=>{if(!inClaro(x,y))return;const c=Math.cos(a),s=Math.sin(a),P=([u,v])=>[x+u*c-v*s,y+u*s+v*c];
        const q=[[-2.2,-.75],[1.3,-.75],[2.4,0],[1.3,.75],[-2.2,.75]].map(P);S.dy=E(x,y)+.11;S.prism(q,0,.55,col,K.wood2);
        S.prism([[-1.9,-.45],[1.1,-.45],[1.9,0],[1.1,.45],[-1.9,.45]].map(P),.55,.6,K.wood2,K.wood2);S.prism([[-.3,-.75],[.3,-.75],[.3,.75],[-.3,.75]].map(P),.55,.7,col,col);};
      const BC=pz.botes.colores.map(h=>C('#'+h));
      pz.botes.lista.forEach(([x,y,a],i)=>hull(x,y,a,BC[i%BC.length]));}
    // the eucalyptus wood over the south part (MINVU: «una zona de juegos en el bosque de eucaliptos»), tall round trees
    {const b=pz.bosque,[x0,y0,w,h]=b.caja,r=rng(b.semilla);for(let n=0;n<b.n;n++){const x=x0+r()*w,y=y0+r()*h;
      if(!pip([x,y],GRD)||(y>b.salvo[0]&&x>b.salvo[1])||occAt(x,y)||nearStreet(x,y,2))continue;TREES.push([x,y,1.35+r()*.5,r()]);}}
    MODELS['parque-rio-claro']={x:own.centro[0],y:own.centro[1],h:own.alto};S.dy=0;}
