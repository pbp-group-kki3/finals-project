import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/product.dart';
import '../providers/discover_provider.dart';
import '../services/product_service.dart';
import 'login_prompt.dart';

/// Screen reader and tooltip text for a favorite heart.
String favoriteLabel(String name, bool saved) =>
    saved ? 'Remove $name from saved' : 'Save $name';

/// Favorite and compare behavior shared by the Discover list and the product
/// page, so both give the same feedback.
class ProductActions {
  const ProductActions({required this.onLogin});

  final VoidCallback onLogin;

  void snack(BuildContext context, String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  /// Toggles the favorite and reports the outcome. Returns the new saved
  /// state, or null when nothing changed.
  Future<bool?> favorite(BuildContext context, Product product) async {
    final result = await context.read<DiscoverProvider>().toggleFavorite(
      product,
    );
    if (!context.mounted) return result.data;
    if (result.failure == ProductFailure.loginRequired) {
      showLoginPrompt(
        context,
        'Log in to save products to your favorites.',
        onLogin,
      );
    } else {
      snack(context, result.message ?? 'Saved products updated.');
    }
    return result.data;
  }

  void compare(BuildContext context, Product product) {
    final provider = context.read<DiscoverProvider>();
    // Comparing is for signed-in members, matching the Figma login prompt.
    if (!provider.isLoggedIn) {
      showLoginPrompt(context, 'Log in to compare products.', onLogin);
      return;
    }
    switch (provider.toggleCompare(product)) {
      case CompareOutcome.added:
        return;
      case CompareOutcome.removed:
        snack(context, 'Removed from comparison');
      case CompareOutcome.limitReached:
        snack(
          context,
          'You can compare up to ${DiscoverProvider.maxCompare} products.',
        );
    }
  }
}
