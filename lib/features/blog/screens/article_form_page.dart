import 'package:flutter/material.dart';
import '../../../core/responsive/responsive_layout.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/mobile_tokens.dart';
import '../../../core/theme/mobile_type.dart';
import '../../../core/widgets/mobile_actions.dart';
import '../../../core/widgets/mobile_controls.dart';
import '../../../core/widgets/mobile_feedback.dart';
import '../data/blog_fixtures.dart';
import '../models/blog_article.dart';

/// Shared payload returned when creating or editing an article locally.
class BlogArticleDraft {
  const BlogArticleDraft({
    required this.title,
    required this.topic,
    required this.body,
    this.summary = '',
    this.coverImageLabel,
  });

  final String title;
  final BlogTopic topic;
  final String summary;
  final String body;
  final String? coverImageLabel;
}

/// Shared form foundation for [CreateArticlePage] and [EditArticlePage].
class ArticleFormPage extends StatefulWidget {
  const ArticleFormPage({
    super.key,
    required this.pageTitle,
    required this.submitLabel,
    this.initialArticle,
    this.summaryOptionalLabel = true,
  });

  final String pageTitle;
  final String submitLabel;
  final BlogArticle? initialArticle;
  final bool summaryOptionalLabel;

  @override
  State<ArticleFormPage> createState() => _ArticleFormPageState();
}

class _ArticleFormPageState extends State<ArticleFormPage> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleController;
  late final TextEditingController _summaryController;
  late final TextEditingController _bodyController;
  late final TextEditingController _coverController;
  BlogTopic? _selectedTopic;

  @override
  void initState() {
    super.initState();
    final initial = widget.initialArticle;
    _titleController = TextEditingController(text: initial?.title ?? '');
    _summaryController = TextEditingController(text: initial?.summary ?? '');
    _bodyController = TextEditingController(text: initial?.body ?? '');
    _coverController = TextEditingController(
      text: initial?.coverImageLabel ?? '',
    );
    _selectedTopic = initial?.topic == BlogTopic.all ? null : initial?.topic;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _summaryController.dispose();
    _bodyController.dispose();
    _coverController.dispose();
    super.dispose();
  }

  Future<void> _pickLocalCover() async {
    final chosen = await showSpoonFeedDialog<String>(
      context,
      builder: (dialogContext) => SpoonFeedDialog(
        title: 'Choose cover preview',
        description:
            'Select a local placeholder label for this frontend preview. Image uploads will connect in the backend phase.',
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpacing.gap,
          children: [
            for (final label in BlogFixtures.localCoverLabels)
              OutlinedButton(
                onPressed: () => Navigator.of(dialogContext).pop(label),
                child: Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: Text(label),
                ),
              ),
          ],
        ),
        secondary: MobileAction(
          'Clear',
          () => Navigator.of(dialogContext).pop(''),
          style: MobileActionStyle.secondary,
        ),
        primary: MobileAction(
          'Cancel',
          () => Navigator.of(dialogContext).pop(),
          style: MobileActionStyle.secondary,
        ),
      ),
    );
    if (chosen != null && mounted) {
      setState(() => _coverController.text = chosen);
    }
  }

  void _handleSubmit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final topic = _selectedTopic;
    if (topic == null) return;
    final cover = _coverController.text.trim();
    Navigator.of(context).pop(
      BlogArticleDraft(
        title: _titleController.text.trim(),
        topic: topic,
        summary: _summaryController.text.trim(),
        body: _bodyController.text.trim(),
        coverImageLabel: cover.isEmpty ? null : cover,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: AppTheme.mobile,
      child: Scaffold(
        body: SafeArea(
          bottom: false,
          child: LayoutBuilder(
            builder: (context, box) {
              final gutter = AppBreakpoint.fromWidth(box.maxWidth).gutter;
              return SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(
                  gutter,
                  AppSpacing.backTop,
                  gutter,
                  AppSpacing.margin,
                ),
                child: Align(
                  alignment: Alignment.topCenter,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 680),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Align(
                            alignment: AlignmentDirectional.centerStart,
                            child: SpoonFeedBack(
                              onPressed: () => Navigator.of(context).pop(),
                            ),
                          ),
                          const SizedBox(height: AppSpacing.inset),
                          Text(
                            widget.pageTitle,
                            style: MobileType.page.style(),
                          ),
                          const SizedBox(height: AppSpacing.section),
                          _FieldLabel('Title *'),
                          const SizedBox(height: AppSpacing.iconGap),
                          TextFormField(
                            controller: _titleController,
                            textInputAction: TextInputAction.next,
                            style: MobileType.body.style(),
                            decoration: const InputDecoration(
                              hintText: 'Make the most of cauliflower',
                            ),
                            validator: (value) {
                              if (value == null || value.trim().isEmpty) {
                                return 'Please enter an article title.';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: AppSpacing.section),
                          _FieldLabel('Topic *'),
                          const SizedBox(height: AppSpacing.iconGap),
                          DropdownButtonFormField<BlogTopic>(
                            initialValue: _selectedTopic,
                            isExpanded: true,
                            style: MobileType.body.style(),
                            decoration: const InputDecoration(
                              hintText: 'Food waste',
                            ),
                            items: [
                              for (final topic in BlogTopic.articleTopics)
                                DropdownMenuItem(
                                  value: topic,
                                  child: Text(topic.label),
                                ),
                            ],
                            onChanged: (value) =>
                                setState(() => _selectedTopic = value),
                            validator: (value) {
                              if (value == null) {
                                return 'Please choose a topic.';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: AppSpacing.section),
                          _FieldLabel('Cover image (optional)'),
                          const SizedBox(height: AppSpacing.iconGap),
                          TextFormField(
                            controller: _coverController,
                            readOnly: true,
                            onTap: _pickLocalCover,
                            style: MobileType.body.style(),
                            decoration: InputDecoration(
                              hintText: 'Choose an image',
                              suffixIcon: _coverController.text.isNotEmpty
                                  ? IconButton(
                                      tooltip: 'Remove cover image',
                                      icon: const Icon(
                                        Icons.close,
                                        size: AppDimensions.icon,
                                      ),
                                      onPressed: () => setState(
                                        () => _coverController.clear(),
                                      ),
                                    )
                                  : const Icon(
                                      AppIcons.image,
                                      size: AppDimensions.icon,
                                      color: AppColors.textMuted,
                                    ),
                            ),
                          ),
                          const SizedBox(height: AppSpacing.section),
                          _FieldLabel(
                            widget.summaryOptionalLabel
                                ? 'Summary (optional)'
                                : 'Summary',
                          ),
                          const SizedBox(height: AppSpacing.iconGap),
                          TextFormField(
                            controller: _summaryController,
                            maxLines: 2,
                            textInputAction: TextInputAction.next,
                            style: MobileType.body.style(),
                            decoration: const InputDecoration(
                              hintText:
                                  'Use the florets, stems and leaves in everyday meals.',
                            ),
                          ),
                          const SizedBox(height: AppSpacing.section),
                          _FieldLabel('Article body *'),
                          const SizedBox(height: AppSpacing.iconGap),
                          TextFormField(
                            controller: _bodyController,
                            minLines: 5,
                            maxLines: 10,
                            style: MobileType.reading.style(),
                            decoration: const InputDecoration(
                              hintText:
                                  'A whole cauliflower can go further than one meal...',
                              alignLabelWithHint: true,
                            ),
                            validator: (value) {
                              if (value == null || value.trim().isEmpty) {
                                return 'Please write the article body.';
                              }
                              return null;
                            },
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        bottomNavigationBar: SpoonFeedWorkflowActions(
          secondary: MobileAction(
            'Cancel',
            () => Navigator.of(context).pop(),
            style: MobileActionStyle.secondary,
          ),
          primary: MobileAction(widget.submitLabel, _handleSubmit),
        ),
      ),
    );
  }
}

class _FieldLabel extends StatelessWidget {
  const _FieldLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(text, style: MobileType.control.style());
  }
}
