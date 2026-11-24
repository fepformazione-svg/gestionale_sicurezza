import 'package:flutter/material.dart';

import '../services/dichiarazione_prenotazione_context.dart';
import '../services/dichiarazione_prenotazione_docx_service.dart';

class DichiarazionePrenotazioneOpzioni {
  final String orarioCorso;
  final String luogoEmissione;

  const DichiarazionePrenotazioneOpzioni({
    required this.orarioCorso,
    required this.luogoEmissione,
  });
}

class DichiarazionePrenotazioneDialog extends StatefulWidget {
  final DichiarazionePrenotazioneContext contesto;

  const DichiarazionePrenotazioneDialog({super.key, required this.contesto});

  @override
  State<DichiarazionePrenotazioneDialog> createState() =>
      _DichiarazionePrenotazioneDialogState();
}

class _DichiarazionePrenotazioneDialogState
    extends State<DichiarazionePrenotazioneDialog> {
  final _formKey = GlobalKey<FormState>();

  final _orarioController = TextEditingController();

  final _luogoController = TextEditingController(text: 'Roma');

  @override
  void dispose() {
    _orarioController.dispose();
    _luogoController.dispose();
    super.dispose();
  }

  bool get _limiteSuperato =>
      widget.contesto.numeroPartecipanti >
      DichiarazionePrenotazioneDocxService.maxPartecipanti;

  void _conferma() {
    if (_limiteSuperato) return;

    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    Navigator.of(context).pop(
      DichiarazionePrenotazioneOpzioni(
        orarioCorso: _orarioController.text.trim(),
        luogoEmissione: _luogoController.text.trim(),
      ),
    );
  }

  Widget _dato(String etichetta, String valore) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(etichetta, style: Theme.of(context).textTheme.labelMedium),
          const SizedBox(height: 3),
          SelectableText(
            valore.trim().isEmpty ? 'Da definire' : valore,
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final dati = widget.contesto;

    const massimo = DichiarazionePrenotazioneDocxService.maxPartecipanti;

    final colori = Theme.of(context).colorScheme;

    return AlertDialog(
      scrollable: true,
      title: const Text('Genera dichiarazione di prenotazione'),
      content: SizedBox(
        width: 620,
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'DATI DEL CORSO',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),

              _dato('Protocollo', dati.protocollo),
              _dato('Corso', dati.titoloCorso),
              _dato('Data corso', dati.dataCorso),
              _dato('Impresa', dati.impresa),
              _dato('Sede', dati.sedeCorso),

              const Divider(),

              Text(
                'Partecipanti: ${dati.numeroPartecipanti} / $massimo',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),

              const SizedBox(height: 12),

              if (_limiteSuperato)
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: colori.errorContainer,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    'Limite massimo di $massimo partecipanti superato. '
                    'La generazione non \u00e8 consentita. '
                    'Nessun nominativo verr\u00e0 escluso automaticamente.',
                    style: TextStyle(color: colori.onErrorContainer),
                  ),
                )
              else
                Container(
                  decoration: BoxDecoration(
                    border: Border.all(color: colori.outlineVariant),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (var i = 0; i < dati.partecipanti.length; i++)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 6),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              SizedBox(
                                width: 32,
                                child: Text((i + 1).toString().padLeft(2, '0')),
                              ),
                              Expanded(
                                child: SelectableText(
                                  dati.partecipanti[i].nomeCognome,
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),

              const SizedBox(height: 20),

              TextFormField(
                key: const Key('pren010_orario'),
                controller: _orarioController,
                decoration: const InputDecoration(
                  labelText: 'Orario corso (facoltativo)',
                  hintText: '09:00 - 18:00',
                  border: OutlineInputBorder(),
                ),
              ),

              const SizedBox(height: 14),

              TextFormField(
                key: const Key('pren010_luogo'),
                controller: _luogoController,
                decoration: const InputDecoration(
                  labelText: 'Luogo di emissione',
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  if ((value ?? '').trim().isEmpty) {
                    return 'Inserire il luogo di emissione';
                  }

                  return null;
                },
              ),

              const SizedBox(height: 14),

              const Text(
                'La data di emissione verr\u00e0 inserita '
                'automaticamente al momento della generazione.',
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          key: const Key('pren010_annulla'),
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Annulla'),
        ),
        FilledButton.icon(
          key: const Key('pren010_continua'),
          onPressed: _limiteSuperato ? null : _conferma,
          icon: const Icon(Icons.folder_open),
          label: const Text('Continua al salvataggio'),
        ),
      ],
    );
  }
}
