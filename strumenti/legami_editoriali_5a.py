"""Controlli prima di preparare le evidenze, senza generare archivi."""


def _testo(v):
    return isinstance(v, str) and bool(v.strip())


def _gruppo(v):
    return isinstance(v, list) and bool(v) and all(map(_testo, v))


def legami_editoriali(dati):
    if not isinstance(dati, dict) or any(
        type(v) is not int or v != 1
        for v in (dati.get('version'), dati.get('versione', 1))
    ):
        raise ValueError('Versione dei legami editoriali non supportata')
    for nome in ('situazioni', 'categorie'):
        gruppi = dati.get(nome)
        if not isinstance(gruppi, list) or not all(map(_gruppo, gruppi)):
            raise ValueError('Gruppi editoriali non validi')
    for nome in ('relazioni', 'vicinanzeSolo', 'altriSignificati'):
        tabella = dati.get(nome)
        if not isinstance(tabella, dict):
            raise ValueError('Tabella editoriale non valida')
        for parola, righe in tabella.items():
            if not _testo(parola):
                raise ValueError('Parola non valida')
            if nome == 'altriSignificati':
                if not _gruppo(righe):
                    raise ValueError('Significati non validi')
                continue
            if not isinstance(righe, dict) or not all(map(_testo, righe)):
                raise ValueError('Gruppo editoriale non valido')
            for valore in righe.values():
                if nome == 'relazioni':
                    if not _testo(valore):
                        raise ValueError('Relazione non valida')
                elif (not isinstance(valore, list) or len(valore) != 5
                      or not _testo(valore[4]) or not all(
                          type(n) in (int, float) and 0 <= n <= 100 for n in valore[:4])):
                    raise ValueError('Vicinanza editoriale non valida')
    return dati
