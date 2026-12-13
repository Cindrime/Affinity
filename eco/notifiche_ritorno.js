const MESSAGGI = {
  torneo: {
    it: ["Il torneo sta per iniziare. Ci sei?", "Manca poco al torneo. Preparati a giocare!", "Il prossimo torneo è quasi al via. Vuoi unirti?"],
    en: ["The tournament is about to start. Are you in?", "The tournament is nearly here. Get ready to play!", "The next tournament is almost underway. Want to join?"],
    es: ["El torneo está a punto de empezar. ¿Te apuntas?", "Falta poco para el torneo. ¡Prepárate para jugar!", "El próximo torneo está por comenzar. ¿Vienes?"],
    fr: ["Le tournoi va commencer. Tu es de la partie ?", "Le tournoi approche. Prépare-toi à jouer !", "Le prochain tournoi va bientôt commencer. Tu nous rejoins ?"],
    de: ["Das Turnier beginnt gleich. Bist du dabei?", "Bald geht das Turnier los. Mach dich bereit!", "Das nächste Turnier startet in Kürze. Spielst du mit?"],
    pt: ["O torneio vai começar. Você vai jogar?", "Falta pouco para o torneio. Prepare-se para jogar!", "O próximo torneio já vai começar. Quer participar?"],
  },
  sfida: {
    it: ["Hai ricevuto una sfida da un amico. Vuoi giocare?", "Un amico ti ha sfidato. Tocca a te!", "La sfida di un amico ti aspetta. Accettala quando vuoi."],
    en: ["A friend sent you a challenge. Want to play?", "A friend challenged you. Your move!", "A friend’s challenge is waiting. Accept it when you’re ready."],
    es: ["Un amigo te ha enviado un reto. ¿Quieres jugar?", "Un amigo te ha retado. ¡Te toca!", "Tienes un reto de un amigo. Acéptalo cuando quieras."],
    fr: ["Un ami t’a lancé un défi. Envie de jouer ?", "Un ami te défie. À toi de jouer !", "Le défi d’un ami t’attend. Accepte-le quand tu veux."],
    de: ["Ein Freund hat dich herausgefordert. Spielst du mit?", "Ein Freund fordert dich heraus. Du bist dran!", "Eine Herausforderung wartet auf dich. Nimm sie an, wenn du magst."],
    pt: ["Um amigo enviou um desafio. Quer jogar?", "Um amigo desafiou você. Agora é a sua vez!", "O desafio de um amigo está esperando. Aceite quando quiser."],
  },
  serie: {
    it: ["Il Daily di oggi può allungare la tua serie.", "Ti manca il Daily di oggi per continuare la serie.", "La tua serie è ancora in gioco. Prova il Daily."],
    en: ["Today’s Daily could extend your streak.", "Play today’s Daily to keep your streak going.", "Your streak is still going. Give the Daily a try."],
    es: ["El Daily de hoy puede alargar tu racha.", "Juega el Daily de hoy para mantener tu racha.", "Tu racha sigue en juego. Prueba el Daily."],
    fr: ["Le Daily d’aujourd’hui peut prolonger ta série.", "Joue au Daily du jour pour continuer ta série.", "Ta série continue. Tente le Daily."],
    de: ["Mit dem heutigen Daily kannst du deine Serie verlängern.", "Spiel das heutige Daily, um deine Serie fortzusetzen.", "Deine Serie läuft noch. Versuch dich am Daily."],
    pt: ["O Daily de hoje pode prolongar sua sequência.", "Jogue o Daily de hoje para manter sua sequência.", "Sua sequência continua. Que tal tentar o Daily?"],
  },
  daily: {
    it: ["Il Daily di oggi è pronto. Vuoi provare?", "Hai qualche minuto? Il Daily ti aspetta.", "Nuovo giorno, nuovo Daily. Parti dal primo indizio."],
    en: ["Today’s Daily is ready. Want to try it?", "Got a few minutes? The Daily is waiting.", "New day, new Daily. Start with the first clue."],
    es: ["El Daily de hoy está listo. ¿Quieres probarlo?", "¿Tienes unos minutos? El Daily te espera.", "Nuevo día, nuevo Daily. Empieza por la primera pista."],
    fr: ["Le Daily d’aujourd’hui est prêt. Tu veux essayer ?", "Tu as quelques minutes ? Le Daily t’attend.", "Nouveau jour, nouveau Daily. Commence par le premier indice."],
    de: ["Das heutige Daily ist bereit. Möchtest du es versuchen?", "Hast du ein paar Minuten? Das Daily wartet.", "Neuer Tag, neues Daily. Fang mit dem ersten Hinweis an."],
    pt: ["O Daily de hoje está pronto. Quer tentar?", "Tem alguns minutos? O Daily está esperando.", "Dia novo, Daily novo. Comece pela primeira dica."],
  },
};

function giornoEOraLocali(adesso, fuso) {
  if (!Number.isFinite(adesso) || typeof fuso !== "string" || !fuso || /^[+-]/.test(fuso)) return null;
  try {
    const formato = new Intl.DateTimeFormat("en-GB", {
      timeZone: fuso, year: "numeric", month: "2-digit", day: "2-digit", hour: "2-digit", hourCycle: "h23",
    });
    const { year, month, day, hour } = Object.fromEntries(formato.formatToParts(adesso).map(({ type, value }) => [type, value]));
    return { giorno: `${year}-${month}-${day}`, ora: Number(hour) };
  } catch (errore) {
    if (errore instanceof RangeError) return null;
    throw errore;
  }
}

/**
 * Seleziona una proposta senza inviarla. Il chiamante fornisce consenso e segnali
 * attuali, ora del server e un registro che comprende gli altri promemoria.
 * Prima della consegna va riservato atomicamente il giorno per account.
 */
export function scegliNotificaRitorno({
  attivo = false, consenso, registroCompleto, lingua, fuso, adesso,
  ultimoGiorno = null, segnali, inviiPerMotivo,
} = {}) {
  if (attivo !== true || consenso !== true || registroCompleto !== true) return null;
  const locale = giornoEOraLocali(adesso, fuso);
  if (!locale || locale.ora < 8 || locale.ora >= 22) return null;
  if (ultimoGiorno !== null && (typeof ultimoGiorno !== "string" ||
      !/^\d{4}-\d{2}-\d{2}$/.test(ultimoGiorno) || ultimoGiorno >= locale.giorno)) return null;

  const motivo = [
    ["torneo", segnali?.torneoImminente],
    ["sfida", segnali?.sfidaInAttesa],
    ["serie", segnali?.serieARischio === true && segnali?.dailyDaFare === true],
    ["daily", segnali?.dailyDaFare],
  ].find(([, valido]) => valido === true)?.[0];
  const codice = lingua === "pt-BR" ? "pt" : lingua;
  const traduzioni = MESSAGGI[motivo];
  if (!traduzioni || !Object.hasOwn(traduzioni, codice)) return null;
  const varianti = traduzioni[codice];

  const invii = inviiPerMotivo?.[motivo] ?? 0;
  if (!Number.isSafeInteger(invii) || invii < 0) return null;
  const indice = invii % varianti.length;
  return { id: `${motivo}-${indice + 1}`, giorno: locale.giorno, titolo: "Allusive", messaggio: varianti[indice] };
}
