import 'package:flutter/material.dart';
import '../../../core/theme/mobile_tokens.dart';
import '../../../core/widgets/mobile_controls.dart';

/// Back control row used above the product pages: 14 from the top, 44 high,
/// so the content below starts at 66 like the Figma frames (14 + 44 + 8).
class BackBar extends StatelessWidget {
  const BackBar({super.key});

  @override
  Widget build(BuildContext context) => const Padding(
    padding: EdgeInsets.only(left: AppSpacing.margin, top: AppSpacing.backTop),
    child: SizedBox(
      height: AppDimensions.touch,
      child: Align(alignment: Alignment.centerLeft, child: SpoonFeedBack()),
    ),
  );
}
