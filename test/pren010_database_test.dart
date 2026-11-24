import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:gestionale_sicurezza/services/dichiarazione_prenotazione_repository.dart';

void main() {
  late Database db;
  late DichiarazionePrenotazioneRepository repository;

  setUpAll(() {
    sqfliteFfiInit();
  });

  setUp(() async {
    db = await databaseFactoryFfi.openDatabase(
      inMemoryDatabasePath,
      options: OpenDatabaseOptions(singleInstance: false),
    );

    await db.execute('''
      CREATE TABLE imprese (
        id INTEGER PRIMARY KEY,
        intestazione TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE corsi (
        id INTEGER PRIMARY KEY,
        denominazione TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE discenti (
        id INTEGER PRIMARY KEY,
        nome TEXT,
        cognome TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE aule_sedi (
        id INTEGER PRIMARY KEY,
        denominazione TEXT,
        indirizzo TEXT,
        comune TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE prenotazioni (
        id INTEGER PRIMARY KEY,
        discente_id INTEGER,
        impresa_id INTEGER,
        corso_id INTEGER,
        aula_sede_id INTEGER,
        data TEXT,
        prot TEXT,
        aperto INTEGER DEFAULT 1,
        conferma INTEGER DEFAULT 0,
        registro INTEGER DEFAULT 0,
        ok INTEGER DEFAULT 0
      )
    ''');

    await db.insert('imprese', {
      'id': 1,
      'intestazione': 'Impresa Demo S.r.l.',
    });

    await db.insert('imprese', {
      'id': 2,
      'intestazione': 'Altra impresa S.r.l.',
    });

    await db.insert('corsi', {
      'id': 1,
      'denominazione': 'Formazione lavoratori',
    });

    await db.insert('corsi', {'id': 2, 'denominazione': 'Altro corso'});

    await db.insert('aule_sedi', {
      'id': 1,
      'denominazione': 'Aula F&P',
      'indirizzo': 'Via Esempio 10',
      'comune': 'Roma',
    });

    await db.insert('aule_sedi', {
      'id': 2,
      'denominazione': 'Altra aula',
      'comune': 'Roma',
    });

    for (var i = 1; i <= 60; i++) {
      await db.insert('discenti', {
        'id': i,
        'nome': 'Nome $i',
        'cognome': 'Cognome $i',
      });
    }

    repository = DichiarazionePrenotazioneRepository(db);
  });

  tearDown(() async {
    await db.close();
  });

  Future<void> aggiungiPrenotazione({
    required int id,
    required int? discenteId,
    int impresaId = 1,
    int corsoId = 1,
    int? sedeId = 1,
    String data = '30/11/2026',
    String protocollo = 'FP-2026-001',
  }) async {
    await db.insert('prenotazioni', {
      'id': id,
      'discente_id': discenteId,
      'impresa_id': impresaId,
      'corso_id': corsoId,
      'aula_sede_id': sedeId,
      'data': data,
      'prot': protocollo,
    });
  }

  group('PREN010 - Recupero partecipanti SQLite', () {
    test('recupera tutti i dati della prenotazione', () async {
      await aggiungiPrenotazione(id: 1, discenteId: 1);

      final contesto = await repository.caricaContesto(1);

      expect(contesto.protocollo, 'FP-2026-001');
      expect(contesto.titoloCorso, 'Formazione lavoratori');
      expect(contesto.dataCorso, '30/11/2026');
      expect(contesto.impresa, 'Impresa Demo S.r.l.');
      expect(contesto.sedeCorso, 'Aula F&P - Via Esempio 10 - Roma');
      expect(contesto.numeroPartecipanti, 1);
    });

    test('recupera tutti i partecipanti dello stesso gruppo', () async {
      await aggiungiPrenotazione(id: 1, discenteId: 1);
      await aggiungiPrenotazione(id: 2, discenteId: 2);
      await aggiungiPrenotazione(id: 3, discenteId: 3);

      final contesto = await repository.caricaContesto(1);

      expect(contesto.numeroPartecipanti, 3);
      expect(contesto.partecipanti.map((p) => p.discenteId).toSet(), {1, 2, 3});
    });

    test('esclude partecipanti di altre imprese', () async {
      await aggiungiPrenotazione(id: 1, discenteId: 1);

      await aggiungiPrenotazione(id: 2, discenteId: 2, impresaId: 2);

      final contesto = await repository.caricaContesto(1);

      expect(contesto.numeroPartecipanti, 1);
      expect(contesto.partecipanti.first.discenteId, 1);
    });

    test('esclude partecipanti di altri corsi', () async {
      await aggiungiPrenotazione(id: 1, discenteId: 1);

      await aggiungiPrenotazione(id: 2, discenteId: 2, corsoId: 2);

      final contesto = await repository.caricaContesto(1);

      expect(contesto.numeroPartecipanti, 1);
    });

    test('esclude partecipanti con data differente', () async {
      await aggiungiPrenotazione(id: 1, discenteId: 1);

      await aggiungiPrenotazione(id: 2, discenteId: 2, data: '01/12/2026');

      final contesto = await repository.caricaContesto(1);

      expect(contesto.numeroPartecipanti, 1);
    });

    test('esclude partecipanti con protocollo differente', () async {
      await aggiungiPrenotazione(id: 1, discenteId: 1);

      await aggiungiPrenotazione(
        id: 2,
        discenteId: 2,
        protocollo: 'FP-2026-002',
      );

      final contesto = await repository.caricaContesto(1);

      expect(contesto.numeroPartecipanti, 1);
    });

    test('recupera 60 partecipanti senza paginazione', () async {
      for (var i = 1; i <= 60; i++) {
        await aggiungiPrenotazione(id: i, discenteId: i);
      }

      final contesto = await repository.caricaContesto(1);

      expect(contesto.numeroPartecipanti, 60);
    });

    test('rifiuta una prenotazione inesistente', () async {
      await expectLater(repository.caricaContesto(999), throwsStateError);
    });

    test('rifiuta protocollo mancante', () async {
      await aggiungiPrenotazione(id: 1, discenteId: 1, protocollo: '');

      await expectLater(repository.caricaContesto(1), throwsStateError);
    });

    test('rifiuta un gruppo con discente non collegato', () async {
      await aggiungiPrenotazione(id: 1, discenteId: 1);
      await aggiungiPrenotazione(id: 2, discenteId: null);

      await expectLater(repository.caricaContesto(1), throwsStateError);
    });

    test('rifiuta un gruppo con discente inesistente', () async {
      await aggiungiPrenotazione(id: 1, discenteId: 1);
      await aggiungiPrenotazione(id: 2, discenteId: 999);

      await expectLater(repository.caricaContesto(1), throwsStateError);
    });

    test('rifiuta sedi incoerenti nello stesso gruppo', () async {
      await aggiungiPrenotazione(id: 1, discenteId: 1);

      await aggiungiPrenotazione(id: 2, discenteId: 2, sedeId: 2);

      await expectLater(repository.caricaContesto(1), throwsStateError);
    });

    test('rifiuta discente duplicato nello stesso gruppo', () async {
      await aggiungiPrenotazione(id: 1, discenteId: 1);
      await aggiungiPrenotazione(id: 2, discenteId: 1);

      await expectLater(repository.caricaContesto(1), throwsStateError);
    });

    test('consente un gruppo senza sede assegnata', () async {
      await aggiungiPrenotazione(id: 1, discenteId: 1, sedeId: null);

      final contesto = await repository.caricaContesto(1);

      expect(contesto.sedeCorso, isEmpty);
    });

    test('non modifica le tabelle durante il recupero', () async {
      await aggiungiPrenotazione(id: 1, discenteId: 1);

      final prima = await db.query('prenotazioni');

      await db.execute('PRAGMA query_only = ON');

      final contesto = await repository.caricaContesto(1);
      final dopo = await db.query('prenotazioni');

      expect(contesto.numeroPartecipanti, 1);
      expect(dopo, prima);
    });
  });

  group('PREN010 - Integrazione normalizzazione date', () {
    test('raggruppa date italiane e ISO equivalenti', () async {
      await aggiungiPrenotazione(id: 1, discenteId: 1, data: '30/11/2026');

      await aggiungiPrenotazione(id: 2, discenteId: 2, data: '2026-11-30');

      final primo = await repository.caricaContesto(1);
      final secondo = await repository.caricaContesto(2);

      expect(primo.numeroPartecipanti, 2);
      expect(secondo.numeroPartecipanti, 2);

      expect(primo.partecipanti.map((p) => p.discenteId).toSet(), {1, 2});

      expect(primo.dataCorso, '30/11/2026');
      expect(secondo.dataCorso, '30/11/2026');
    });

    test('raggruppa date equivalenti con spazi esterni', () async {
      await aggiungiPrenotazione(id: 1, discenteId: 1, data: '30/11/2026');

      await aggiungiPrenotazione(id: 2, discenteId: 2, data: ' 2026-11-30 ');

      final contesto = await repository.caricaContesto(1);

      expect(contesto.numeroPartecipanti, 2);
      expect(contesto.dataCorso, '30/11/2026');
    });

    test('mantiene distinti giorni differenti in formati diversi', () async {
      await aggiungiPrenotazione(id: 1, discenteId: 1, data: '30/11/2026');

      await aggiungiPrenotazione(id: 2, discenteId: 2, data: '2026-11-30');

      await aggiungiPrenotazione(id: 3, discenteId: 3, data: '2026-12-01');

      final contesto = await repository.caricaContesto(1);

      expect(contesto.partecipanti.map((p) => p.discenteId).toSet(), {1, 2});
    });

    test(
      'rifiuta una data impossibile nella prenotazione selezionata',
      () async {
        await aggiungiPrenotazione(id: 1, discenteId: 1, data: '31/02/2026');

        await expectLater(repository.caricaContesto(1), throwsStateError);
      },
    );

    test(
      'blocca candidati con data non valida nello stesso gruppo base',
      () async {
        await aggiungiPrenotazione(id: 1, discenteId: 1, data: '30/11/2026');

        await aggiungiPrenotazione(id: 2, discenteId: 2, data: '31/02/2026');

        await expectLater(repository.caricaContesto(1), throwsStateError);
      },
    );
  });
}
