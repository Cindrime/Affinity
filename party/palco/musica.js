// La musica arriva dall'album già incluso in Allusive. Solo due flussi
// in dissolvenza, solo sul tabellone. Nessun caricamento prima del gesto.
(() => {
  function brano(st) {
    if (st.fase === 'ricordi') return 'una_sola_onda';
    if (st.fase === 'fine') return 'il_giro_d_onore';
    if (st.fase === 'attesa') return 'stasera_si_gioca';
    if ((st.numeroRound ?? st.indice + 1) === st.totale) return 'l_ultima_parola';
    const tipo=st.round?.tipo;
    if (tipo==='telepatia'||tipo==='intesa') return 'sulla_stessa_onda';
    if (tipo==='impostore'||tipo==='traditore') return 'sotto_copertura';
    if (tipo==='processo'||tipo==='asta') return 'doppio_gioco';
    if (tipo==='chi_di_noi'||tipo==='scrivi_vota') return 'il_voto_segreto';
    if (tipo==='storia'||tipo==='disegno') return 'luci_in_sala';
    return 'la_sala_si_accende';
  }
  function crea(ctx){
    const master=ctx.createGain();
    master.connect(ctx.destination);
    const canali=[0,1].map(()=>{
      const audio=new Audio();
      audio.loop=true;
      audio.preload='none';
      const livello=ctx.createGain();
      livello.gain.value=0;
      ctx.createMediaElementSource(audio).connect(livello).connect(master);
      return {audio,livello,timer:null};
    });
    let indice=0, acceso=false, parlato=false, volata=false, ultimo;
    const curva=(gain,v,secondi)=>{
      gain.cancelScheduledValues(ctx.currentTime);
      gain.setTargetAtTime(v,ctx.currentTime,secondi);
    };
    function mix(){
      const piano=['presenta','scelta'].includes(ultimo?.fase);
      curva(master.gain,parlato?.065:volata?.42:piano?.16:.26,parlato?.04:.24);
    }
    function esegui(c) {
      if(c.audio.paused)c.audio.play()?.catch(()=>{}); // supporto AAC dipendente dalla TV
    }
    function scena(st,on){
      ultimo=st;volata=false;
      acceso=on;
      if(!on){for(const c of canali){clearTimeout(c.timer);c.audio.pause()}return}
      mix();
      const titolo=brano(st),prima=canali[indice];
      if(prima.titolo===titolo){esegui(prima);return}
      indice=1-indice;
      const c=canali[indice];
      clearTimeout(c.timer);
      curva(prima.livello.gain,0,.24);
      prima.timer=setTimeout(()=>prima.audio.pause(),1300);
      if(c.titolo!==titolo){
        c.titolo=titolo;
        c.audio.src='/musica/'+titolo+'.m4a';
      }
      curva(c.livello.gain,1,.35);esegui(c);
    }
    return {
      scena,
      voce(v){parlato=v;mix()},
      volata(v){if(v!==volata && acceso){volata=v;mix()}},
      arresta(){scena(ultimo,false)}
    };
  }
  window.colonnaParty={crea,brano};
})();
