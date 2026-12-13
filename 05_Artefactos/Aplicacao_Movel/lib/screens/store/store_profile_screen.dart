// Perfil da loja (o próprio ou de outra loja): cabeçalho, torneios, avaliações e
// informações. Os dados vêm do StoreProfileController (GET /api/stores/...).
import 'package:flutter/material.dart';
import '../../controllers/store/store_profile_controller.dart';
import '../../models/store/store_profile_data.dart';
import '../../theme/app_colors.dart';
import '../../widgets/store/profile/store_menu_drawer.dart';
import '../../widgets/store/profile/store_profile_content_tabs.dart';
import '../../widgets/store/profile/rate_store_sheet.dart';
import '../../widgets/store/profile/store_profile_header_card.dart';

class StoreProfileScreen extends StatefulWidget {
  final StoreProfileData? storeData;
  final bool showBackButton;

  const StoreProfileScreen({super.key, this.storeData, this.showBackButton = false});

  @override
  State<StoreProfileScreen> createState() => _StoreProfileScreenState();
}

class _StoreProfileScreenState extends State<StoreProfileScreen> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  late final _controller = StoreProfileController(
    initialData: widget.storeData,
    storeUserId: widget.showBackButton ? widget.storeData?.userId : null,
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _rateStore() async {
    final store = _controller.store;
    final mine = store.myRating;
    final result = await showRateStoreSheet(
      context: context,
      storeName: store.name,
      initialStars: mine?.stars ?? 5,
      initialComment: mine?.comment ?? '',
    );
    if (result == null || !mounted) return;
    final res = await _controller.rate(result.stars, result.comment);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(res.message)));
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _controller,
      builder: (_, _) => Scaffold(
        key: _scaffoldKey,
        backgroundColor: AppColors.background,
        endDrawer: widget.showBackButton
            ? null
            : StoreMenuDrawer(storeName: _controller.store.name, avatarUrl: _controller.store.avatarUrl),
        body: SafeArea(
          top: widget.showBackButton,
          child: RefreshIndicator(
            onRefresh: _controller.load,
            color: AppColors.accentCyan,
            backgroundColor: AppColors.surface,
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  StoreProfileHeaderCard(
                    storeData: _controller.store,
                    isEditable: !widget.showBackButton,
                    showBackButton: widget.showBackButton,
                    onMenuTap: () => _scaffoldKey.currentState?.openEndDrawer(),
                    onStoreEdited: _controller.apply,
                  ),
                  const SizedBox(height: 20),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: StoreProfileContentTabs(
                      storeData: _controller.store,
                      onRate: _controller.isOwnStore ? null : _rateStore,
                    ),
                  ),
                  const SizedBox(height: 24),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
