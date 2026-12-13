// Folha com as conexões do jogador e os pedidos pendentes.
import 'package:flutter/material.dart';
import '../../../controllers/player/connection_controller.dart';
import '../../../models/player/connection_models.dart';
import '../../../theme/app_colors.dart';
import 'connection_tile.dart';

void showConnectionsListSheet({
  required BuildContext context,
  required String title,
  required List<ConnectedPlayerItem> connections,
  List<PendingConnectionRequestItem> pendingRequests = const [],
  ConnectionController? controller,
  bool showPendingSection = false,
}) {
  showModalBottomSheet(
    context: context,
    backgroundColor: AppColors.surface,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
    ),
    builder: (_) => StatefulBuilder(
      builder: (sheetCtx, setSheetState) {
        final activeConns = controller?.connections ?? connections;
        final activePending = controller?.pendingRequests ?? pendingRequests;
        final isSubmitting = controller?.isSubmitting ?? false;

        Future<void> respond(int id, bool accept) async {
          if (controller == null || isSubmitting) return;
          final ok = await controller.respondToRequest(id, accept: accept);
          if (!sheetCtx.mounted) return;
          setSheetState(() {});
          if (!ok && controller.errorMessage != null) {
            ScaffoldMessenger.of(sheetCtx).showSnackBar(
              SnackBar(content: Text(controller.errorMessage!)),
            );
          }
        }

        return DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.62,
          minChildSize: 0.35,
          maxChildSize: 0.88,
          builder: (_, scrollCtrl) => Column(
            children: [
              const SizedBox(height: 10),
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.white24,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 10),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      '${activeConns.length}',
                      style: const TextStyle(
                        color: AppColors.accentCyan,
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              const Divider(color: Colors.white12, height: 1),
              Expanded(
                child: ListView(
                  controller: scrollCtrl,
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  children: [
                    if (showPendingSection && activePending.isNotEmpty) ...[
                      Padding(
                        padding: const EdgeInsets.fromLTRB(20, 6, 20, 6),
                        child: Text(
                          'Pending Requests (${activePending.length})',
                          style: const TextStyle(
                            color: AppColors.accentCyan,
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      ...activePending.map(
                        (req) => PendingRequestTile(
                          request: req,
                          onAccept: (controller == null || isSubmitting)
                              ? null
                              : () => respond(req.connectionId, true),
                          onDecline: (controller == null || isSubmitting)
                              ? null
                              : () => respond(req.connectionId, false),
                        ),
                      ),
                      const Divider(color: Colors.white12, height: 16),
                    ],
                    if (activeConns.isEmpty)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 40),
                        child: Center(
                          child: Text(
                            'No connections yet.',
                            style: TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 14,
                            ),
                          ),
                        ),
                      )
                    else
                      ...activeConns.expand(
                        (p) => [
                          ConnectedPlayerTile(player: p),
                          const Divider(color: Colors.white10, height: 1),
                        ],
                      ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    ),
  );
}