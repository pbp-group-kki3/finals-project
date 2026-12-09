import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import '../../../core/widgets/mobile_actions.dart';
import '../../../core/widgets/app_shell.dart';
import '../../../core/widgets/mobile_navigation.dart';
import '../../main/providers/discover_provider.dart';
import '../../main/widgets/login_prompt.dart';
import '../../profiles/screens/profile_page.dart';
import '../../profiles/widgets/spoonfed_widgets.dart'
    show showSpoonFeedSnackBar;
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/mobile_tokens.dart';
import '../../../core/widgets/mobile_layouts.dart';
import '../controllers/comparison_controller.dart';
import '../services/comparison_models.dart';
import '../services/comparison_api.dart';
import '../services/discovery_comparison_product.dart';
import '../widgets/comparison_load.dart';
import '../widgets/comparison_scope.dart';
import '../widgets/comparison_table.dart';
import 'comparison_form.dart';
import 'comparison_product_details.dart';

/// Shows the active selection, or reopens a saved lineup when [savedId] is set.
class ComparisonPage extends StatefulWidget {
  const ComparisonPage({
    super.key,
    this.controller,
    this.savedId,
    this.sections,
    this.onAddProduct,
    this.onDetails,
    this.onBack,
    this.onRequestAuthentication,
  });
  final ComparisonController? controller;
  final int? savedId;
  final List<ComparisonSection>? sections;
  final VoidCallback? onAddProduct, onBack;
  final ValueChanged<ComparisonProduct>? onDetails;

  /// Opens the host login destination after the guest confirms the login prompt.
  final VoidCallback? onRequestAuthentication;
  @override
  State<ComparisonPage> createState() => _ComparisonPageState();
}

class _ComparisonPageState extends State<ComparisonPage> {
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
    ComparisonController store,
    SavedComparison? old,
  ) async {
    store.syncSession();
    if (!_signedIn || !store.signedIn) {
      await showLoginPrompt(
        dialogContext,
        'Log in to save comparisons.',
        _login,
      );
      return;
    }
    final session = store.sessionVersion;
    final lineup = store.selected.map((p) => p.id).join(',');
    await showComparisonSessionDialog(
      dialogContext,
      store,
      ComparisonForm(
        record: old,
        submit: (name, notes) async {
          store.syncSession();
          if (!mounted || !_signedIn || session != store.sessionVersion) {
            throw const ComparisonFailure(
              'Your session changed. Reopen this form.',
            );
          }
          if (old == null) {
            if (lineup != store.selected.map((p) => p.id).join(',') ||
                await store.save(name, notes) == null) {
              throw const ComparisonFailure(
                'Your selection changed. Reopen this form.',
              );
            }
            if (mounted && session == store.sessionVersion) {
              showSpoonFeedSnackBar(
                context,
                store.isSaved
                    ? 'Comparison saved.'
                    : 'Previous selection saved.',
              );
            }
          } else {
            await store.edit(old.id, name, notes);
          }
        },
      ),
    );
  }

  Future<void> _remove(
    ComparisonController controller,
    ComparisonProduct p,
  ) async {
    if (await confirmComparisonRemoval(
          context,
          title: 'Remove product?',
          message: '${p.name}\n\nRemove this product from your comparison?',
          action: 'Remove product',
        ) &&
        mounted &&
        controller.contains(p.id)) {
      controller.remove(p.id);
      showSpoonFeedSnackBar(context, 'Product removed from comparison.');
    }
  }

  @override
  Widget build(BuildContext context) => ComparisonScope(
    controller: widget.controller,
    builder: (context, store) => Theme(
      data: AppTheme.mobile.copyWith(visualDensity: VisualDensity.standard),
      child: ListenableBuilder(
        listenable: store,
        builder: (context, _) {
          final id = widget.savedId;
          if (id != null) {
            return ComparisonLoad<SavedComparisonDetail>(
              key: ValueKey((store, id, store.sessionVersion, _retry)),
              frame: _frame,
              load: () => store.loadDetail(id),
              builder: (detail) => _screen(
                context,
                store,
                detail.result,
                store.record(id) ?? detail.record,
              ),
            );
          }
          if (!store.canCompare) {
            return _screen(context, store, store.remainingProduct, null);
          }
          return ComparisonLoad<ComparisonResult>(
            key: ValueKey((
              store,
              store.selected.map((p) => p.id).join(','),
              _retry,
            )),
            frame: _frame,
            load: store.preview,
            builder: (result) => _screen(context, store, result, null),
          );
        },
      ),
    ),
  );

  Widget _frame(Widget body) =>
      SpoonFeedSecondaryLayout(title: 'Compare', onBack: _back, child: body);
  Widget _screen(
    BuildContext context,
    ComparisonController store,
    ComparisonResult result,
    SavedComparison? record,
  ) {
    final archived = record != null;
    final source = {for (final p in store.selected) p.id: p};
    final available = {for (final p in result.products) p.id: p};
    final lineup = archived ? record.products : store.selected;
    final products = [
      for (final p in lineup)
        if (available.containsKey(p.id))
          available[p.id]!
        else if (result.unavailable.contains(p.id))
          p,
    ];
    final sections = widget.sections ?? result.sections;
    return SpoonFeedSecondaryLayout(
      title: record?.name ?? 'Compare',
      onBack: _back,
      titleAction: archived
          ? null
          : SpoonFeedCollectionButton.bookmark(
              selected: store.isSaved,
              label: store.isSaved ? 'Saved comparison' : 'Save comparison',
              onPressed:
                  store.canCompare &&
                      !store.isSaved &&
                      result.unavailable.isEmpty
                  ? () => _metadata(context, store, null)
                  : null,
            ),
      action: archived || lineup.length >= ComparisonController.limit
          ? null
          : OutlinedButton(
              onPressed: widget.onAddProduct,
              child: const Text('Add product'),
            ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (result.unavailable.isNotEmpty)
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Product data unavailable: ${result.unavailable.join(', ')}',
                  ),
                ),
                TextButton(
                  onPressed: () => setState(() => _retry++),
                  child: const Text('Try again'),
                ),
              ],
            ),
          Expanded(
            child: ComparisonTable(
              products: products,
              sections: sections,
              notes: record?.notes ?? '',
              onDetails:
                  widget.onDetails ??
                  (product) => showComparisonProductDetails(
                    context,
                    !archived &&
                            source[product.id] is DiscoveryComparisonProduct
                        ? source[product.id]!
                        : product,
                    sections,
                    inCompare: store.contains(product.id),
                    signedIn: () => _signedIn,
                    onLogin: _login,
                    discovery: context.read<DiscoverProvider?>(),
                    onCompare: archived ? null : () => _remove(store, product),
                  ),
              onRemove: archived ? null : (p) => _remove(store, p),
            ),
          ),
          if (archived)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.margin),
              child: OutlinedButton(
                onPressed: () => _metadata(context, store, record),
                child: const Text('Edit details'),
              ),
            ),
        ],
      ),
    );
  }

  int _retry = 0;
}
