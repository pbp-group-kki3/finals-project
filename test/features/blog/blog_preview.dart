import 'package:flutter/material.dart';
import 'package:spoonfed_mobile/core/theme/app_theme.dart';
import 'package:spoonfed_mobile/core/widgets/mobile_layouts.dart';
import 'package:spoonfed_mobile/core/widgets/mobile_navigation.dart';
import 'package:spoonfed_mobile/features/blog/controllers/blog_controller.dart';
import 'package:spoonfed_mobile/features/blog/data/blog_fixtures.dart';
import 'package:spoonfed_mobile/features/blog/screens/blog_page.dart';

/// Isolated development preview for the Blog module.
///
/// Run with: `flutter run -d chrome -t test/features/blog/blog_preview.dart`
void main() {
  runApp(
    MaterialApp(
      title: 'SpoonFeed Blog Preview',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.base,
      home: const BlogPreviewShell(),
    ),
  );
}

enum _PreviewPreset { author, reader, staff, guest, empty, loading, error }

class BlogPreviewShell extends StatefulWidget {
  const BlogPreviewShell({super.key});

  @override
  State<BlogPreviewShell> createState() => _BlogPreviewShellState();
}

class _BlogPreviewShellState extends State<BlogPreviewShell> {
  final BlogController _controller = BlogController();
  _PreviewPreset _preset = _PreviewPreset.author;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _applyPreset(_PreviewPreset preset) {
    setState(() => _preset = preset);
    switch (preset) {
      case _PreviewPreset.author:
        _controller.setLoading(false);
        _controller.clearError();
        if (_controller.allArticles.isEmpty) {
          _controller.replaceArticles(BlogFixtures.initialArticles());
        }
        _controller.setViewerContext(
          isAuthenticated: true,
          username: BlogFixtures.demoAuthorName,
          isStaff: false,
        );
      case _PreviewPreset.reader:
        _controller.setLoading(false);
        _controller.clearError();
        if (_controller.allArticles.isEmpty) {
          _controller.replaceArticles(BlogFixtures.initialArticles());
        }
        _controller.setViewerContext(
          isAuthenticated: true,
          username: 'ReaderQeela',
          isStaff: false,
        );
      case _PreviewPreset.staff:
        _controller.setLoading(false);
        _controller.clearError();
        if (_controller.allArticles.isEmpty) {
          _controller.replaceArticles(BlogFixtures.initialArticles());
        }
        _controller.setViewerContext(
          isAuthenticated: true,
          username: 'StaffMod',
          isStaff: true,
        );
      case _PreviewPreset.guest:
        _controller.setLoading(false);
        _controller.clearError();
        if (_controller.allArticles.isEmpty) {
          _controller.replaceArticles(BlogFixtures.initialArticles());
        }
        _controller.setViewerContext(isAuthenticated: false);
      case _PreviewPreset.empty:
        _controller.setLoading(false);
        _controller.clearError();
        _controller.replaceArticles(const []);
        _controller.setViewerContext(
          isAuthenticated: true,
          username: BlogFixtures.demoAuthorName,
        );
      case _PreviewPreset.loading:
        _controller.setLoading(true);
      case _PreviewPreset.error:
        _controller.setError(
          'Could not refresh local articles. Check your connection and try again.',
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    return SpoonFeedPrimaryLayout(
      selected: PrimaryDestination.blog,
      onSelected: (_) {},
      child: Column(
        children: [
          Material(
            color: Colors.white,
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              child: Row(
                spacing: 8,
                children: [
                  for (final preset in _PreviewPreset.values)
                    ChoiceChip(
                      label: Text(preset.name),
                      selected: _preset == preset,
                      onSelected: (_) => _applyPreset(preset),
                    ),
                ],
              ),
            ),
          ),
          Expanded(child: BlogPage(controller: _controller)),
        ],
      ),
    );
  }
}
