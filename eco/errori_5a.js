import {linguaVisitatore} from "./imbuto.js";

const messaggi={
  it:["Controlla i dati e riprova.","Accedi di nuovo.","Non hai accesso.","Contenuto non trovato.","Aggiorna e riprova.","Troppe richieste. Attendi prima di riprovare.","Servizio non disponibile. Riprova più tardi."],
  en:["Check your details and try again.","Please sign in again.","Access denied.","Content not found.","Refresh and try again.","Too many requests. Wait before trying again.","Service unavailable. Try again later."],
  es:["Revisa los datos e inténtalo de nuevo.","Vuelve a iniciar sesión.","No tienes acceso.","No se encontró el contenido.","Actualiza la página e inténtalo de nuevo.","Demasiadas solicitudes. Espera un poco.","Servicio no disponible. Inténtalo más tarde."],
  fr:["Vérifie les informations et réessaie.","Reconnecte-toi.","Accès refusé.","Contenu introuvable.","Actualise la page et réessaie.","Trop de demandes. Patiente un instant.","Service indisponible. Réessaie plus tard."],
  de:["Prüfe deine Angaben und versuche es erneut.","Melde dich erneut an.","Kein Zugriff.","Inhalt nicht gefunden.","Aktualisiere die Seite und versuche es erneut.","Zu viele Anfragen. Warte einen Moment.","Dienst nicht verfügbar. Versuche es später erneut."],
  pt:["Confira os dados e tente novamente.","Entre novamente.","Acesso negado.","Conteúdo não encontrado.","Atualize e tente novamente.","Muitas solicitações. Aguarde um pouco.","Serviço indisponível. Tente novamente mais tarde."]
};
export async function rispostaSicura(req,esegui) {
  const u=new URL(req.url);
  if (!u.pathname.startsWith("/api/") && !u.pathname.startsWith("/daily/scheda/")) return esegui();
  let r;
  try { r=await esegui(); } catch { r=new Response(null,{status:500}); }
  if (r.status<400) return r;
  const l=u.searchParams.get("l")==="pt-BR"?"pt":linguaVisitatore(req);
  const codice=r.status>=500?6:({401:1,403:2,404:3,409:4,429:5})[r.status]??0;
  const dati=await r.clone().json().catch(()=>null);
  const servizio=dati?.errore==="Mira è spenta in questo momento: riprova più tardi." || dati?.viaggio===true || dati?.fuoriServizio===true;
  // Mantiene gli avvisi di gioco italiani e i relativi codici per le app precedenti.
  if (l==="it" && (r.status<500 || servizio) && typeof dati?.errore==="string" &&
      !/stack|dettagli|exception|error:|https?:|\.js:|trace|token=|password=|\bat \w+\s*\(/i.test(JSON.stringify(dati))) return r;
  const corpo={errore:messaggi[l][codice]};
  for(const k of ["viaggio","fuoriServizio","offline","riprovaTra","ok","pronto","acceso"])
    if (typeof dati?.[k]==="boolean" || Number.isFinite(dati?.[k])) corpo[k]=dati[k];
  const headers=new Headers({"cache-control":"private, no-store","content-language":l==="pt"?"pt-BR":l,"content-type":"application/json","vary":"Accept-Language"});
  for(const k of ["retry-after","allow","www-authenticate","access-control-allow-origin","x-frame-options","referrer-policy","x-content-type-options"])
    if (r.headers.has(k)) headers.set(k,r.headers.get(k));
  return new Response(req.method==="HEAD"?null:JSON.stringify(corpo),{status:r.status,headers});
}
