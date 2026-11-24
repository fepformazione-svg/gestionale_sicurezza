import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:open_file/open_file.dart';

import '../dialogs/dichiarazione_prenotazione_dialog.dart';
import '../services/dichiarazione_prenotazione_context.dart';
import '../services/dichiarazione_prenotazione_docx_service.dart';
import '../services/dichiarazione_prenotazione_salvataggio_service.dart';

typedef CaricaDichiarazionePrenotazione =
    Future<DichiarazionePrenotazioneContext> Function(int id);

typedef SalvaDichiarazionePrenotazione =
    Future<File> Function(
      String cartella,
      DichiarazionePrenotazioneContext contesto,
      DichiarazionePrenotazioneOpzioni opzioni,
    );

class DichiarazionePrenotazioneButton extends StatefulWidget {
  final Set<int> selezionati;

  final CaricaDichiarazionePrenotazione caricaContesto;

  final Future<String?> Function()? scegliCartella;

  final SalvaDichiarazionePrenotazione? salvaDocumento;

  final Future<void> Function(String percorso)? apriDocumento;

  const DichiarazionePrenotazioneButton({
    super.key,
    required this.selezionati,
    required this.caricaContesto,
    this.scegliCartella,
    this.salvaDocumento,
    this.apriDocumento,
  });

  @override
  State<DichiarazionePrenotazioneButton> createState() =>
      _DichiarazionePrenotazioneButtonState();
}

class _DichiarazionePrenotazioneButtonState
    extends State<DichiarazionePrenotazioneButton> {
  bool _occupato = false;

  bool get _abilitato => !_occupato && widget.selezionati.length == 1;

  void _messaggio(String testo) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(testo)));
  }

  bool _selezioneValida(int id) {
    return widget.selezionati.length == 1 && widget.selezionati.contains(id);
  }

  static Future<String?> _scegliCartella() {
    return FilePicker.getDirectoryPath();
  }

  static Future<File> _salvaDocumento(
    String cartella,
    DichiarazionePrenotazioneContext contesto,
    DichiarazionePrenotazioneOpzioni opzioni,
  ) async {
    final modello = await rootBundle.load(
      'assets/modelli/dichiarazione_prenotazione_corso.docx',
    );

    return DichiarazionePrenotazioneSalvataggioService().salva(
      cartella: cartella,
      modelloBytes: modello.buffer.asUint8List(
        modello.offsetInBytes,
        modello.lengthInBytes,
      ),
      contesto: contesto,
      orarioCorso: opzioni.orarioCorso,
      luogoEmissione: opzioni.luogoEmissione,
      dataEmissione: DateTime.now(),
    );
  }

  static Future<void> _apriDocumento(String percorso) async {
    final risultato = await OpenFile.open(percorso);

    if (risultato.type != ResultType.done) {
      throw StateError('Impossibile aprire il documento Word.');
    }
  }

  Future<void> _esegui() async {
    if (!_abilitato) return;

    final id = widget.selezionati.single;

    setState(() {
      _occupato = true;
    });

    try {
      final contesto = await widget.caricaContesto(id);

      if (!mounted) return;

      if (!_selezioneValida(id)) {
        _messaggio('Selezione modificata. Ripetere la richiesta.');
        return;
      }

      final opzioni = await showDialog<DichiarazionePrenotazioneOpzioni>(
        context: context,
        builder: (_) => DichiarazionePrenotazioneDialog(contesto: contesto),
      );

      if (!mounted || opzioni == null) return;

      if (contesto.numeroPartecipanti >
          DichiarazionePrenotazioneDocxService.maxPartecipanti) {
        _messaggio('Limite massimo di 25 partecipanti superato.');
        return;
      }

      if (!_selezioneValida(id)) {
        _messaggio('Selezione modificata. Ripetere la richiesta.');
        return;
      }

      final cartella = await (widget.scegliCartella ?? _scegliCartella)();

      if (!mounted || cartella == null) return;

      if (!_selezioneValida(id)) {
        _messaggio('Selezione modificata. Ripetere la richiesta.');
        return;
      }

      final file = await (widget.salvaDocumento ?? _salvaDocumento)(
        cartella,
        contesto,
        opzioni,
      );

      if (!mounted) return;

      final messenger = ScaffoldMessenger.of(context);
      final apri = widget.apriDocumento ?? _apriDocumento;

      messenger.showSnackBar(
        SnackBar(
          content: const Text('Documento Word creato correttamente.'),
          duration: const Duration(seconds: 12),
          action: SnackBarAction(
            label: 'Apri Word',
            onPressed: () async {
              try {
                await apri(file.path);
              } catch (_) {
                if (!messenger.mounted) return;

                messenger.showSnackBar(
                  const SnackBar(
                    content: Text(
                      'Documento salvato, ma apertura non riuscita.',
                    ),
                  ),
                );
              }
            },
          ),
        ),
      );
    } on ArgumentError catch (errore) {
      _messaggio('Dichiarazione non generata: ${errore.message}');
    } on StateError catch (errore) {
      _messaggio('Dichiarazione non generata: ${errore.message}');
    } on FileSystemException {
      _messaggio(
        'Salvataggio non riuscito. '
        'Verificare la cartella e i permessi di scrittura.',
      );
    } catch (_) {
      _messaggio('Impossibile generare la dichiarazione di prenotazione.');
    } finally {
      if (mounted) {
        setState(() {
          _occupato = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final messaggio = _occupato
        ? 'Generazione in corso'
        : widget.selezionati.length == 1
        ? 'Genera la dichiarazione per il gruppo completo'
        : 'Seleziona una sola prenotazione di riferimento';

    return Tooltip(
      message: messaggio,
      child: ElevatedButton.icon(
        key: const Key('pren010_genera_dichiarazione'),
        onPressed: _abilitato ? _esegui : null,
        icon: _occupato
            ? const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : const Icon(Icons.description_outlined, size: 18),
        label: Text(
          _occupato
              ? 'Generazione in corso...'
              : 'Genera dichiarazione di prenotazione',
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFF185ABD),
          foregroundColor: Colors.white,
          disabledBackgroundColor: const Color(0xFFE2E8F0),
          disabledForegroundColor: const Color(0xFF94A3B8),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          elevation: 0,
        ),
      ),
    );
  }
}
