import 'package:flutter/material.dart';
import '../models/blog_article.dart';
import 'article_form_page.dart';

/// Secondary workflow screen for editing an existing Blog article.
class EditArticlePage extends StatelessWidget {
  const EditArticlePage({super.key, required this.article});

  final BlogArticle article;

  @override
  Widget build(BuildContext context) {
    return ArticleFormPage(
      pageTitle: 'Edit article',
      submitLabel: 'Save changes',
      initialArticle: article,
      summaryOptionalLabel: false,
    );
  }
}
