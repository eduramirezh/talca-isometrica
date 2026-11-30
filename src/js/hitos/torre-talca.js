  // ==== hito: torre-talca ====
  // Torre Talca, 1 Sur 865: twelve floors of offices and flats (c. 1990) in the middle of the block of 1 Norte, 1 Sur,
  // 1 and 2 Oriente, set back from both streets; built on S. What is measured is in its spec,
  // config/hitos/torre-talca.json (hitoSpec; shared with the close-up model in 3D, modelo3d/modelos/torre_talca.gd):
  // the OSM plan (w310246574: a south wing 16 m wide and a narrower north part, set back 2.6 m on the west), the
  // floors, each face's windows and ribbons, the plant room and the billboard, with the photos that back each piece
  // (a Commons photo from the west, 2007; Mapillary from 1 Norte, 1 Sur and 2 Oriente, 2018; the Esri imagery) and
  // what is approximate. Here, only how the page draws it: white walls under one roof (no coplanar lids) with a white
  // coping, a glazed ground floor under a white band, ribbons as panes between 0.9 m white piers, the red plant room
  // and the billboard with TRIFOLIA on its face (a licence of the model: its spec says so), with MODELS['trifolia']
  // on it. On the plaza's level (MODELS[...].pad), with walls 10 m deep. Method: docs/METODOLOGIA.md §9.
  {const {F,pz,col,own}=hitoSpec('torre-talca'),{V,N3}=F,H=MODELS['plaza-de-armas'].pad,fa=own.fachadas;
    const K={...KH,wall:col('muro'),white:col('blanco'),roof:col('techo'),
      red:col('rojo'),red2:col('rojo2'),frame:col('marco'),metal:col('metal')};
    const {box,WL,WU,WV,rect}=facade(S,F,K),TW=pz.torre,TOP=TW.h[1],GF=pz.planta_baja;
    const fp=own.planta,us=fp.map(p=>p[0]),vs=fp.map(p=>p[1]);
    occMark(fp);PADS.push([Math.min(...us),Math.min(...vs),Math.max(...us),Math.max(...vs),H]);S.dy=H;
    // the walls round the whole outline under one roof (no coplanar lids), a white coping on top
    fp.forEach((a,i)=>{const b=fp[(i+1)%fp.length],L=Math.hypot(b[0]-a[0],b[1]-a[1]),out=[(b[1]-a[1])/L,-(b[0]-a[0])/L];
      S.face([V(a[0],a[1],TW.h[0]),V(b[0],b[1],TW.h[0]),V(b[0],b[1],TOP),V(a[0],a[1],TOP)],N3(out[0],out[1]),K.wall);
      rect(WL(a,b,out,.09),0,L,TOP-TW.remate,TOP,K.white);});
    S.flat(fp,TOP,K.roof);
    // side i of the plan: its wall (s is the frame coordinate along it), its extent and its face template
    const side=i=>{const a=fp[i],b=fp[(i+1)%fp.length],u=a[0]===b[0],sg=u?Math.sign(b[1]-a[1]):Math.sign(a[0]-b[0]),
      W=o=>u?WU(a[0],sg,o):WV(a[1],sg,o),c=u?[a[1],b[1]]:[a[0],b[0]];
      return {w:W(),wb:W(.09),s0:Math.min(...c),s1:Math.max(...c),t:fa[TW.lados[i]]};};
    // each face, floor by floor (two tones by floor): a ribbon with `panos` panes between 0.9 m white piers over the
    // whole side, or its windows and ribbons where the spec puts them; then the glazed ground floor and its band. In
    // the order the page has always drawn them (west, east and north faces of the south wing first)
    for(const i of [7,1,6,0,3,5,4]){const {w,wb,s0,s1,t}=side(i),[p0,ph,np]=t.pisos,gl=GF.lados[i];
      for(let k=0;k<np;k++){const f=p0+k*ph,g=k%2?K.glass2:K.glass;
        for(const v of t.vanos){const [h0,h1]=k===np-1&&v.ultimo?v.ultimo:v.h;
          if(v.panos){const p=(s1-s0-.9*(v.panos+1))/v.panos;for(let j=0;j<v.panos;j++){const s=s0+.9+j*(p+.9);rect(w,s,s+p,f+h0,f+h1,g);}}
          else if(v.tipo==='cinta')rect(w,Math.min(...v.c),Math.max(...v.c),f+h0,f+h1,g);
          else rect(w,v.c-v.w/2,v.c+v.w/2,f+h0,f+h1,g);}}
      rect(w,gl[0],gl[1],GF.vidrio[0],GF.vidrio[1],K.glass2);rect(wb,s0,s1,GF.banda[0],GF.banda[1],K.white);}
    // roof: the red plant room, and the billboard on three legs along the east edge (back to the city, face to the east)
    {const sm=pz.sala_maquinas,L=pz.letrero,[u0,v0,u1,v1]=L.caja,[h0,h1]=L.h,[pu0,pu1,pw]=L.pata;
      box(...sm.caja,TOP,sm.alto,K.red,K.red2);
      for(const v of L.patas)box(pu0,v-pw,pu1,v+pw,TOP,h0,K.metal,K.metal);
      box(u0,v0,u1,v1,h0,h1,K.frame,K.metal);
      const c0=v0+L.cara[0],c1=v1-L.cara[0],z0=h0+L.cara[1],z1=h1-L.cara[1];
      rect(WU(u1,1),c0,c1,z0,z1,K.white);
      // the billboard's face, read from the east (s = v grows to the north, to the reader's right): the text in grey,
      // one rect per run of cells in a row. Cells of 0.7 × 0.75 m: the default view sees the face at 45°, and
      // narrower strokes fall under one art pixel (the logo's leaves did not fit beside the name)
      const w=WU(u1,1,.12),[cu,ch]=L.celda,G=col('letra');
      const GL={T:['###','.#.','.#.','.#.','.#.'],R:['##.','#.#','##.','#.#','#.#'],I:['#','#','#','#','#'],F:['###','#..','##.','#..','#..'],
        O:['###','#.#','#.#','#.#','###'],L:['#..','#..','#..','#..','###'],A:['.#.','#.#','###','#.#','#.#']};
      const n=[...L.texto].reduce((t,c)=>t+GL[c][0].length+1,-1),top=(z0+z1)/2+5*ch/2;
      let s=c0+(c1-c0-n*cu)/2;
      for(const c of L.texto){GL[c].forEach((r,i)=>{for(let j=0;j<r.length;){if(r[j]==='.'){j++;continue;}let e=j;while(r[e+1]==='#')e++;
        rect(w,s+j*cu,s+(e+1)*cu,top-(i+1)*ch,top-i*ch,G);j=e+1;}});s+=(GL[c][0].length+1)*cu;}}
    MODELS['torre-talca']={x:own.centro[0],y:own.centro[1],h:own.alto};MODELS['trifolia']={x:own.trifolia[0],y:own.trifolia[1],h:own.alto};S.dy=0;}
