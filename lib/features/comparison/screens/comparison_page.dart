import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import '../../../core/widgets/mobile_actions.dart';
import '../../../core/widgets/app_shell.dart';
import '../../../core/widgets/mobile_navigation.dart';
import '../../main/providers/discover_provider.dart';
import '../../main/widgets/login_prompt.dart';
import '../../profiles/screens/profile_page.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/mobile_layouts.dart';
import '../controllers/comparison_controller.dart';
import '../data/comparison_models.dart';
import '../data/comparison_fixtures.dart';
import '../widgets/comparison_table.dart';
import 'comparison_form.dart';
import 'comparison_product_details.dart';

class ComparisonPage extends StatefulWidget {
  const ComparisonPage({
    super.key,
    this.controller,
    this.savedId,
    this.sections = fixtureSections,
    this.onAddProduct,
    this.onDetails,
    this.onBack,
    this.onRequestAuthentication,
  });
  final ComparisonController? controller;
  final int? savedId;
  final List<ComparisonSection> sections;
  final VoidCallback? onAddProduct, onBack;
  final ValueChanged<ComparisonProduct>? onDetails;

  /// Opens the host login destination after the guest confirms the login prompt.
  final VoidCallback? onRequestAuthentication;
  @override
  State<ComparisonPage> createState() => _ComparisonPageState();
}

class _ComparisonPageState extends State<ComparisonPage> {
  ComparisonController? _owned;
  ComparisonController get controller =>
      widget.controller ?? (_owned ??= ComparisonController());
  @override
  void dispose() {
    _owned?.dispose();
    super.dispose();
  }

  void _back() {
    if (widget.onBack case final callback?) {
      callback();
    } else {
      Navigator.maybePop(context);
    }
  }

  bool get _signedIn =>
      context.read<DiscoverProvider?>()?.isLoggedIn ??
      context.read<CookieRequest?>()?.loggedIn ??
      false;

  void _login() {
    if (widget.onRequestAuthentication case final callback?) {
      callback();
    } else if (context.findAncestorWidgetOfExactType<AppShell>() != null) {
      Navigator.of(context).popUntil((route) => route.isFirst);
      AppShell.selectPrimary(context, PrimaryDestination.profile);
    } else {
      Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => const Scaffold(body: ProfilePage())),
      );
    }
  }

  Future<void> _metadata(
    BuildContext dialogContext,
    SavedComparison? old,
  ) async {
    final store = controller;
    if (!_signedIn) {
      await showLoginPrompt(
        dialogContext,
        'Log in to save comparisons.',
        _login,
      );
      return;
    }
    final result = await showDialog<(String, String)>(
      context: dialogContext,
      builder: (_) => ComparisonForm(record: old),
    );
    if (!mounted || result == null || !_signedIn) return;
    if (old == null) {
      store.save(result.$1, result.$2);
    } else {
      store.edit(old.id, result.$1, result.$2);
    }
  }

  Future<void> _remove(ComparisonProduct p) async {
    if (await confirmComparisonRemoval(
          context,
          title: 'Remove product?',
          message: '${p.name}\n\nRemove this product from your comparison?',
          action: 'Remove product',
        ) &&
        mounted) {
      controller.remove(p.id);
    }
  }

  @override
  Widget build(BuildContext context) => Theme(
    data: AppTheme.mobile.copyWith(visualDensity: VisualDensity.standard),
    child: ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final archived = widget.savedId != null;
        final record = archived ? controller.record(widget.savedId!) : null;
        final products = archived
            ? (record?.products ?? [])
            : controller.selected;
        return SpoonFeedSecondaryLayout(
          title: record?.name ?? 'Compare',
          onBack: _back,
          titleAction: SpoonFeedCollectionButton.bookmark(
            selected: archived ? record != null : controller.isSaved,
            label: archived || controller.isSaved
                ? 'Saved comparison'
                : 'Save comparison',
            onPressed: !archived && controller.canCompare && !controller.isSaved
                ? () => _metadata(context, null)
                : null,
          ),
          action: Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: archived
                      ? (record == null
                            ? null
                            : () => _metadata(context, record))
                      : widget.onAddProduct,
                  child: Text(
                    archived
                        ? 'Edit details'
                        : products.length == 3
                        ? 'Discover'
                        : 'Add product',
                  ),
                ),
              ),
              if (archived) ...[
                const SizedBox(width: 8),
                Expanded(
                  child: FilledButton(
                    onPressed: _back,
                    child: const Text('Back to Saved'),
                  ),
                ),
              ],
            ],
          ),
          child: ComparisonTable(
            products: List<ComparisonProduct>.from(products),
            sections: widget.sections,
            notes: record?.notes ?? '',
            onDetails:
                widget.onDetails ??
                (product) => showComparisonProductDetails(
                  context,
                  product,
                  widget.sections,
                  inCompare: controller.contains(product.id),
                  signedIn: () => _signedIn,
                  onLogin: _login,
                  discovery: context.read<DiscoverProvider?>(),
                  onCompare: archived ? null : () => _remove(product),
                ),
            onRemove: archived ? null : _remove,
          ),
        );
      },
    ),
  );
}
