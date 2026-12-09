import 'package:flutter/material.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/mobile_tokens.dart';
import '../../../core/widgets/mobile_actions.dart';
import '../../../core/widgets/mobile_feedback.dart';
import '../../../core/widgets/mobile_layouts.dart';
import '../models/history_item.dart';
import '../services/profile_service.dart';
import '../widgets/spoonfed_widgets.dart';

class ViewingHistoryPage extends StatefulWidget {
  final VoidCallback? onDiscoverProducts;

  const ViewingHistoryPage({super.key, this.onDiscoverProducts});

  @override
  State<ViewingHistoryPage> createState() => _ViewingHistoryPageState();
}

class _ViewingHistoryPageState extends State<ViewingHistoryPage> {
  bool _isLoading = true;
  bool _isRemoving = false;
  bool _isClearing = false;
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

  Future<void> _confirmAndClearHistory() async {
    final confirmed = await showSpoonFeedConfirmDialog(
      context,
      title: 'Clear viewing history?',
      description: 'Remove the products from your viewing history.',
      cancelLabel: 'Cancel',
      confirmLabel: 'Clear history',
      isDanger: true,
    );
    if (!confirmed || !mounted) return;

    setState(() => _isClearing = true);
    try {
      final service = ProfileService(context.read<CookieRequest>());
      await service.clearHistory();
      if (!mounted) return;
      setState(() {
        _items = const [];
        _selectedId = null;
      });
      showSpoonFeedSnackBar(context, 'History cleared successfully.');
    } on ProfileApiException catch (e) {
      if (!mounted) return;
      showSpoonFeedSnackBar(context, e.message, isError: true);
    } catch (_) {
      if (!mounted) return;
      showSpoonFeedSnackBar(context, 'Could not clear history.', isError: true);
    } finally {
      if (mounted) {
        setState(() => _isClearing = false);
      }
    }
  }

  void _handleDiscoverProducts() {
    final callback = widget.onDiscoverProducts;
    Navigator.of(context).pop();
    if (callback != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        callback();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return SpoonFeedProfileTheme(
      child: SpoonFeedSecondaryLayout(
        title: 'Viewing history',
        child: SingleChildScrollView(
          padding: const EdgeInsets.only(bottom: AppSpacing.margin),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (_isLoading)
                const Center(
                  child: Padding(
                    padding: EdgeInsets.symmetric(vertical: 32),
                    child: CircularProgressIndicator(color: AppColors.brand),
                  ),
                )
              else if (_errorMessage != null)
                SpoonFeedDangerNotice(message: _errorMessage!)
              else if (_items.isEmpty) ...[
                const SpoonFeedEmptyState(
                  heading: 'No recently viewed products',
                  description:
                      'Products you open while logged in will appear here.',
                ),
                const SizedBox(height: AppSpacing.gap),
                SizedBox(
                  width: double.infinity,
                  child: MobileAction(
                    'Discover products',
                    _handleDiscoverProducts,
                  ),
                ),
              ] else ...[
                ..._items.map((item) {
                  final isSelected = item.id == _selectedId;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.gap),
                    child: SpoonFeedListItem(
                      title: item.productName,
                      detail: item.subtitle,
                      selected: isSelected && _items.length > 1,
                      onTap: () => setState(() => _selectedId = item.id),
                    ),
                  );
                }),
                SpoonFeedActionRow(
                  secondary: MobileAction(
                    'Remove history item',
                    (_isRemoving || _isClearing) ? null : _removeSelectedItem,
                    style: MobileActionStyle.secondary,
                  ),
                  primary: MobileAction(
                    'Clear history',
                    (_isRemoving || _isClearing)
                        ? null
                        : _confirmAndClearHistory,
                    style: MobileActionStyle.destructive,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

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
    return SpoonFeedProfileTheme(
      child: SpoonFeedSecondaryLayout(
        title: 'Clear viewing history?',
        action: SpoonFeedActionRow(
          secondary: MobileAction(
            'Cancel',
            _isClearing ? null : () => Navigator.of(context).pop(false),
            style: MobileActionStyle.secondary,
          ),
          primary: MobileAction(
            'Clear history',
            _isClearing ? null : _confirmClear,
            style: MobileActionStyle.destructive,
          ),
        ),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text('Remove the products from your viewing history.'),
              if (_errorMessage != null) ...[
                const SizedBox(height: AppSpacing.gap),
                SpoonFeedDangerNotice(message: _errorMessage!),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
