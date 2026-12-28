// Posizioni assolute in raggi del modello. Ogni gesto chiude sulla stessa
// posa frontale, senza accumulare rotazioni fra due tentativi o due premi.
export function posa(gesto,azione,t){
  const impulso=Math.sin(t*Math.PI),onda=Math.sin(t*2*Math.PI)*impulso;
  const arrivo=azione==='entry'?(1-t)**3:0;
  let x=0,y=0,z=0,quota=0,scala=1;
  switch(gesto){
    case 'ritratto':
      // Solo trasformazioni del busto. La bocca non è articolata nei GLB.
      quota=-.105;
      switch(azione){
        case 'pensa':
          x=.12*impulso;y=-.28*impulso;z=.085*impulso;break;
        case 'sorpresa':
          x=-.13*impulso;quota+=.06*impulso;scala-=.045*impulso;break;
        case 'vittoria':
          x=-.10*impulso;z=.12*onda;quota+=.08*impulso;break;
        case 'rivincita':
          x=.14*onda;y=.16*impulso;quota-=.02*onda;break;
        default:
          y=-.22*arrivo+.13*onda;x=.105*impulso;quota-=.023*impulso;
      }
      break;
    case 'coppa':
    case 'trofeo':
      y=-(gesto==='coppa'?1.1:.7)*arrivo+.14*impulso;
      x=.055*onda;quota=-.22*arrivo+.074*impulso;scala-=.19*arrivo;break;
    case 'scudo':
      // Mezzo giro sull'asse inclinato, poi si pianta sul piedistallo.
      y=-1.52*arrivo+.18*onda;z=.32*arrivo;scala-=.30*arrivo;
      quota=.13*arrivo-.04*onda;break;
    case 'fiamma':
      y=-.34*arrivo;z=.055*onda;quota=-.17*arrivo+.065*impulso;
      scala-=.21*arrivo;break;
    case 'grado':
    case 'stella':
      z=-.63*arrivo+.10*onda;y=-.52*arrivo;
      scala+=-.34*arrivo+.052*impulso;break;
    case 'moneta':
      y=-Math.PI*2*arrivo+.27*impulso;quota=.14*impulso;
      scala-=.3*arrivo+.07*impulso;break;
    case 'ticket':
      z=-.32*arrivo+.1*onda;x=.42*arrivo;quota=-.25*arrivo+.065*impulso;
      scala-=.29*arrivo;break;
    case 'regalo':
      y=-.38*arrivo;z=.16*onda;quota=.11*impulso;scala-=.15*arrivo;break;
    case 'orbe':
      // L'orbe è anche un controllo. Centro e raggio rimangono fermi.
      y=-.51*arrivo+.30*impulso;x=.16*onda;z=.09*impulso;break;
    default:
      y=-.52*arrivo+.23*impulso;x=.08*impulso;quota=.032*impulso;
  }
  return {x,y,z,quota,scala};
}

// Un piccolo gruppo di punti, una sola chiamata grafica, nessuna texture.
// Le stelle disegnano un'elica, un ventaglio o la scia di una fiamma.
export function scia(posizioni,gesto,t,intensita){
  const n=posizioni.length/3;
  for(let i=0;i<n;i++){
    const u=i/n,angolo=6.283185*u,v=(u*7.61)%1;
    let x,y,z;
    if(gesto==='coppa'||gesto==='trofeo'){
      const a=angolo*2.35+t*3.1,r=.57+.28*u;
      x=Math.sin(a)*r;z=Math.cos(a)*r;
      y=-.95+1.35*u+.63*t;
    }else if(gesto==='fiamma'||gesto==='scrigno'){
      const c=(2*u-1);
      x=.59*c*(1-.46*t)+.06*Math.sin(angolo*3+t*4);
      y=-.48+(.44+.6*intensita)*t+.54*v-.33*c*c;
      z=.73+.1*v;
    }else{
      const r=.55+.39*t+.12*v;
      x=r*Math.cos(angolo);y=r*Math.sin(angolo);
      z=.35+.33*v;
    }
    posizioni[i*3]=x;posizioni[i*3+1]=y;posizioni[i*3+2]=z;
  }
}

// Apertura del regalo: sollevamento verticale prima dell'inclinazione.
// La scatola resta parallela alla base e il nastro non attraversa il bordo.
export function apriFiocco(t){
  const u=Math.min(1,Math.max(0,(t-.13)/.72));
  const alza=1-(1-u)**3;
  const ruota=Math.max(0,(u-.21)/.79);
  return {altezza:.32*alza+.046*Math.sin(Math.PI*u),
    inclinazione:.125*ruota,scarto:.085*ruota};
}
