import 'package:flutter/material.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/spoonfed_theme.dart';
import '../models/saved_item.dart';
import '../services/profile_service.dart';
import '../widgets/spoonfed_widgets.dart';

/// MB27 — Saved collection screen (`/profiles/saved/`).
/// Fetches favorites, comparisons, saved meals, and saved articles from
/// Django's `/api/auth/saved/?category=...` endpoint and supports filtering (MB65)
/// as well as viewing/removing saved items.
class SavedCollectionPage extends StatefulWidget {
  const SavedCollectionPage({super.key});

  @override
  State<SavedCollectionPage> createState() => _SavedCollectionPageState();
}

class _SavedCollectionPageState extends State<SavedCollectionPage> {
  String _selectedCategory = 'all';
  bool _isLoading = true;
  String? _errorMessage;
  List<SavedItem> _items = const [];

  @override
  void initState() {
    super.initState();
    _loadSavedItems();
  }

  Future<void> _loadSavedItems() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final service = ProfileService(context.read<CookieRequest>());
      final items = await service.fetchSavedItems(category: _selectedCategory);
      if (!mounted) return;
      setState(() => _items = items);
    } on ProfileApiException catch (e) {
      if (!mounted) return;
      setState(() => _errorMessage = e.message);
    } catch (_) {
      if (!mounted) return;
      setState(
        () => _errorMessage = 'Could not load your saved collection.',
      );
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  /// Opens the MB65 category filter modal (`All · Products · Comparisons · Articles · Meals`).
  Future<void> _openFilterSheet() async {
    final chosen = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: SpoonFeedColors.bgSurface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(SpoonFeedMetrics.radiusLg),
        ),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(SpoonFeedMetrics.spaceXl),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('Filter saved items', style: SpoonFeedTextStyles.headingH3),
                const SizedBox(height: SpoonFeedMetrics.spaceMd),
                ...SavedCategory.allCategories.map((category) {
                  final active = category.key == _selectedCategory;
                  return ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(
                      category.label,
                      style: SpoonFeedTextStyles.title.copyWith(
                        color: active
                            ? SpoonFeedColors.textBrand
                            : SpoonFeedColors.textPrimary,
                      ),
                    ),
                    trailing: active
                        ? const Icon(
                            Icons.check,
                            color: SpoonFeedColors.textBrand,
                          )
                        : null,
                    onTap: () => Navigator.of(sheetContext).pop(category.key),
                  );
                }),
              ],
            ),
          ),
        );
      },
    );

    if (chosen != null && chosen != _selectedCategory) {
      setState(() => _selectedCategory = chosen);
      _loadSavedItems();
    }
  }

  Future<void> _openItemActions(SavedItem item) async {
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: SpoonFeedColors.bgSurface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(SpoonFeedMetrics.radiusLg),
        ),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(SpoonFeedMetrics.spaceXl),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(item.title, style: SpoonFeedTextStyles.headingH3),
                const SizedBox(height: SpoonFeedMetrics.spaceSm),
                Text(item.subtitle, style: SpoonFeedTextStyles.bodySmall),
                const SizedBox(height: SpoonFeedMetrics.spaceLg),
                if (item.id != null)
                  SpoonFeedButton(
                    label: 'Remove from saved',
                    variant: SpoonFeedButtonVariant.danger,
                    onPressed: () async {
                      Navigator.of(sheetContext).pop();
                      await _removeItem(item);
                    },
                  ),
                if (item.id != null)
                  const SizedBox(height: SpoonFeedMetrics.spaceMd),
                SpoonFeedButton(
                  label: 'Close',
                  variant: SpoonFeedButtonVariant.secondary,
                  onPressed: () => Navigator.of(sheetContext).pop(),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _removeItem(SavedItem item) async {
    if (item.id == null) return;
    try {
      final service = ProfileService(context.read<CookieRequest>());
      await service.removeSavedItem(itemType: item.itemType, id: item.id!);
      if (!mounted) return;
      setState(() {
        _items = _items
            .where((x) => !(x.id == item.id && x.itemType == item.itemType))
            .toList();
      });
      showSpoonFeedSnackBar(context, 'Item removed from Saved.');
    } on ProfileApiException catch (e) {
      if (!mounted) return;
      showSpoonFeedSnackBar(context, e.message, isError: true);
    } catch (_) {
      if (!mounted) return;
      showSpoonFeedSnackBar(
        context,
        'Could not remove saved item.',
        isError: true,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final filterDetail = _selectedCategory == 'all'
        ? 'All · Products · Comparisons · Articles · Meals'
        : 'Showing: ${SavedCategory.labelFor(_selectedCategory)} (tap to change)';

    return SpoonFeedSubScreenScaffold(
      children: [
        Text('Saved collection', style: SpoonFeedTextStyles.headingSerif),
        const SizedBox(height: SpoonFeedMetrics.spaceLg),
        SpoonFeedListItem(
          title: 'Filter saved items',
          detail: filterDetail,
          onTap: _openFilterSheet,
        ),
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
          Text(
            'No saved items yet',
            style: SpoonFeedTextStyles.headingH3,
          ),
          const SizedBox(height: SpoonFeedMetrics.spaceSm),
          Text(
            'Items you bookmark across SpoonFeed will appear here.',
            style: SpoonFeedTextStyles.body,
          ),
        ] else
          ..._items.map(
            (item) => Padding(
              padding: const EdgeInsets.only(bottom: SpoonFeedMetrics.spaceLg),
              child: SpoonFeedListItem(
                title: item.title,
                detail: item.subtitle,
                onTap: () => _openItemActions(item),
              ),
            ),
          ),
      ],
    );
  }
}
