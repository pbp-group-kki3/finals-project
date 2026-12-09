import 'package:flutter/material.dart';
import '../../../core/widgets/mobile_chips.dart';
import '../models/blog_article.dart';

/// Horizontally scrollable topic filter bar for the Blog landing screen.
class BlogTopicFilters extends StatelessWidget {
  const BlogTopicFilters({
    super.key,
    required this.selectedTopic,
    required this.onTopicSelected,
  });

  final BlogTopic selectedTopic;
  final ValueChanged<BlogTopic> onTopicSelected;

  @override
  Widget build(BuildContext context) {
    return SpoonFeedChipGroup(
      scrollable: true,
      children: [
        for (final topic in BlogTopic.values)
          SpoonFeedChip(
            label: topic.label,
            dense: true,
            selected: topic == selectedTopic,
            onPressed: () => onTopicSelected(topic),
          ),
      ],
    );
  }
}
