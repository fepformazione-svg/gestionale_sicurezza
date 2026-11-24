import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'dichiarazione_prenotazione_context.dart';
import 'dichiarazione_prenotazione_data.dart';

/// Recupera esclusivamente i dati necessari alla dichiarazione.
///
/// La connessione viene fornita dal chiamante.
/// Non apre, non chiude e non modifica il database.
class DichiarazionePrenotazioneRepository {
  final Database _database;

  DichiarazionePrenotazioneRepository(this._database);

  Future<DichiarazionePrenotazioneContext> caricaContesto(
    int prenotazioneId,
  ) async {
    if (prenotazioneId <= 0) {
      throw StateError('Identificativo prenotazione non valido.');
    }

    // Un'unica query mantiene coerente la lettura del gruppo.
    final righe = await _database.rawQuery(
      '''
      SELECT
        riferimento.id AS riferimento_id,
        riferimento.prot AS protocollo,
        riferimento.data AS data_corso,
        riferimento.impresa_id AS impresa_id,
        riferimento.corso_id AS corso_id,
        riferimento.aula_sede_id AS sede_riferimento_id,

        i.id AS impresa_collegata_id,
        i.intestazione AS impresa,
        c.id AS corso_collegato_id,
        c.denominazione AS titolo_corso,

        aula.id AS sede_collegata_id,
        aula.denominazione AS sede,
        aula.indirizzo AS indirizzo_sede,
        aula.comune AS comune_sede,

        p.id AS prenotazione_id,
        p.data AS data_partecipante,
        p.discente_id AS discente_id,
        p.aula_sede_id AS sede_partecipante_id,

        d.id AS discente_collegato_id,
        d.nome AS nome,
        d.cognome AS cognome

      FROM prenotazioni riferimento

      LEFT JOIN imprese i
        ON i.id = riferimento.impresa_id

      LEFT JOIN corsi c
        ON c.id = riferimento.corso_id

      LEFT JOIN aule_sedi aula
        ON aula.id = riferimento.aula_sede_id

      LEFT JOIN prenotazioni p
        ON p.prot = riferimento.prot
        AND p.corso_id = riferimento.corso_id
        AND p.impresa_id = riferimento.impresa_id


      LEFT JOIN discenti d
        ON d.id = p.discente_id

      WHERE riferimento.id = ?

      ORDER BY p.id ASC
      ''',
      [prenotazioneId],
    );

    if (righe.isEmpty) {
      throw StateError('Prenotazione non trovata.');
    }

    final prima = righe.first;

    final protocollo = _testo(prima['protocollo']);
    final dataNormalizzata = _normalizzaData(prima['data_corso']);

    final dataCorso =
        '${dataNormalizzata.substring(8, 10)}/'
        '${dataNormalizzata.substring(5, 7)}/'
        '${dataNormalizzata.substring(0, 4)}';
    final titoloCorso = _testo(prima['titolo_corso']);
    final impresa = _testo(prima['impresa']);

    if (protocollo.isEmpty) {
      throw StateError('Protocollo della prenotazione mancante.');
    }

    if (dataCorso.isEmpty) {
      throw StateError('Data del corso mancante.');
    }

    if (prima['impresa_collegata_id'] == null || impresa.isEmpty) {
      throw StateError('Impresa non collegata o non valida.');
    }

    if (prima['corso_collegato_id'] == null || titoloCorso.isEmpty) {
      throw StateError('Corso non collegato o non valido.');
    }

    final sedeId = prima['sede_riferimento_id'];

    if (sedeId != null && prima['sede_collegata_id'] == null) {
      throw StateError('Sede collegata non trovata.');
    }

    final sedeCorso = [
      _testo(prima['sede']),
      _testo(prima['indirizzo_sede']),
      _testo(prima['comune_sede']),
    ].where((valore) => valore.isNotEmpty).join(' - ');

    final partecipanti = <PartecipantePrenotazione>[];
    final ids = <int>{};

    for (final riga in righe) {
      if (riga['prenotazione_id'] == null) {
        throw StateError('Nessuna prenotazione associata al gruppo.');
      }

      final dataPartecipante = _normalizzaData(riga['data_partecipante']);

      if (dataPartecipante != dataNormalizzata) {
        continue;
      }

      if (riga['sede_partecipante_id'] != sedeId) {
        throw StateError('Sedi incoerenti nel gruppo di prenotazioni.');
      }

      final discenteId = riga['discente_id'];

      if (discenteId is! int ||
          discenteId <= 0 ||
          riga['discente_collegato_id'] != discenteId) {
        throw StateError(
          'Il gruppo contiene un discente non collegato o inesistente.',
        );
      }

      if (!ids.add(discenteId)) {
        throw StateError(
          'Il gruppo contiene un identificativo discente duplicato.',
        );
      }

      final nome = _testo(riga['nome']);
      final cognome = _testo(riga['cognome']);

      if (nome.isEmpty || cognome.isEmpty) {
        throw StateError('Il gruppo contiene un nominativo incompleto.');
      }

      partecipanti.add(
        PartecipantePrenotazione(
          discenteId: discenteId,
          nome: nome,
          cognome: cognome,
        ),
      );
    }

    return DichiarazionePrenotazioneContext(
      protocollo: protocollo,
      titoloCorso: titoloCorso,
      dataCorso: dataCorso,
      impresa: impresa,
      sedeCorso: sedeCorso,
      partecipanti: partecipanti,
    );
  }

  static String _normalizzaData(Object? valore) {
    try {
      return DichiarazionePrenotazioneData.normalizza(_testo(valore));
    } on FormatException {
      throw StateError('Il gruppo contiene una data corso non valida.');
    }
  }

  static String _testo(Object? valore) {
    return valore?.toString().trim() ?? '';
  }
}
