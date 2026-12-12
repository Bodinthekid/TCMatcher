import 'package:flutter/material.dart';
import '../../../theme/app_colors.dart';
import '../../../utils/community/dm_search_helper.dart';
import 'community_search_pill.dart';
import 'dm_new_contact_tile.dart';

/// Abre a folha "New message" com todas as conexões aceites do jogador,
/// com pesquisa por nome/username. Ao tocar num contacto, fecha a folha
/// e chama [onSelect].
Future<void> showDmConnectionsSheet({
  required BuildContext context,
  required List<Map<String, dynamic>> contacts,
  required ValueChanged<Map<String, dynamic>> onSelect,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
    ),
    builder: (sheetContext) => DmConnectionsSheet(
      contacts: contacts,
      onSelect: (contact) {
        Navigator.of(sheetContext).pop();
        onSelect(contact);
      },
    ),
  );
}

class DmConnectionsSheet extends StatefulWidget {
  final List<Map<String, dynamic>> contacts;
  final ValueChanged<Map<String, dynamic>> onSelect;

  const DmConnectionsSheet({
    super.key,
    required this.contacts,
    required this.onSelect,
  });

  @override
  State<DmConnectionsSheet> createState() => _DmConnectionsSheetState();
}

class _DmConnectionsSheetState extends State<DmConnectionsSheet> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final query = _searchController.text;
    final filtered = widget.contacts
        .where((c) => DmSearchHelper.contactMatches(c, query))
        .toList();
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    final String emptyText = widget.contacts.isEmpty
        ? 'You have no connections yet.\nConnect with players to start a chat.'
        : 'No connections match your search';

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: SizedBox(
        height: MediaQuery.of(context).size.height * 0.75,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                margin: const EdgeInsets.only(top: 10),
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.cardBorder,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 8, 0),
              child: Row(
                children: [
                  const Expanded(
                    child: Text(
                      'New message',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded,
                        color: AppColors.textSecondary),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
              child: CommunitySearchPill(
                controller: _searchController,
                hintText: 'Search your connections',
                onChanged: (_) => setState(() {}),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 2, 16, 6),
              child: Text(
                'CONNECTIONS · ${filtered.length}',
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.6,
                ),
              ),
            ),
            const Divider(color: AppColors.cardBorder, height: 1),
            Expanded(
              child: filtered.isEmpty
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Text(
                          emptyText,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      itemCount: filtered.length,
                      itemBuilder: (_, i) => DmNewContactTile(
                        contact: filtered[i],
                        onTap: () => widget.onSelect(filtered[i]),
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
