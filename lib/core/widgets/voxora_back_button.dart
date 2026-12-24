import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/config/app_constants.dart';

/// App bar back button that returns to Overview when there is no history,
/// such as when a page is opened directly from a URL.
class VoxoraBackButton extends StatelessWidget {
  const VoxoraBackButton({super.key});

  Future<void> _goBack(BuildContext context) async {
    final router = GoRouter.maybeOf(context);
    // Resolves to true when the page popped or chose to intercept the pop.
    final handled = await Navigator.of(context).maybePop();
    if (!handled) router?.go(AppRoutes.home);
  }

  @override
  Widget build(BuildContext context) {
    return IconButton(
      onPressed: () => _goBack(context),
      icon: const Icon(LucideIcons.arrowLeft, size: 20),
      tooltip: 'Back',
    );
  }
}
