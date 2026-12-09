import 'comparison_models.dart';

/// Sample products for exercising two- and three-column layouts in Comparison tests.
const fixtureProducts = [
  ComparisonProduct(
    'ultra',
    'Ultra Milk Low Fat',
    'Low fat',
    'Ultra · Low Fat',
    grade: 'C',
  ),
  ComparisonProduct(
    'diamond',
    'Diamond Susu UHT Full Cream',
    'Diamond',
    'Diamond · UHT',
    grade: 'B',
  ),
  ComparisonProduct(
    'indomilk',
    'Indomilk UHT Full Cream Plain',
    'Indomilk',
    'Indomilk · UHT',
  ),
];
const _ultra = {
  'ultra': {'diamond'},
};
const _diamond = {
  'diamond': {'ultra'},
};
const fixtureSections = [
  ComparisonSection('Scores', [
    ComparisonMetric('SpoonFeed grade', {
      'ultra': 'C (56)',
      'diamond': 'B (70)',
    }, betterAlongside: _diamond),
    ComparisonMetric('Nutri-Score', {
      'ultra': 'B',
      'diamond': 'B',
      'indomilk': 'B',
    }),
    ComparisonMetric(
      'Green-Score',
      {'ultra': 'D', 'diamond': 'C', 'indomilk': 'D'},
      betterAlongside: {
        'diamond': {'ultra', 'indomilk'},
      },
    ),
    ComparisonMetric('Processing (NOVA)', {
      'ultra': '3',
      'diamond': '1',
    }, betterAlongside: _diamond),
  ]),
  ComparisonSection('Nutrition per 100 ml', [
    ComparisonMetric('Energy', {
      'ultra': '44 kcal',
      'diamond': '60 kcal',
    }, betterAlongside: _ultra),
    ComparisonMetric('Fat', {
      'ultra': '1.2 g',
      'diamond': '3 g',
    }, betterAlongside: _ultra),
    ComparisonMetric('Saturated fat', {
      'ultra': '0.8 g',
      'diamond': '2 g',
    }, betterAlongside: _ultra),
    ComparisonMetric('Sugars', {
      'ultra': '4.4 g',
      'diamond': '3 g',
    }, betterAlongside: _diamond),
    ComparisonMetric('Protein', {
      'ultra': '3.2 g',
      'diamond': '3 g',
    }, betterAlongside: _ultra),
    ComparisonMetric('Fiber', {'ultra': '0.8 g'}),
    ComparisonMetric('Salt', {
      'ultra': '0.13 g',
      'diamond': '0.05 g',
    }, betterAlongside: _diamond),
  ]),
  ComparisonSection('Labels and allergens', [
    ComparisonMetric('Labels', {
      'ultra': 'Halal, no preservatives',
      'diamond': 'Halal',
    }),
    ComparisonMetric('Allergens', {'ultra': 'Milk', 'diamond': 'Milk'}),
  ]),
];
