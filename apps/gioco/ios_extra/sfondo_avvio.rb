# Il generatore dello splash sostituisce LaunchScreen, ma non la vista
# di Flutter in Main. Mantieni il fondo di AvvioAllusive prima del primo frame.
def sfondo_avvio(percorso)
  originale = File.read(percorso)
  colore = '<color key="backgroundColor" red="0.050980392156862744" green="0.06274509803921569" blue="0.12549019607843137" alpha="1" colorSpace="custom" customColorSpace="sRGB"/>'
  aggiornato = originale.sub(/(<view\b[^>]*key="view"[^>]*>.*?)(<color key="backgroundColor"[^>]*\/>)/m) do
    Regexp.last_match(1) + colore
  end
  unless aggiornato.include?(colore)
    warn "Sfondo di avvio non trovato in #{percorso}"
    return false
  end
  File.write(percorso, aggiornato) if aggiornato != originale
  true
end
