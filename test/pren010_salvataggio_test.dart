import 'dart:io';

import 'package:archive/archive.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

import 'package:gestionale_sicurezza/services/dichiarazione_prenotazione_context.dart';
import 'package:gestionale_sicurezza/services/dichiarazione_prenotazione_salvataggio_service.dart';

DichiarazionePrenotazioneContext creaContesto({
  int numero = 5,
  String protocollo = 'FP-2026-123',
  String impresa = 'Impresa Rossi',
}) {
  return DichiarazionePrenotazioneContext(
    protocollo: protocollo,
    titoloCorso: 'Corso dimostrativo',
    dataCorso: '30/11/2026',
    impresa: impresa,
    sedeCorso: 'Aula Roma',
    partecipanti: List.generate(
      numero,
      (i) => PartecipantePrenotazione(
        discenteId: i + 1,
        nome: 'Nome ${i + 1}',
        cognome: 'Cognome ${i + 1}',
      ),
    ),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory directory;
  late Uint8List modello;
  late DichiarazionePrenotazioneSalvataggioService service;

  setUpAll(() async {
    final dati = await rootBundle.load(
      'assets/modelli/dichiarazione_prenotazione_corso.docx',
    );

    modello = dati.buffer.asUint8List(dati.offsetInBytes, dati.lengthInBytes);
  });

  setUp(() async {
    directory = await Directory.systemTemp.createTemp('pren010_salvataggio_');

    service = DichiarazionePrenotazioneSalvataggioService();
  });

  tearDown(() async {
    if (await directory.exists()) {
      await directory.delete(recursive: true);
    }
  });

  Future<File> salva({
    DichiarazionePrenotazioneContext? contesto,
    String? cartella,
    Uint8List? modelloAlternativo,
  }) {
    return service.salva(
      cartella: cartella ?? directory.path,
      modelloBytes: modelloAlternativo ?? modello,
      contesto: contesto ?? creaContesto(),
      orarioCorso: '09:00 - 18:00',
      luogoEmissione: 'Roma',
      dataEmissione: DateTime(2026, 11, 24),
    );
  }

  test('PREN010 salva un DOCX valido nella cartella scelta', () async {
    final file = await salva();

    expect(await file.exists(), isTrue);
    expect(p.dirname(file.path), directory.path);

    expect(
      p.basename(file.path),
      'Dichiarazione_prenotazione_FP-2026-123_'
      'Impresa_Rossi_2026-11-24.docx',
    );

    final archivio = ZipDecoder().decodeBytes(
      await file.readAsBytes(),
      verify: true,
    );

    expect(archivio.files.any((f) => f.name == 'word/document.xml'), isTrue);
  });

  test('PREN010 non sovrascrive documenti esistenti', () async {
    final primo = await salva();

    final contenutoOriginale = [1, 2, 3, 4, 5];

    await primo.writeAsBytes(contenutoOriginale);

    final secondo = await salva();
    final terzo = await salva();

    expect(secondo.path, isNot(primo.path));
    expect(terzo.path, isNot(secondo.path));

    expect(secondo.path, endsWith('_02.docx'));
    expect(terzo.path, endsWith('_03.docx'));

    expect(await primo.readAsBytes(), contenutoOriginale);

    expect(await directory.list().length, 3);
  });

  test('PREN010 normalizza caratteri non validi Windows', () async {
    final file = await salva(
      contesto: creaContesto(
        protocollo: '../FP:2026/123',
        impresa: 'Impresa <Rossi> / S.r.l.?',
      ),
    );

    final nome = p.basename(file.path);

    expect(RegExp(r'[<>:"/\\|?*]').hasMatch(nome), isFalse);

    expect(p.dirname(file.path), directory.path);
    expect(nome, endsWith('.docx'));
  });

  test('PREN010 rifiuta cartella inesistente', () async {
    final assente = p.join(directory.path, 'cartella_inesistente');

    await expectLater(
      salva(cartella: assente),
      throwsA(isA<FileSystemException>()),
    );

    expect(await Directory(assente).exists(), isFalse);
    expect(await directory.list().isEmpty, isTrue);
  });

  test('PREN010 rifiuta percorso relativo', () async {
    await expectLater(
      salva(cartella: 'cartella_relativa'),
      throwsArgumentError,
    );

    expect(await directory.list().isEmpty, isTrue);
  });

  test('PREN010 oltre 25 corsisti non crea file', () async {
    await expectLater(
      salva(contesto: creaContesto(numero: 26)),
      throwsArgumentError,
    );

    expect(await directory.list().isEmpty, isTrue);
  });

  test('PREN010 modello non valido non crea file parziali', () async {
    await expectLater(
      salva(modelloAlternativo: Uint8List(0)),
      throwsArgumentError,
    );

    expect(await directory.list().isEmpty, isTrue);
  });
}
