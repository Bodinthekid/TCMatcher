// Aba Events do jogador: lista de torneios com pesquisa e filtros (EventsScreenScaffold).
import 'package:flutter/material.dart';
import '../../controllers/shared/events_controller.dart';
import '../../widgets/shared/events/events_screen_scaffold.dart';

class EventsScreen extends StatefulWidget {
  const EventsScreen({super.key});

  @override
  State<EventsScreen> createState() => _EventsScreenState();
}

class _EventsScreenState extends State<EventsScreen> {
  final _controller = EventsController();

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
      categories: const ['All', 'Public', 'Private'],
    );
  }
}
