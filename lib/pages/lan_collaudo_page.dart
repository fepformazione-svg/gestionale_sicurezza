import 'dart:async';

import 'package:flutter/material.dart';

import '../services/lan_client_runtime.dart';
import 'prenotazioni_lan_page.dart';

/// Schermata temporanea di collaudo LAN.
/// Non utilizza database, autenticazione o backup locali.
class LanCollaudoPage extends StatefulWidget {
  const LanCollaudoPage({super.key, required this.lanRuntime});

  final LanClientRuntime lanRuntime;

  @override
  State<LanCollaudoPage> createState() => _LanCollaudoPageState();
}

class _LanCollaudoPageState extends State<LanCollaudoPage> {
  bool _prenotazioniAperte = false;

  @override
  void dispose() {
    unawaited(widget.lanRuntime.close());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: _prenotazioniAperte
            ? IconButton(
                tooltip: 'Torna al collaudo LAN',
                onPressed: () {
                  setState(() => _prenotazioniAperte = false);
                },
                icon: const Icon(Icons.arrow_back),
              )
            : null,
        title: const Text('Collaudo LAN - sola lettura'),
      ),
      body: _prenotazioniAperte
          ? PrenotazioniLanPage(
              prenotazioniProvider: widget.lanRuntime.prenotazioniProvider,
            )
          : Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.security, size: 64),
                    const SizedBox(height: 20),
                    const Text(
                      'Gestionale Sicurezza - Connessione LAN',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Modalita di collaudo HTTPS isolata.',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Consultazione LAN esclusivamente in sola lettura.',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 24),
                    ElevatedButton(
                      onPressed: widget.lanRuntime.prenotazioniProvider == null
                          ? null
                          : () {
                              setState(() => _prenotazioniAperte = true);
                            },
                      child: const Text('Apri Prenotazioni LAN'),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}
