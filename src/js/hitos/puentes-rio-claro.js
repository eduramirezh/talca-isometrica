  // ==== hito: puentes-rio-claro ====
  // The two bridges over the Río Claro at the Alameda's west end, on S in grid metres: the Ruta K-60-J bridge (the
  // map's street of that name between the same points stays off the ground, s.bridge) and, 20 m south of it, the old
  // one, closed, in two parts on either side of the gap OSM leaves. What is measured (OSM ids, axes, widths, beams,
  // piers, colours, the photos that back each piece and what is approximate) lives in its spec,
  // config/hitos/puentes-rio-claro.json (hitoSpec; shared with the close-up model in 3D,
  // modelo3d/modelos/puentes_rio_claro.gd, which stands the piers on the riverbed). The new bridge's lamps glow (it is
  // a lit road); the old one has none.
  {const H=hitoSpec('puentes-rio-claro'),pz=H.pz,c=H.col,K={...KH,asph:c('asfalto'),walk:c('vereda'),beam:c('viga'),par:c('parapeto'),red:c('rojo'),
      metal:c('metal'),lamp:c('lampara'),old:c('antiguo'),old2:c('antiguo2'),oldBeam:c('viga_antigua')};
    const bridge=(pts,hw,hAt,o)=>deckBridge(S,K,pts,hw,hAt,o);
    // the Ruta K-60-J bridge
    {const n=pz.nuevo,a=n.pts[0],b=n.pts[n.pts.length-1],ha=E(...a)+n.alzar,hb=E(...b)+n.alzar,L=Math.hypot(b[0]-a[0],b[1]-a[1]);
      streets.forEach(s=>{if(s.name==='Ruta K-60-J'&&s.pts.length===2&&Math.hypot(s.pts[0][0]-a[0],s.pts[0][1]-a[1])<4&&Math.hypot(s.pts[1][0]-b[0],s.pts[1][1]-b[1])<4)s.bridge=true;});
      bridge([a,b],n.hw,p=>ha+(hb-ha)*Math.hypot(p.x-a[0],p.y-a[1])/L,{walk:n.calzada,beamD:n.viga,beamCol:K.beam,pier:n.pilas,lamps:true});}
    // the old bridge, in two parts on either side of the gap
    {const o=pz.antiguo,a=o.a,b=o.b,ha=E(...a)+o.alzar,hb=E(...b)+o.alzar,hAt=p=>ha+(hb-ha)*(p.x-a[0])/(b[0]-a[0]);
      for(const t of o.tramos)bridge(t,o.hw,hAt,{deck:K.old,balus:true,beamD:o.viga,beamCol:K.oldBeam,pier:o.pilas});}
    S.dy=0;}
