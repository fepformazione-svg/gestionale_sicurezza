/// Partecipante effettivamente associato alla prenotazione.
class PartecipantePrenotazione {
  final int discenteId;
  final String nome;
  final String cognome;

  const PartecipantePrenotazione({
    required this.discenteId,
    required this.nome,
    required this.cognome,
  });

  String get nomeCognome => '$nome $cognome'.trim();
}

/// Contesto immutabile della dichiarazione di prenotazione.
///
/// Non accede direttamente al database e non modifica i dati originali.
/// Valida e organizza esclusivamente i dati ricevuti.
class DichiarazionePrenotazioneContext {
  final String protocollo;
  final String titoloCorso;
  final String dataCorso;
  final String impresa;
  final String sedeCorso;

  final List<PartecipantePrenotazione> partecipanti;

  DichiarazionePrenotazioneContext({
    required String protocollo,
    required String titoloCorso,
    required String dataCorso,
    required String impresa,
    required String sedeCorso,
    required List<PartecipantePrenotazione> partecipanti,
  }) : protocollo = _obbligatorio(protocollo, 'protocollo'),
       titoloCorso = _obbligatorio(titoloCorso, 'titoloCorso'),
       dataCorso = _obbligatorio(dataCorso, 'dataCorso'),
       impresa = _obbligatorio(impresa, 'impresa'),
       sedeCorso = sedeCorso.trim(),
       partecipanti = _validaPartecipanti(partecipanti);

  int get numeroPartecipanti => partecipanti.length;

  static String _obbligatorio(String valore, String campo) {
    final risultato = valore.trim();

    if (risultato.isEmpty) {
      throw ArgumentError.value(
        valore,
        campo,
        'Il campo non puo essere vuoto.',
      );
    }

    return risultato;
  }

  static List<PartecipantePrenotazione> _validaPartecipanti(
    List<PartecipantePrenotazione> elenco,
  ) {
    if (elenco.isEmpty) {
      throw ArgumentError('La dichiarazione richiede almeno un partecipante.');
    }

    final ids = <int>{};
    final risultato = <PartecipantePrenotazione>[];

    for (final partecipante in elenco) {
      if (partecipante.discenteId <= 0) {
        throw ArgumentError('Identificativo discente non valido.');
      }

      if (!ids.add(partecipante.discenteId)) {
        throw ArgumentError('Identificativo discente duplicato.');
      }

      final nome = _obbligatorio(partecipante.nome, 'nome');
      final cognome = _obbligatorio(partecipante.cognome, 'cognome');

      risultato.add(
        PartecipantePrenotazione(
          discenteId: partecipante.discenteId,
          nome: nome,
          cognome: cognome,
        ),
      );
    }

    risultato.sort((a, b) {
      final confrontoCognome = a.cognome.toLowerCase().compareTo(
        b.cognome.toLowerCase(),
      );

      if (confrontoCognome != 0) {
        return confrontoCognome;
      }

      final confrontoNome = a.nome.toLowerCase().compareTo(
        b.nome.toLowerCase(),
      );

      if (confrontoNome != 0) {
        return confrontoNome;
      }

      return a.discenteId.compareTo(b.discenteId);
    });

    return List<PartecipantePrenotazione>.unmodifiable(risultato);
  }
}
