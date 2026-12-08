import 'package:flutter/material.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/spoonfed_theme.dart';
import '../models/history_item.dart';
import '../services/profile_service.dart';
import '../widgets/spoonfed_widgets.dart';

/// MB31 (Viewing history), MB34 (Clear viewing history?), and MB35 (Empty history).
/// Fetches recently viewed products from `/api/auth/history/` and supports
/// deleting individual items or clearing all history.
class ViewingHistoryPage extends StatefulWidget {
  final VoidCallback? onDiscoverProducts;

  const ViewingHistoryPage({
    super.key,
    this.onDiscoverProducts,
  });

  @override
  State<ViewingHistoryPage> createState() => _ViewingHistoryPageState();
}

class _ViewingHistoryPageState extends State<ViewingHistoryPage> {
  bool _isLoading = true;
  bool _isRemoving = false;
  String? _errorMessage;
  List<HistoryItem> _items = const [];
  int? _selectedId;

  @override
  void initState() {
    super.initState();
    _loadHistory();
  }

  Future<void> _loadHistory() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final service = ProfileService(context.read<CookieRequest>());
      final items = await service.fetchHistory();
      if (!mounted) return;
      setState(() {
        _items = items;
        _selectedId = items.isNotEmpty ? items.first.id : null;
      });
    } on ProfileApiException catch (e) {
      if (!mounted) return;
      setState(() => _errorMessage = e.message);
    } catch (_) {
      if (!mounted) return;
      setState(() => _errorMessage = 'Could not load viewing history.');
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _removeSelectedItem() async {
    if (_items.isEmpty) return;
    final targetId = _selectedId ?? _items.first.id;
    final target = _items.firstWhere(
      (item) => item.id == targetId,
      orElse: () => _items.first,
    );

    setState(() => _isRemoving = true);
    try {
      final service = ProfileService(context.read<CookieRequest>());
      await service.removeHistoryItem(target.id);
      if (!mounted) return;
      setState(() {
        _items = _items.where((item) => item.id != target.id).toList();
        _selectedId = _items.isNotEmpty ? _items.first.id : null;
      });
      showSpoonFeedSnackBar(context, 'Item removed from history.');
    } on ProfileApiException catch (e) {
      if (!mounted) return;
      showSpoonFeedSnackBar(context, e.message, isError: true);
    } catch (_) {
      if (!mounted) return;
      showSpoonFeedSnackBar(
        context,
        'Could not remove history item.',
        isError: true,
      );
    } finally {
      if (mounted) {
        setState(() => _isRemoving = false);
      }
    }
  }

  Future<void> _openClearHistoryConfirmation() async {
    final cleared = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => const ClearHistoryPage()),
    );
    if (cleared == true && mounted) {
      setState(() {
        _items = const [];
        _selectedId = null;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return SpoonFeedSubScreenScaffold(
      children: [
        Text('Viewing history', style: SpoonFeedTextStyles.headingSerif),
        const SizedBox(height: SpoonFeedMetrics.spaceLg),
        if (_isLoading)
          const Center(
            child: Padding(
              padding: EdgeInsets.symmetric(vertical: 32),
              child: CircularProgressIndicator(),
            ),
          )
        else if (_errorMessage != null)
          SpoonFeedDangerNotice(message: _errorMessage!)
        else if (_items.isEmpty) ...[
          // MB35 — Empty history state
          Text(
            'No recently viewed products',
            style: SpoonFeedTextStyles.headingH3,
          ),
          const SizedBox(height: SpoonFeedMetrics.spaceLg),
          Text(
            'Products you open while logged in will appear here.',
            style: SpoonFeedTextStyles.body,
          ),
          const SizedBox(height: SpoonFeedMetrics.spaceLg),
          SpoonFeedButton(
            label: 'Discover products',
            variant: SpoonFeedButtonVariant.primary,
            onPressed: () {
              Navigator.of(context).pop();
              widget.onDiscoverProducts?.call();
            },
          ),
        ] else ...[
          // MB31 — History items list + Remove / Clear actions
          ..._items.map((item) {
            final isSelected = item.id == _selectedId;
            return Padding(
              padding: const EdgeInsets.only(bottom: SpoonFeedMetrics.spaceLg),
              child: Container(
                decoration: BoxDecoration(
                  borderRadius:
                      BorderRadius.circular(SpoonFeedMetrics.radiusMd),
                  border: isSelected && _items.length > 1
                      ? Border.all(
                          color: SpoonFeedColors.borderBrand,
                          width: 1.5,
                        )
                      : null,
                ),
                child: SpoonFeedListItem(
                  title: item.productName,
                  detail: item.subtitle,
                  onTap: () => setState(() => _selectedId = item.id),
                ),
              ),
            );
          }),
          SpoonFeedButton(
            label: 'Remove history item',
            variant: SpoonFeedButtonVariant.secondary,
            isLoading: _isRemoving,
            onPressed: _removeSelectedItem,
          ),
          const SizedBox(height: SpoonFeedMetrics.spaceLg),
          SpoonFeedButton(
            label: 'Clear history',
            variant: SpoonFeedButtonVariant.danger,
            onPressed: _openClearHistoryConfirmation,
          ),
        ],
      ],
    );
  }
}

/// MB34 — Clear viewing history confirmation screen (`/profiles/history/clear/`).
class ClearHistoryPage extends StatefulWidget {
  const ClearHistoryPage({super.key});

  @override
  State<ClearHistoryPage> createState() => _ClearHistoryPageState();
}

class _ClearHistoryPageState extends State<ClearHistoryPage> {
  bool _isClearing = false;
  String? _errorMessage;

  Future<void> _confirmClear() async {
    setState(() {
      _isClearing = true;
      _errorMessage = null;
    });

    try {
      final service = ProfileService(context.read<CookieRequest>());
      await service.clearHistory();
      if (!mounted) return;
      showSpoonFeedSnackBar(context, 'History cleared successfully.');
      Navigator.of(context).pop(true);
    } on ProfileApiException catch (e) {
      if (!mounted) return;
      setState(() => _errorMessage = e.message);
    } catch (_) {
      if (!mounted) return;
      setState(() => _errorMessage = 'Could not clear history.');
    } finally {
      if (mounted) {
        setState(() => _isClearing = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return SpoonFeedSubScreenScaffold(
      children: [
        Text('Clear viewing history?', style: SpoonFeedTextStyles.headingSerif),
        const SizedBox(height: SpoonFeedMetrics.spaceLg),
        Text(
          'Remove the products from your viewing history.',
          style: SpoonFeedTextStyles.body,
        ),
        const SizedBox(height: SpoonFeedMetrics.spaceLg),
        if (_errorMessage != null) ...[
          SpoonFeedDangerNotice(message: _errorMessage!),
          const SizedBox(height: SpoonFeedMetrics.spaceLg),
        ],
        SpoonFeedButton(
          label: 'Clear history',
          variant: SpoonFeedButtonVariant.danger,
          isLoading: _isClearing,
          onPressed: _confirmClear,
        ),
        const SizedBox(height: SpoonFeedMetrics.spaceLg),
        SpoonFeedButton(
          label: 'Cancel',
          variant: SpoonFeedButtonVariant.secondary,
          onPressed: () => Navigator.of(context).pop(false),
        ),
      ],
    );
  }
}
