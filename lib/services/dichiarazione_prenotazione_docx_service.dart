import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:xml/xml.dart';

import 'dichiarazione_prenotazione_context.dart';

/// Generatore DOCX dedicato alle dichiarazioni di prenotazione.
///
/// Opera esclusivamente in memoria.
/// Non accede al database e non modifica il modello ricevuto.
class DichiarazionePrenotazioneDocxService {
  static const int maxPartecipanti = 25;

  static const int _larghezzaTabella = 9723;

  static const List<int> _larghezzeColonne = [972, 4375, 4376];
  static const String _w =
      'http://schemas.openxmlformats.org/wordprocessingml/2006/main';

  Future<Uint8List> genera({
    required Uint8List modelloBytes,
    required DichiarazionePrenotazioneContext contesto,
    required String orarioCorso,
    required String luogoEmissione,
    required DateTime dataEmissione,
  }) async {
    if (contesto.numeroPartecipanti > maxPartecipanti) {
      throw ArgumentError(
        'La dichiarazione consente al massimo '
        '$maxPartecipanti partecipanti. '
        'Partecipanti presenti: ${contesto.numeroPartecipanti}.',
      );
    }

    if (modelloBytes.isEmpty) {
      throw ArgumentError('Modello Word vuoto.');
    }

    final luogo = luogoEmissione.trim();

    if (luogo.isEmpty) {
      throw ArgumentError('Luogo di emissione obbligatorio.');
    }

    final archivio = ZipDecoder().decodeBytes(modelloBytes, verify: true);

    final documenti = archivio.files
        .where((file) => file.name == 'word/document.xml')
        .toList();

    if (documenti.length != 1) {
      throw StateError('Struttura DOCX non valida.');
    }

    final documento = XmlDocument.parse(
      utf8.decode(documenti.single.content as List<int>),
    );

    final tabelle = documento.findAllElements('tbl', namespace: _w).toList();

    if (tabelle.length != 4) {
      throw StateError('Struttura delle tabelle non compatibile.');
    }

    final tabella = tabelle[2];

    final righe = tabella.findElements('tr', namespace: _w).toList();

    if (righe.length != 11) {
      throw StateError('Struttura della tabella partecipanti non compatibile.');
    }

    final intestazione = righe.first;

    final celleIntestazione = intestazione
        .findElements('tc', namespace: _w)
        .map(_testo)
        .toList();

    if (celleIntestazione.length != 3 ||
        celleIntestazione[0].trim() != 'N.' ||
        celleIntestazione[1].trim() != 'NOME' ||
        celleIntestazione[2].trim() != 'COGNOME') {
      throw StateError('Intestazione partecipanti non riconosciuta.');
    }

    final modelliRighe = righe.skip(1).toList();

    for (var i = 0; i < modelliRighe.length; i++) {
      final numero = (i + 1).toString().padLeft(2, '0');

      final celle = modelliRighe[i].findElements('tc', namespace: _w).toList();

      if (celle.length != 3 ||
          _testo(celle[0]).trim() != numero ||
          _testo(celle[1]).trim() != '{{PARTECIPANTE_${numero}_NOME}}' ||
          _testo(celle[2]).trim() != '{{PARTECIPANTE_${numero}_COGNOME}}') {
        throw StateError('Riga modello partecipante non compatibile: $numero.');
      }
    }

    // Preserva gli stili originali delle dieci righe.
    final prototipi = modelliRighe.map((riga) => riga.copy()).toList();

    for (final riga in modelliRighe) {
      riga.remove();
    }

    _impostaProprietaRiga(intestazione, 'tblHeader');

    for (var i = 0; i < contesto.partecipanti.length; i++) {
      final partecipante = contesto.partecipanti[i];

      final riga = prototipi[i % prototipi.length].copy();

      tabella.children.add(riga);

      final celle = riga.findElements('tc', namespace: _w).toList();

      if (celle.length != 3) {
        throw StateError(
          'Riga partecipante non valida: attese 3 celle, '
          'trovate ${celle.length}.',
        );
      }

      _impostaTestoCella(celle[0], (i + 1).toString().padLeft(2, '0'));

      _impostaTestoCella(celle[1], partecipante.nome);
      _impostaTestoCella(celle[2], partecipante.cognome);

      _impostaProprietaRiga(riga, 'cantSplit');
    }

    _impostaLarghezzeTabella(tabella);

    final valori = <String, String>{
      '{{PROTOCOLLO}}': contesto.protocollo,
      '{{DATA_CORSO}}': contesto.dataCorso,
      '{{TITOLO_CORSO}}': contesto.titoloCorso,
      '{{IMPRESA}}': contesto.impresa,
      '{{SEDE_CORSO}}': _facoltativo(contesto.sedeCorso),
      '{{ORARIO_CORSO}}': _facoltativo(orarioCorso),
      '{{LUOGO_EMISSIONE}}': luogo,
      '{{DATA_EMISSIONE}}': _formattaData(dataEmissione),
    };

    final sostituzioni = <String, int>{
      for (final chiave in valori.keys) chiave: 0,
    };

    for (final paragrafo in documento.findAllElements('p', namespace: _w)) {
      _sostituisciParagrafo(paragrafo, valori, sostituzioni);
    }

    for (final voce in sostituzioni.entries) {
      if (voce.value != 1) {
        throw StateError('Segnaposto mancante o duplicato: ${voce.key}.');
      }
    }

    final residui = RegExp(r'\{\{[^{}]+\}\}');

    for (final paragrafo in documento.findAllElements('p', namespace: _w)) {
      if (residui.hasMatch(_testo(paragrafo))) {
        throw StateError('Segnaposto residui nel documento generato.');
      }
    }

    final nuovoArchivio = Archive();

    for (final file in archivio.files) {
      if (file.name == 'word/document.xml') {
        final bytes = utf8.encode(documento.toXmlString());

        nuovoArchivio.addFile(ArchiveFile(file.name, bytes.length, bytes));
      } else {
        // Mantiene inalterato il contenuto delle altre parti DOCX.
        nuovoArchivio.addFile(file);
      }
    }

    final risultato = ZipEncoder().encode(nuovoArchivio);

    if (risultato == null || risultato.isEmpty) {
      throw StateError('Generazione archivio DOCX fallita.');
    }

    return Uint8List.fromList(risultato);
  }

  /// Uniforma griglia, intestazione e celle dei partecipanti.
  ///
  /// Tutte le larghezze sono espresse in twip.
  /// La tabella resta entro i margini del modello A4.
  static void _impostaLarghezzeTabella(XmlElement tabella) {
    final proprieta = tabella.findElements('tblPr', namespace: _w).single;

    final larghezza = proprieta.findElements('tblW', namespace: _w).single;

    larghezza.setAttribute('type', 'dxa', namespace: _w);

    larghezza.setAttribute('w', _larghezzaTabella.toString(), namespace: _w);

    final layout = proprieta.findElements('tblLayout', namespace: _w).single;

    layout.setAttribute('type', 'fixed', namespace: _w);

    final griglia = tabella.findElements('tblGrid', namespace: _w).single;

    final colonne = griglia.findElements('gridCol', namespace: _w).toList();

    if (colonne.length != _larghezzeColonne.length) {
      throw StateError('Griglia della tabella partecipanti non valida.');
    }

    for (var i = 0; i < colonne.length; i++) {
      colonne[i].setAttribute(
        'w',
        _larghezzeColonne[i].toString(),
        namespace: _w,
      );
    }

    final righe = tabella.findElements('tr', namespace: _w).toList();

    for (final riga in righe) {
      final celle = riga.findElements('tc', namespace: _w).toList();

      if (celle.length != _larghezzeColonne.length) {
        throw StateError('Numero celle partecipanti non compatibile.');
      }

      for (var i = 0; i < celle.length; i++) {
        final proprietaCella = celle[i]
            .findElements('tcPr', namespace: _w)
            .single;

        final larghezzaCella = proprietaCella
            .findElements('tcW', namespace: _w)
            .single;

        larghezzaCella.setAttribute('type', 'dxa', namespace: _w);

        larghezzaCella.setAttribute(
          'w',
          _larghezzeColonne[i].toString(),
          namespace: _w,
        );
      }
    }
  }

  static String _testo(XmlNode nodo) {
    return nodo
        .findAllElements('t', namespace: _w)
        .map((elemento) => elemento.innerText)
        .join();
  }

  static String _facoltativo(String valore) {
    final testo = valore.trim();
    return testo.isEmpty ? 'Da definire' : testo;
  }

  static String _formattaData(DateTime data) {
    final g = data.day.toString().padLeft(2, '0');
    final m = data.month.toString().padLeft(2, '0');
    final a = data.year.toString().padLeft(4, '0');

    return '$g/$m/$a';
  }

  static void _impostaTestoCella(XmlElement cella, String valore) {
    final nodi = cella.findAllElements('t', namespace: _w).toList();

    if (nodi.isEmpty) {
      throw StateError('Cella Word senza nodo testuale.');
    }

    _impostaTesto(nodi.first, valore);

    for (final nodo in nodi.skip(1)) {
      _impostaTesto(nodo, '');
    }
  }

  static void _impostaTesto(XmlElement nodo, String valore) {
    nodo.children
      ..clear()
      ..add(XmlText(valore));

    nodo.setAttribute('xml:space', 'preserve');
  }

  static void _impostaProprietaRiga(XmlElement riga, String proprieta) {
    var proprietaRiga = riga.findElements('trPr', namespace: _w).firstOrNull;

    if (proprietaRiga == null) {
      proprietaRiga = XmlElement(XmlName('trPr', 'w'));

      final indiceCella = riga.children.indexWhere(
        (nodo) => nodo is XmlElement && nodo.name.local == 'tc',
      );

      riga.children.insert(indiceCella < 0 ? 0 : indiceCella, proprietaRiga);
    }

    final esistenti = proprietaRiga
        .findElements(proprieta, namespace: _w)
        .toList();

    for (final elemento in esistenti) {
      elemento.remove();
    }

    final nuova = XmlElement(XmlName(proprieta, 'w'));

    // cantSplit precede trHeight e tblHeader nell'ordine OOXML.
    if (proprieta == 'cantSplit') {
      final indice = proprietaRiga.children.indexWhere(
        (nodo) =>
            nodo is XmlElement &&
            const [
              'trHeight',
              'tblHeader',
              'tblCellSpacing',
              'jc',
              'hidden',
              'ins',
              'del',
              'trPrChange',
            ].contains(nodo.name.local),
      );

      if (indice >= 0) {
        proprietaRiga.children.insert(indice, nuova);
        return;
      }
    }

    proprietaRiga.children.add(nuova);
  }

  static void _sostituisciParagrafo(
    XmlElement paragrafo,
    Map<String, String> valori,
    Map<String, int> sostituzioni,
  ) {
    final nodi = paragrafo.findAllElements('t', namespace: _w).toList();

    if (nodi.isEmpty) {
      return;
    }

    final originale = nodi.map((nodo) => nodo.innerText).join();

    final occorrenze = RegExp(
      r'\{\{[A-Z0-9_]+\}\}',
    ).allMatches(originale).toList();

    // Procede da destra a sinistra per conservare gli indici.
    for (final match in occorrenze.reversed) {
      final chiave = match.group(0)!;
      final valore = valori[chiave];

      if (valore == null) {
        continue;
      }

      var posizione = 0;
      var inserito = false;

      for (final nodo in nodi) {
        final testo = nodo.innerText;
        final inizio = posizione;
        final fine = posizione + testo.length;

        posizione = fine;

        if (fine <= match.start || inizio >= match.end) {
          continue;
        }

        final da = match.start > inizio ? match.start - inizio : 0;

        final a = match.end < fine ? match.end - inizio : testo.length;

        final sostituto = inserito ? '' : valore;

        _impostaTesto(
          nodo,
          testo.substring(0, da) + sostituto + testo.substring(a),
        );

        inserito = true;
      }

      if (inserito) {
        sostituzioni[chiave] = (sostituzioni[chiave] ?? 0) + 1;
      }
    }
  }
}
