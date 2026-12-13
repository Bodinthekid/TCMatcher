import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import '../../controllers/player/match_controller.dart';
import '../../theme/app_colors.dart';

/// Lê o QR de uma partida com a câmara e entra nela.
/// Devolve uma mensagem de sucesso (para mostrar no ecrã anterior), ou null.
class QrScanScreen extends StatefulWidget {
  const QrScanScreen({super.key});

  @override
  State<QrScanScreen> createState() => _QrScanScreenState();
}

class _QrScanScreenState extends State<QrScanScreen> {
  static const String _prefix = 'tcmatcher:join:';

  final MobileScannerController _scanner = MobileScannerController(
    detectionSpeed: DetectionSpeed.noDuplicates,
  );
  bool _busy = false;
  String? _message;

  @override
  void dispose() {
    _scanner.dispose();
    super.dispose();
  }

  Future<void> _onDetect(BarcodeCapture capture) async {
    if (_busy) return;
    final value = capture.barcodes
        .map((b) => b.rawValue)
        .whereType<String>()
        .firstOrNull;
    if (value == null) return;

    if (!value.startsWith(_prefix)) {
      setState(() => _message = 'This QR is not a TCMatcher match.');
      return;
    }

    setState(() {
      _busy = true;
      _message = 'Joining the match…';
    });
    final result = await MatchController.instance.joinByQr(value);
    if (!mounted) return;

    if (result.error != null) {
      setState(() {
        _busy = false;
        _message = result.error;
      });
      return;
    }
    Navigator.of(context).pop(
      result.started ? 'Match started. Good luck!' : 'You joined the table. Waiting for the host to start.',
    );
  }

  @override
  Widget build(BuildContext context) {
    final boxSize = (MediaQuery.of(context).size.width * 0.7).clamp(200.0, 340.0);

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: const Text('Scan match QR'),
        actions: [
          IconButton(
            tooltip: 'Flash',
            onPressed: () => _scanner.toggleTorch(),
            icon: const Icon(Icons.flash_on_rounded),
          ),
        ],
      ),
      body: Stack(
        fit: StackFit.expand,
        children: [
          MobileScanner(controller: _scanner, onDetect: _onDetect),
          // Moldura para orientar o utilizador
          Center(
            child: Container(
              width: boxSize,
              height: boxSize,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: AppColors.accentCyan, width: 3),
              ),
            ),
          ),
          Positioned(
            left: 20,
            right: 20,
            bottom: 32,
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.7),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                children: [
                  if (_busy) ...[
                    const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                    ),
                    const SizedBox(width: 10),
                  ],
                  Expanded(
                    child: Text(
                      _message ?? 'Point the camera at the QR on your opponent\'s phone.',
                      textAlign: _busy ? TextAlign.start : TextAlign.center,
                      style: const TextStyle(color: Colors.white, fontSize: 13.5),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
