// Aba Events da loja: os mesmos ecrãs de eventos, com o filtro "Mine" para os
// torneios organizados pela loja.
import 'package:flutter/material.dart';
import '../../controllers/shared/events_controller.dart';
import '../../widgets/shared/events/events_screen_scaffold.dart';

class StoreEventsScreen extends StatefulWidget {
  const StoreEventsScreen({super.key});

  @override
  State<StoreEventsScreen> createState() => _StoreEventsScreenState();
}

class _StoreEventsScreenState extends State<StoreEventsScreen> {
  final _controller = EventsController(includeCurrentUserFilter: true);

  @override
  void initState() {
    super.initState();
    _controller.loadTournaments();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return EventsScreenScaffold(
      controller: _controller,
      categories: const ['All', 'Mine', 'Public', 'Private'],
      primaryAppBar: false,
    );
  }
}
