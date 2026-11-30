  // ==== hito: juegos-alameda ====
  // The playground of the Alameda between 3 and 4 Oriente, and its whole stretch of the Alameda (ALAM_OWN: the map's
  // paseo, round plaza, plinth, benches, lamps and rows of trees would run through it). Not a place of pois.py.
  // What is measured lives in its spec, config/hitos/juegos-alameda.json (hitoSpec; shared with the close-up model in
  // 3D, modelo3d/modelos/juegos_alameda.gd): the OSM ids (the fenced playground w1421055220, its gates, the hut
  // w1421055218, the trees and tree rows), the frame (u east, v north, on the grid, origin at the playground's centre),
  // the fence, where each play structure and each piece of furniture stands, the colours and OSM's trees, with the
  // Mapillary panoramas that back each piece (dates and licences) and what is approximate: nothing was photographed
  // inside the fence, and every structure was placed from its bearing in panoramas on both carriageways
  // (mapillary.py postes and cruce; docs/METODOLOGIA.md §9). Here is only the page's drawing, in pixel art: a low
  // yellow wall with square pillars and tall posts at the two gates, on maicillo paths and a sandy forecourt; west to
  // east the shed with its pergola and red board fence, a red swing frame, the small yellow structure, the big one (the
  // beige tower, the pink tower, an orange tube and a wide metal slide) and the east platform with its white hipped
  // turret and blue slides; benches, lamps and bins on the paths, the sign outside the east gate, OSM's hut and a
  // graffiti cabinet outside the west end. Licence: the wall 0.6 m thick, the railings solid panels, the posts 0.5 m
  // (thinner, the art pixel leaves only their outline), and the trees smaller than the Alameda's (1.25-1.6): 0.85-1.0
  // inside the fence and 1.15-1.4 outside; at full size their crowns hide every structure from the map's camera.
  {const {F,pz,col,own}=hitoSpec('juegos-alameda'),{G,V,N3,R}=F,X=own.marco.x,Y=own.marco.y,rr=rng(4417);
    const K={...KH,yellow:col('amarillo'),cap:col('amarillo2'),sand:col('arena'),gravel:PAL.gravel,edge:PAL.edging,conc:col('concreto'),
      wood:col('madera'),panel:col('panel'),hood:col('capota'),hoodTop:col('capota2'),orange:col('naranjo'),orange2:col('naranjo2'),teal:col('turquesa'),
      pink:col('rosado'),cream:col('crema'),cream2:col('crema2'),metal:col('metal'),metal2:col('metal2'),lilac:col('lila'),red:col('rojo'),red2:col('rojo2'),
      pink2:col('rosado2'),post:col('poste'),rails:col('baranda'),deck:col('cubierta'),roofW:col('blanco'),roofW2:col('blanco2'),
      blue:col('azul'),blue4:col('azul2'),blue2:col('celeste'),blue3:col('celeste2'),swing:col('columpio'),swing2:col('columpio2'),shedWall:col('bloque'),shedRoof:col('techo'),
      shutter:col('cortina'),grille:col('reja'),slat:col('liston'),slat2:col('liston2'),board:col('tabla'),hut:col('caseta'),
      hutRoof:col('caseta2'),graffiti:col('verde'),grey:col('gris'),grey2:col('gris2'),bench:col('banca2'),bench2:col('banca'),
      iron:col('fierro'),lamp:col('lampara'),sign:col('letrero'),signText:col('texto'),bin:col('basurero')};
    const {hipped}=facade(S,F,K),bi=blockAt(X,Y);if(ALAM.has(bi))ALAM_OWN.add(bi);
    const rj=pz.reja,[U0,U1]=rj.u,[V0,V1]=rj.v,WT=rj.muro;   // the fence's wall, on its inner face, and its thickness
    occMark(R(U0-.5,V0-.5,U1+.5,V1+.5));occMark(R(-51.5,-11.5,-47.6,-7.1));
    // O: the origin of the structure being drawn, (u,v) of the frame (each play structure is written round where it
    // was drawn first and moved to where mapillary.py cruce puts it)
    let O=[0,0];const Ro=(u0,v0,u1,v1)=>R(u0+O[0],v0+O[1],u1+O[0],v1+O[1]),W=(u,v,h)=>V(u+O[0],v+O[1],h);
    const gnd=(u0,v0,u1,v1)=>groundMin(Ro(u0,v0,u1,v1));
    const bx=(u0,v0,u1,v1,h0,h1,w,t)=>S.prism(Ro(u0,v0,u1,v1),h0,h1,w,t||w);
    const put=(u0,v0,u1,v1,h0,h1,w,t)=>{S.dy=gnd(u0,v0,u1,v1);bx(u0,v0,u1,v1,h0,h1,w,t);};
    // ---- the ground: maicillo paths round the fence with a darker edging (the Alameda's), the forecourt to 3 Oriente,
    // concrete from the east gate to 4 Oriente, the playground's sand (none of them overlaps another at its height)
    {const L=groundLayer(S,1<<13,F),ye=Y_LAYER.alamEdge,yg=Y_LAYER.alamGravel,[SU0,SV0,SU1,SV1]=pz.suelos.senderos;
      const paths=[[SU0,SV0,SU1,V0-WT],[SU0,V1+WT,SU1,SV1],[U1+WT,V0-WT,SU1,V1+WT],[SU0,V0-WT,U0-WT,V1+WT]];
      const fore=pz.suelos.explanada;
      for(const [u0,v0,u1,v1] of paths)L.rc(u0-.8,v0-.8,u1+.8,v1+.8,ye,K.edge);
      L.pl([[-56.3,-20.8],[-44.6,-20.8],[-44.6,20.8],[-56.3,20.8],[-57.3,17.6],[-57.3,-17.6]],ye,K.edge);
      L.rc(44.6,-2.6,58.6,2.6,ye,K.edge);
      for(const [u0,v0,u1,v1] of paths)L.rc(u0,v0,u1,v1,yg,K.gravel);
      L.pl(fore,yg,K.gravel);L.rc(...pz.suelos.concreto,yg,K.conc);
      L.rc(U0-WT,V0-WT,U1+WT,V1+WT,yg,K.sand);L.done();}
    // ---- the fence: a low yellow wall, pillars every 8.2 m on the long sides and halfway on the short ones, two tall
    // posts at each gate (3.2 m wide, on the axis). Thicker than the real one (0.6 m, not ~0.25): thinner, the art pixel
    // leaves only its dark outline
    {const H=.7,wall=(u0,v0,u1,v1)=>put(u0,v0,u1,v1,0,H,K.yellow,K.cap),pil=(u,v,h=1.5,s=.4)=>put(u-s,v-s,u+s,v+s,0,h,K.yellow,K.cap);
      for(let k=0;k<10;k++){const a=U0+k*rj.pilares,b=a+rj.pilares;wall(a,V0-WT,b,V0);wall(a,V1,b,V1+WT);}
      for(const u of [U0-WT,U1])for(const [a,b] of [[V0-WT,-rj.puerta],[rj.puerta,V1+WT]])wall(u,a,u+WT,b);
      for(let k=0;k<=10;k++){const u=Math.min(U1+WT/2,Math.max(U0-WT/2,U0+k*rj.pilares));pil(u,V0-WT/2);pil(u,V1+WT/2);}
      for(const u of [U0-WT/2,U1+WT/2]){pil(u,-rj.medio);pil(u,rj.medio);for(const v of [-2.05,2.05])pil(u,v,2.6,.45);}}
    // the play structures' parts, in (u,v) on S at S.dy: a slide from p to q ([u,v,h]) w wide, in k bays of two tones,
    // with its sides; a tube slide, n blocks of 1 m turning round (cu,cv) from h down
    const slide=(p,q,w,c1,c2,k=4)=>{const L=Math.hypot(q[0]-p[0],q[1]-p[1]),nu=-(q[1]-p[1])/L*w/2,nv=(q[0]-p[0])/L*w/2;
      for(let i=0;i<k;i++){const P=t=>[p[0]+(q[0]-p[0])*t,p[1]+(q[1]-p[1])*t,p[2]+(q[2]-p[2])*t],a=P(i/k),b=P((i+1)/k),c=i%2?c2:c1;
        S.face([W(a[0]-nu,a[1]-nv,a[2]),W(a[0]+nu,a[1]+nv,a[2]),W(b[0]+nu,b[1]+nv,b[2]),W(b[0]-nu,b[1]-nv,b[2])],null,c);
        for(const sg of [-1,1])S.face([W(a[0]+sg*nu,a[1]+sg*nv,a[2]),W(b[0]+sg*nu,b[1]+sg*nv,b[2]),W(b[0]+sg*nu,b[1]+sg*nv,b[2]+.35),W(a[0]+sg*nu,a[1]+sg*nv,a[2]+.35)],N3(sg*nu,sg*nv),c1);}};
    const hip=(u0,v0,u1,v1,...r)=>hipped(u0+O[0],v0+O[1],u1+O[0],v1+O[1],...r);
    const tube=(cu,cv,a0,h,n,c1,c2)=>{for(let i=0;i<n;i++){const a=a0+i*Math.PI/2,u=cu+Math.cos(a)*1.05,v=cv+Math.sin(a)*1.05,z=h-i*.55;
      bx(u-.5,v-.5,u+.5,v+.5,Math.max(.32,z-.5),z+.45,i%2?c2:c1);}};
    // a tower of the structures: four posts (pw) up to top, a deck at pl (its top in deck), solid side panels from the
    // deck up 0.9 m (the railings: open, they would be noise at this scale) on the sides in `sides` (s, n, w, e)
    const tower=(u0,v0,u1,v1,pl,top,post,deck,panel,sides='snwe',pw=.5)=>{
      for(const [u,v] of [[u0,v0],[u1-pw,v0],[u0,v1-pw],[u1-pw,v1-pw]])bx(u,v,u+pw,v+pw,0,top,post);
      bx(u0,v0,u1,v1,pl-.2,pl,post,deck);const t=.25;
      for(const [c,q] of [['s',[u0,v0,u1,v0+t]],['n',[u0,v1-t,u1,v1]],['w',[u0,v0,u0+t,v1]],['e',[u1-t,v0,u1,v1]]])if(sides.includes(c))bx(...q,pl,pl+.9,panel);};
    // ---- the big structure in the middle: the beige tower (box roof, orange tube slide to the west, a teal climbing
    // panel to the south), a bridge to the pink tower (cream pointed roof, a lilac net to the east), a wide metal slide
    // to the north and a grey concrete border to the south
    {O=pz.grande.o;S.dy=gnd(...pz.grande.caja);const pl=pz.grande.piso;
      tower(-3.6,-3.2,-1.2,-.8,pl,3.6,K.wood,K.panel,K.panel,'snw');
      bx(-3.9,-3.5,-.9,-.5,3.6,4.8,K.hood,K.hoodTop);                                              // the box roof
      tube(-5.1,-2,Math.PI/2,2.8,5,K.orange,K.orange2);
      bx(-3.6,-3.6,-1.2,-3.2,.32,pl,K.teal);                                                        // the climbing panel
      bx(-1.2,-2.8,1.8,-1.2,pl-.2,pl,K.wood,K.panel);bx(-1.2,-2.8,1.8,-2.55,pl,pl+.8,K.pink);bx(-1.2,-1.45,-.3,-1.2,pl,pl+.8,K.pink);
      tower(1.8,-3.2,4.2,-.8,pl,2.9,K.wood,K.panel,K.pink,'sne');hip(1.8,-3.2,4.2,-.8,2.9,1.7,K.cream,K.cream2,{o:.3});
      bx(4.2,-2.8,4.6,-1.2,.32,pl+.9,K.lilac);
      slide([.75,-1.2,pl],[.75,2.9,.35],1.2,K.metal,K.metal2);
      bx(-3,-7.9,2.5,-5.4,0,.45,K.grey,K.grey2);O=[0,0];}
    // ---- the small structure to the west: yellow posts under a yellow canopy (the arches), a beige drum on top, a red
    // slide to the south and a pink one to the east
    {O=pz.chica.o;S.dy=gnd(...pz.chica.caja);const pl=pz.chica.piso;
      tower(-17.2,-2.6,-12.8,.6,pl,2,K.post,K.panel,K.post,'nw');
      bx(-17.4,-2.8,-12.6,.8,2,2.35,K.post,K.cap);bx(-16.6,-2,-13.4,0,2.35,2.6,K.post,K.cap);      // the canopy, stepped
      bx(-15.6,-1.6,-14.4,-.4,2.6,3.2,K.panel,K.hood);
      slide([-15.8,-2.6,pl],[-15.8,-5.8,.35],1,K.red,K.red2,3);slide([-12.8,-1,pl],[-9.8,-1,.35],1,K.pink2,K.pink,3);O=[0,0];}
    // ---- the swings: a red frame with two seats
    {const cs=pz.columpios;S.dy=gnd(...cs.caja);
      for(const u of cs.marcos)for(const v of [-7.2,-5.2])bx(u,v,u+.45,v+.45,0,2.4,K.swing);
      bx(-28.4,-6.5,-23.15,-5.95,2.4,2.85,K.swing,K.swing2);for(const s of cs.asientos){const u=s-.45;bx(u,-6.6,u+.9,-5.85,.45,.75,K.red);}}
    // ---- the east structure: a platform with teal railings, a turret with a white hipped roof, a blue spiral slide to
    // the north-east and a striped blue one to the south
    {O=pz.oriente.o;S.dy=gnd(...pz.oriente.caja);const pl=pz.oriente.piso;
      tower(29.4,3.4,33.8,6.8,pl,pl+.9,K.rails,K.deck,K.rails,'ne');
      bx(29.4,3.4,30.2,3.65,pl,pl+.9,K.rails);bx(31.6,3.4,33.8,3.65,pl,pl+.9,K.rails);bx(29.4,4.8,29.65,6.8,pl,pl+.9,K.rails);
      for(const [u,v] of [[31.8,4.6],[33.3,4.6],[31.8,6.3],[33.3,6.3]])bx(u,v,u+.5,v+.5,pl,3.1,K.rails);
      hip(31.8,4.6,33.8,6.8,3.1,1.2,K.roofW,K.roofW2,{o:.3});
      tube(32.8,8,Math.PI,2.1,4,K.blue,K.blue4);
      slide([30.9,3.4,pl],[30.9,.2,.35],1.2,K.blue2,K.blue3);O=[0,0];}
    // ---- the shed in the north-west corner, its pergola to the south, the red board fence east of it
    {const cb=pz.cobertizo,[w0,s0,w1,s1]=cb.caja,h=cb.h,pv=cb.pergola;S.dy=gnd(w0,pv,w1,s1);
      bx(w0,s0,w1,s1,0,h,K.shedWall,K.shedRoof);bx(w0-.3,s0-.3,w1+.3,s1+.3,h,h+.2,K.shedRoof);
      const n=N3(0,1),f=(a,b,h0,h1,c)=>S.face([V(a,s1+.06,h0),V(b,s1+.06,h0),V(b,s1+.06,h1),V(a,s1+.06,h1)],n,c);
      for(const [a,b] of cb.cortinas)f(a,b,.3,2.2,K.shutter);f(...cb.reja,.8,2.2,K.grille);
      for(const [u,v] of [[w0+.2,pv],[w1-.5,pv],[(w0+w1)/2,pv]])bx(u,v,u+.3,v+.3,0,2.4,K.slat);
      for(let u=w0+.2,k=0;u<w1-.2;u+=.8,k++)bx(u,pv,Math.min(u+.5,w1-.2),s0,2.4,2.6,k%2?K.slat2:K.slat);
      put(cb.cierro.u[0],cb.cierro.v,cb.cierro.u[1],10.1,0,2,K.board);}
    // ---- outside the west end: OSM's hut (orange) and the graffiti cabinet
    put(...pz.afuera.caseta,0,2.5,K.hut,K.hutRoof);put(...pz.afuera.gabinete,0,1.6,K.graffiti);
    // ---- the paths' furniture: benches on the lawn side facing the fence, lamps on the fence side, two bins; the sign
    // outside the east gate
    const sn=pz.senderos;
    for(const u of sn.bancas.u)for(const sg of [-1,1]){const v=sg*sn.bancas.v;put(u-1.1,v-.3,u+1.1,v+.3,0,.75,K.bench,K.bench2);}
    for(const u of sn.faroles.u)for(const sg of [-1,1]){const u2=u+(sg>0?sn.faroles.norte:0),v=sg*sn.faroles.v,p=G(u2,v);
      put(u2-.15,v-.15,u2+.15,v+.15,0,4.4,K.iron);bx(u2-.45,v-.45,u2+.45,v+.45,4.4,4.8,K.iron,K.lamp);GLOW.push(p[0],S.dy+4.6,p[1]);}
    for(const [u,v] of sn.basureros)put(u-.25,v-.25,u+.25,v+.25,0,.9,K.bin);
    {S.dy=gnd(45.2,-2,46,2);for(const v of [-1.9,1.6])bx(45.4,v,45.7,v+.3,0,3.1,K.door);
      S.prism(R(...sn.letrero.caja),...sn.letrero.h,K.sign,K.sign);
      S.face([V(45.81,-1.6,2.45),V(45.81,1.6,2.45),V(45.81,1.6,2.85),V(45.81,-1.6,2.85)],N3(1,0),K.signText);}
    // ---- the trees, OSM's: one by one, and the rows split every ~7 m (the ones inside the fence a little smaller)
    {const tree=(x,y,s)=>{if(inTerrain(x,y))TREES.push([x,y,s,rr()]);};
      const one=pz.arboles.uno,rows=pz.arboles.hileras;
      const inside=(x,y)=>x>X+U0&&x<X+U1&&y>Y+V0&&y<Y+V1;
      for(const [x,y] of one)tree(x,y,inside(x,y)?.85+rr()*.15:1.15+rr()*.25);
      for(const [xa,ya,xb,yb,n] of rows)for(let i=0;i<n;i++){const t=i/(n-1),x=xa+(xb-xa)*t,y=ya+(yb-ya)*t;tree(x,y,inside(x,y)?.85+rr()*.15:1.15+rr()*.25);}}
    MODELS['juegos-alameda']={x:X,y:Y,h:own.alto};S.dy=0;}
