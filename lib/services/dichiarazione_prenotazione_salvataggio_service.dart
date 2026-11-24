import 'dart:io';
import 'dart:typed_data';

import 'package:path/path.dart' as p;

import 'dichiarazione_prenotazione_context.dart';
import 'dichiarazione_prenotazione_docx_service.dart';

/// Genera e salva la dichiarazione senza sovrascrivere file esistenti.
///
/// Non accede al database e non crea automaticamente cartelle.
class DichiarazionePrenotazioneSalvataggioService {
  final DichiarazionePrenotazioneDocxService _generatore;

  DichiarazionePrenotazioneSalvataggioService({
    DichiarazionePrenotazioneDocxService? generatore,
  }) : _generatore = generatore ?? DichiarazionePrenotazioneDocxService();

  Future<File> salva({
    required String cartella,
    required Uint8List modelloBytes,
    required DichiarazionePrenotazioneContext contesto,
    required String orarioCorso,
    required String luogoEmissione,
    required DateTime dataEmissione,
  }) async {
    final percorso = cartella.trim();

    if (percorso.isEmpty || !p.isAbsolute(percorso)) {
      throw ArgumentError('Selezionare una cartella di destinazione valida.');
    }

    final directory = Directory(percorso);

    if (!await directory.exists()) {
      throw FileSystemException(
        'Cartella di destinazione inesistente.',
        percorso,
      );
    }

    // Genera il documento prima di creare qualsiasi file.
    final bytes = await _generatore.genera(
      modelloBytes: modelloBytes,
      contesto: contesto,
      orarioCorso: orarioCorso,
      luogoEmissione: luogoEmissione,
      dataEmissione: dataEmissione,
    );

    final protocollo = _componenteSicuro(contesto.protocollo);
    final impresa = _componenteSicuro(contesto.impresa);
    final data = _dataFile(dataEmissione);

    final base = 'Dichiarazione_prenotazione_${protocollo}_${impresa}_$data';

    // Creazione esclusiva: non sovrascrive file gia esistenti.
    for (var copia = 1; copia <= 999; copia++) {
      final suffisso = copia == 1 ? '' : '_${copia.toString().padLeft(2, '0')}';

      final file = File(p.join(directory.path, '$base$suffisso.docx'));

      try {
        await file.create(exclusive: true);
      } on PathExistsException {
        continue;
      }

      try {
        await file.writeAsBytes(bytes, flush: true);

        return file;
      } catch (_) {
        // Rimuove soltanto il file appena creato da questo servizio.
        try {
          if (await file.exists()) {
            await file.delete();
          }
        } on FileSystemException {
          // Conserva l'errore originale di salvataggio.
        }

        rethrow;
      }
    }

    throw FileSystemException(
      'Impossibile assegnare un nome disponibile.',
      percorso,
    );
  }

  static String _componenteSicuro(String valore) {
    var testo = valore.trim().replaceAll(
      RegExp(r'[^a-zA-Z0-9\u00C0-\u00D6\u00D8-\u00F6\u00F8-\u00FF_-]+'),
      '_',
    );

    testo = testo.replaceAll(RegExp(r'^[_-]+|[_-]+$'), '');

    if (testo.length > 40) {
      testo = testo.substring(0, 40);
    }

    return testo.isEmpty ? 'Non_definito' : testo;
  }

  static String _dataFile(DateTime data) {
    final anno = data.year.toString().padLeft(4, '0');
    final mese = data.month.toString().padLeft(2, '0');
    final giorno = data.day.toString().padLeft(2, '0');

    return '$anno-$mese-$giorno';
  }
}
