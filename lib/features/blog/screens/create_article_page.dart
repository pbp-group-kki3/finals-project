import 'package:flutter/material.dart';
import 'article_form_page.dart';

/// Secondary workflow screen for publishing a new Blog article.
class CreateArticlePage extends StatelessWidget {
  const CreateArticlePage({super.key});

  @override
  Widget build(BuildContext context) {
    return const ArticleFormPage(
      pageTitle: 'Write an article',
      submitLabel: 'Publish article',
      summaryOptionalLabel: true,
    );
  }
}
