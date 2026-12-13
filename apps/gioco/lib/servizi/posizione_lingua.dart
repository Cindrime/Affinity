String etichettaPosizione(int posizione, String lingua) => switch (lingua) {
  'en' => '#$posizione',
  'de' => '$posizione.',
  'es' => '$posizione.º',
  'fr' => posizione == 1 ? '${posizione}er' : '${posizione}e',
  'pt' => '${posizione}º',
  _ => '${posizione}°',
};
