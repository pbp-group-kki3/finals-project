import 'package:spoonfed_mobile/features/blog/controllers/blog_controller.dart';
import 'package:spoonfed_mobile/features/blog/models/blog_article.dart';

BlogController fixtureController({
  List<BlogArticle>? initialArticles,
  bool isAuthenticated = true,
  String? currentUsername = BlogFixtures.demoAuthorName,
  bool isStaff = false,
}) => BlogController(
  initialArticles: initialArticles ?? BlogFixtures.initialArticles(),
  isAuthenticated: isAuthenticated,
  currentUsername: isAuthenticated ? currentUsername : null,
  isStaff: isStaff,
);

/// Sample content shared by Blog tests and the standalone development preview.
abstract final class BlogFixtures {
  /// Default local demo author used for frontend-only authoring states.
  /// This is mock UI state only and does not represent real authentication.
  static const String demoAuthorName = 'Sasa';

  /// Local cover-image presets for the Write/Edit article form before
  /// remote image upload is integrated.
  static const List<String> localCoverLabels = [
    'Cauliflower pasta dish',
    'Zero-waste kitchen prep',
    'Recyclable food packaging',
    'Seasonal produce market',
  ];

  static List<BlogArticle> initialArticles({DateTime? referenceNow}) {
    final now = referenceNow ?? DateTime.now();
    return [
      BlogArticle(
        id: 'mock-cauliflower',
        title: 'Make the most of cauliflower',
        topic: BlogTopic.foodWaste,
        authorName: demoAuthorName,
        summary: 'Use the florets, stems and leaves in everyday meals.',
        body:
            'A whole cauliflower can go further than one meal. Start with the florets, then keep the tender stems for your next soup.\n\n'
            '## Use the stems\n\n'
            'Peel the tough outer layer and slice the tender center thinly. Add it to a pan with the florets so the pieces cook evenly.',
        createdAt: now.subtract(const Duration(hours: 3)),
        coverImageLabel: 'Cauliflower pasta dish',
        isFeatured: true,
        comments: [
          BlogComment(
            id: 'mock-c1',
            authorName: 'Sasa',
            body: 'I saved the stems for soup this week.',
            createdAt: now.subtract(const Duration(seconds: 30)),
          ),
        ],
      ),
      BlogArticle(
        id: 'mock-nutrition-labels',
        title: 'Reading food labels',
        topic: BlogTopic.nutritionLabels,
        authorName: 'blog-author',
        summary:
            'Spot added sugars, serving-size tricks, and ingredient order at a glance.',
        body:
            'Understanding nutrition labels helps you compare packaged foods fairly without getting misled by front-of-pack claims.\n\n'
            '## Check the serving size first\n\n'
            'Always multiply calories and sodium by the number of servings you actually plan to eat, especially on snacks and bottled drinks.',
        createdAt: now.subtract(const Duration(hours: 8)),
      ),
      BlogArticle(
        id: 'mock-packaging-swap',
        title: 'Glass vs. carton pantry staples',
        topic: BlogTopic.packaging,
        authorName: 'Nadia',
        summary:
            'Simple container swaps that cut single-use plastic in weekly groceries.',
        body:
            'Choosing refillable jars or widely accepted paperboard cartons makes home sorting much simpler.\n\n'
            '## Rinse and dry before sorting\n\n'
            'Clean packaging prevents contamination in community recycling bins and keeps dry goods fresher when reused.',
        createdAt: now.subtract(const Duration(days: 1)),
        coverImageLabel: 'Recyclable food packaging',
      ),
      BlogArticle(
        id: 'mock-carbon-beans',
        title: 'Low-carbon protein swaps for busy nights',
        topic: BlogTopic.carbonFootprints,
        authorName: 'Rafi',
        summary:
            'How legumes, tofu, and seasonal greens lower meal footprints fast.',
        body:
            'Swapping red meat for lentils or tempeh twice a week noticeably lowers your household food carbon footprint.\n\n'
            '## Batch-cook pantry staples\n\n'
            'Keep cooked chickpeas or spiced tofu ready in the fridge so weeknight bowls take less than fifteen minutes.',
        createdAt: now.subtract(const Duration(days: 2)),
        coverImageLabel: 'Zero-waste kitchen prep',
        comments: [
          BlogComment(
            id: 'mock-c2',
            authorName: 'Rafi',
            body: 'Tempeh stir-fry with cabbage is my go-to quick dinner.',
            createdAt: now.subtract(const Duration(hours: 5)),
            likeCount: 2,
            replies: [
              BlogComment(
                id: 'mock-r1',
                authorName: 'Nadia',
                body:
                    'Agreed! Adding toasted sesame seeds makes it even better.',
                createdAt: now.subtract(const Duration(hours: 2)),
              ),
            ],
          ),
        ],
      ),
      BlogArticle(
        id: 'mock-seasonal-market',
        title: 'Cooking with peak-season produce',
        topic: BlogTopic.seasonalFood,
        authorName: 'Tari',
        summary:
            'Why in-season fruit and vegetables taste better and cost less.',
        body:
            'Seasonal produce travels shorter distances and requires fewer energy-intensive storage steps.\n\n'
            '## Freeze extras at peak ripeness\n\n'
            'Wash, chop, and freeze surplus mangoes or leafy greens in flat reusable bags for quick smoothies and sautes.',
        createdAt: now.subtract(const Duration(days: 3)),
        coverImageLabel: 'Seasonal produce market',
      ),
    ];
  }
}