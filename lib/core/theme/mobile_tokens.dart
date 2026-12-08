import 'package:flutter/material.dart';

abstract final class AppSpacing {
  static const double micro = 4,
      iconGap = 6,
      gap = 8,
      inset = 12,
      section = 16,
      margin = 24,
      backTop = 14;
}

abstract final class AppRadius {
  static const double cell = 8, control = 12, card = 16, tray = 18, pill = 999;
}

abstract final class AppDimensions {
  static const double header = 78,
      logoWidth = 190,
      logoHeight = 51,
      navWidth = 342,
      navHeight = 63,
      navInset = 5,
      icon = 20,
      touch = 44,
      maxNavWidth = 560,
      maxFormWidth = 480,
      maxActionWidth = 560,
      maxDialogWidth = 560;

  @Deprecated('Use local component constraints instead.')
  static const double maxPageWidth = 480;
}

abstract final class AppMotion {
  static const navigation = Duration(milliseconds: 360);
  static const navigationCurve = Curves.easeOutBack;
}

abstract final class AppIcons {
  static const discovery = Icons.home_outlined,
      mealPlan = Icons.fastfood_outlined,
      blog = Icons.edit_outlined,
      profile = Icons.person_outline,
      back = Icons.arrow_back,
      chevron = Icons.chevron_right,
      search = Icons.search,
      filter = Icons.tune,
      bookmark = Icons.bookmark_border,
      history = Icons.history,
      settings = Icons.settings_outlined,
      logout = Icons.logout,
      delete = Icons.delete_outline,
      image = Icons.image_outlined;
}
