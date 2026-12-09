import 'package:flutter/material.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/mobile_tokens.dart';
import '../../../core/theme/mobile_type.dart';
import '../../../core/widgets/mobile_actions.dart';
import '../../../core/widgets/mobile_feedback.dart';
import '../../../core/widgets/mobile_layouts.dart';
import '../../blog/controllers/blog_controller.dart';
import '../../blog/screens/article_detail_page.dart';
import '../../comparison/screens/comparison_page.dart';
import '../../food_of_the_day/models/saved_meal.dart';
import '../../food_of_the_day/screens/saved_meal_page.dart';
import '../../food_of_the_day/services/food_of_the_day_service.dart';
import '../models/saved_item.dart';
import '../services/profile_service.dart';
import '../widgets/spoonfed_widgets.dart';

class SavedCollectionPage extends StatefulWidget {
  final String initialCategory;
  final VoidCallback? onDiscoverProducts;

  const SavedCollectionPage({
    super.key,
    this.initialCategory = 'all',
    this.onDiscoverProducts,
  });

  @override
  State<SavedCollectionPage> createState() => _SavedCollectionPageState();
}

class _SavedCollectionPageState extends State<SavedCollectionPage> {
  late String _selectedCategory;
  bool _isLoading = true;
  int? _openingArticleId;
  String? _errorMessage;
  List<SavedItem> _items = const [];

  @override
  void initState() {
    super.initState();
    _selectedCategory = widget.initialCategory;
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
      setState(() => _errorMessage = 'Could not load your saved collection.');
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _openCategories() async {
    final chosen = await Navigator.of(context).push<String>(
      MaterialPageRoute(builder: (_) => const SavedCategoriesPage()),
    );
    if (chosen != null && chosen != _selectedCategory && mounted) {
      setState(() => _selectedCategory = chosen);
      _loadSavedItems();
    }
  }

  Future<void> _confirmRemoveItem(SavedItem item) async {
    if (item.id == null) return;
    final itemLabel = item.itemType.isNotEmpty ? item.itemType : 'item';
    final confirmed = await showSpoonFeedConfirmDialog(
      context,
      title: 'Remove saved $itemLabel?',
      description: 'Remove this item from your saved collection?',
      cancelLabel: 'Cancel',
      confirmLabel: 'Remove $itemLabel',
      isDanger: true,
    );
    if (!confirmed || !mounted) return;

    await _removeItem(item);
  }

  Future<void> _removeItem(SavedItem item) async {
    if (item.id == null) return;
    try {
      final service = ProfileService(context.read<CookieRequest>());
      await service.removeSavedItem(itemType: item.itemType, id: item.id!);
      if (!mounted) return;
      if (item.itemType == 'meal') {
        FoodOfTheDayService.mealStateVersion.value++;
      }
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

  Future<void> _openItem(SavedItem item) async {
    if (item.itemType == 'comparison') {
      final id = item.id;
      if (id == null) {
        showSpoonFeedSnackBar(
          context,
          'This saved comparison is unavailable.',
          isError: true,
        );
        return;
      }
      await Navigator.of(context).push<void>(
        MaterialPageRoute(builder: (_) => ComparisonPage(savedId: id)),
      );
      if (mounted) await _loadSavedItems();
    } else if (item.itemType == 'article') {
      final id = item.id;
      if (id == null) {
        showSpoonFeedSnackBar(
          context,
          'This saved article is unavailable.',
          isError: true,
        );
        return;
      }
      if (_openingArticleId != null) return;
      setState(() => _openingArticleId = id);
      try {
        final blog = context.read<BlogController>();
        final snapshot = await blog.openSavedArticle(id);
        if (!mounted) return;
        await Navigator.of(context).push<void>(
          MaterialPageRoute(
            builder: (_) => ArticleDetailPage(
              articleId: snapshot.content.id,
              controller: blog,
              snapshot: snapshot,
            ),
          ),
        );
        if (mounted) await _loadSavedItems();
      } catch (error) {
        if (mounted) {
          showSpoonFeedSnackBar(
            context,
            'Could not open saved article. $error',
            isError: true,
          );
        }
      } finally {
        if (mounted) setState(() => _openingArticleId = null);
      }
    } else if (item.itemType == 'meal') {
      await _openSavedMeal(item);
    } else {
      await _confirmRemoveItem(item);
    }
  }

  Future<void> _openSavedMeal(SavedItem item) async {
    final result = await FoodOfTheDayService(
      context.read<CookieRequest>(),
    ).fetchSavedMeals();
    if (!mounted) return;

    final meals = result.data ?? const <SavedMeal>[];
    SavedMeal? matched;
    for (final meal in meals) {
      if (item.id != null && meal.id == item.id) {
        matched = meal;
        break;
      }
    }
    if (matched == null) {
      for (final meal in meals) {
        if (meal.recipeTitle == item.title) {
          matched = meal;
          break;
        }
      }
    }

    if (matched == null) {
      await _confirmRemoveItem(item);
      return;
    }

    final removed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => SavedMealPage(savedMeal: matched!)),
    );
    if (removed == true && mounted) {
      _loadSavedItems();
    }
  }

  (String, String) _emptyCopyFor(String category) => switch (category) {
    'product' => ('No saved products', 'Your saved products will appear here.'),
    'comparison' => (
      'No saved comparisons',
      'Save a comparison to find it here.',
    ),
    'article' => ('No saved articles', 'Save an article to find it here.'),
    'meal' => ('No saved meals', 'Save a meal to find it here.'),
    _ => (
      'No saved items yet',
      'Items you bookmark across SpoonFeed will appear here.',
    ),
  };

  @override
  Widget build(BuildContext context) {
    final isAll = _selectedCategory == 'all';
    final title = isAll
        ? 'Saved collection'
        : SavedCategory.labelFor(_selectedCategory);
    final (emptyHeading, emptyDescription) = _emptyCopyFor(_selectedCategory);

    return SpoonFeedProfileTheme(
      child: SpoonFeedSecondaryLayout(
        title: title,
        child: SingleChildScrollView(
          padding: const EdgeInsets.only(bottom: AppSpacing.margin),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (isAll) ...[
                SpoonFeedListItem(
                  title: 'Filter saved items',
                  detail: 'All · Products · Comparisons · Articles · Meals',
                  onTap: _openCategories,
                ),
                const SizedBox(height: AppSpacing.gap),
              ] else if (!_isLoading &&
                  _errorMessage == null &&
                  _items.isNotEmpty) ...[
                Text(
                  'SAVED COLLECTION',
                  style: MobileType.eyebrow.style(AppColors.textBrand),
                ),
                const SizedBox(height: AppSpacing.gap),
              ],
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
                SpoonFeedEmptyState(
                  heading: emptyHeading,
                  description: emptyDescription,
                ),
                if (!isAll && widget.onDiscoverProducts != null) ...[
                  const SizedBox(height: AppSpacing.gap),
                  SizedBox(
                    width: double.infinity,
                    child: MobileAction('Discover products', () {
                      Navigator.of(context).pop();
                      widget.onDiscoverProducts?.call();
                    }),
                  ),
                ],
              ] else ...[
                ..._items.map(
                  (item) => Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.gap),
                    child: SpoonFeedListItem(
                      title: item.title,
                      detail: item.subtitle,
                      onTap: () => _openItem(item),
                      trailing:
                          item.itemType == 'article' &&
                              _openingArticleId != null &&
                              item.id == _openingArticleId
                          ? const SizedBox.square(
                              dimension: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : item.itemType == 'comparison' && item.id != null
                          ? IconButton(
                              tooltip: 'Remove ${item.title}',
                              icon: const Icon(Icons.delete_outline),
                              onPressed: () => _confirmRemoveItem(item),
                            )
                          : null,
                    ),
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

class SavedCategoriesPage extends StatelessWidget {
  const SavedCategoriesPage({super.key});

  static const _categories = [
    ('all', 'All', 'Four categories'),
    ('product', 'Products', 'Favorite products'),
    ('comparison', 'Comparisons', 'Named product lineups'),
    ('article', 'Articles', 'Saved articles'),
    ('meal', 'Meals', 'Saved recipes'),
  ];

  @override
  Widget build(BuildContext context) {
    return SpoonFeedProfileTheme(
      child: SpoonFeedSecondaryLayout(
        title: 'Saved categories',
        child: SingleChildScrollView(
          padding: const EdgeInsets.only(bottom: AppSpacing.margin),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpacing.gap,
            children: [
              for (final (key, title, subtitle) in _categories)
                SpoonFeedListItem(
                  title: title,
                  detail: subtitle,
                  onTap: () => Navigator.of(context).pop(key),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
