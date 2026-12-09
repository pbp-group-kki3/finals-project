import '../models/recipe.dart';

const List<String> _monthsShort = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];

const List<String> _monthsLong = [
  'January',
  'February',
  'March',
  'April',
  'May',
  'June',
  'July',
  'August',
  'September',
  'October',
  'November',
  'December',
];

const List<String> _weekdaysShort = [
  'Mon',
  'Tue',
  'Wed',
  'Thu',
  'Fri',
  'Sat',
  'Sun',
];

const List<String> _weekdaysLong = [
  'Monday',
  'Tuesday',
  'Wednesday',
  'Thursday',
  'Friday',
  'Saturday',
  'Sunday',
];

String formatNumber(int value) {
  final digits = value.abs().toString();
  final buffer = StringBuffer(value < 0 ? '-' : '');
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) {
      buffer.write(',');
    }
    buffer.write(digits[i]);
  }
  return buffer.toString();
}

String formatDayMonth(DateTime date) =>
    '${date.day} ${_monthsShort[date.month - 1]}';

String formatLongDate(DateTime date) {
  return '${date.day} ${_monthsLong[date.month - 1]} ${date.year}';
}

String formatNumericDate(DateTime date) {
  final day = date.day.toString().padLeft(2, '0');
  final month = date.month.toString().padLeft(2, '0');
  return '$day/$month/${date.year}';
}

String formatWeekdayDate(DateTime date) {
  return '${_weekdaysShort[date.weekday - 1]}, ${formatDayMonth(date)}';
}

String weekdayName(DateTime date) => _weekdaysLong[date.weekday - 1];

String daysLabel(int days) => days == 1 ? '1 day' : '$days days';

String formatShortDate(DateTime date) => '${formatDayMonth(date)} ${date.year}';

String fullDateRange(DateTime start, DateTime end, int days) {
  if (days <= 1) {
    return formatShortDate(start);
  }
  return '${formatShortDate(start)} – ${formatShortDate(end)}';
}

String planDatesLine(DateTime start, DateTime end, int days) {
  return joinParts([fullDateRange(start, end, days), daysLabel(days)]);
}

String calorieGoalLabel(int calories) => '${formatNumber(calories)} kcal/day';

String caloriesLabel(int calories) => '${formatNumber(calories)} kcal';

String joinParts(Iterable<String?> parts) {
  return parts
      .whereType<String>()
      .where((part) => part.trim().isNotEmpty)
      .join(' · ');
}

String? _minutes(RecipeSummary recipe) {
  final minutes = recipe.readyInMinutes;
  return minutes == null ? null : '$minutes min';
}

String? _calories(RecipeSummary recipe) {
  final calories = recipe.calories;
  return calories == null ? null : caloriesLabel(calories);
}

String? _wholeProtein(RecipeSummary recipe) {
  final protein = recipe.protein;
  return protein == null ? null : 'P ${protein.round()} g';
}

String _grams(double value) => '${value.toStringAsFixed(1)} g';

String mealMeta(RecipeSummary recipe) =>
    joinParts([_minutes(recipe), _calories(recipe)]);

String macrosLine(RecipeSummary recipe) {
  final protein = recipe.protein;
  final carbs = recipe.carbs;
  final fat = recipe.fat;
  if (protein == null || carbs == null || fat == null) {
    return '';
  }
  return joinParts([
    'P ${_grams(protein)}',
    'C ${_grams(carbs)}',
    'F ${_grams(fat)}',
  ]);
}

String recipeCardMeta(RecipeSummary recipe) {
  final servings = recipe.servings;
  final servingsText = servings == null
      ? null
      : servings == 1
      ? '1 serving'
      : '$servings servings';
  return joinParts([_minutes(recipe), servingsText]);
}

String recipeCardNutrition(RecipeSummary recipe) {
  return joinParts([_calories(recipe), _wholeProtein(recipe)]);
}

String optionMeta(RecipeSummary recipe) {
  return joinParts([
    _minutes(recipe),
    _calories(recipe),
    _wholeProtein(recipe),
  ]);
}

String recipeDetailMeta(RecipeSummary recipe) {
  final servings = recipe.servings;
  final calories = recipe.calories;
  return [
    ?_minutes(recipe),
    if (servings != null) 'Serves $servings',
    if (calories != null) '${caloriesLabel(calories)} per serving',
  ].join('  ·  ');
}

String currentMealLine(RecipeSummary recipe) {
  return joinParts([recipe.title, _calories(recipe)]);
}

String replacedMealLine(String slotLabel, RecipeSummary recipe) {
  return joinParts([slotLabel, _minutes(recipe), _calories(recipe)]);
}

String filteredCount(int shown, List<String> labels) {
  final count = shown == 1 ? '1 recipe shown' : '$shown recipes shown';
  return joinParts([count, ...labels]);
}
