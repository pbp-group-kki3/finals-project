# SpoonFeed mobile foundations

The shared shell owns the primary header and navigation. A feature mounted in the shell supplies its body. Use the secondary and authentication layouts for separately presented screens. The 390 × 844 mobile frame is the reference size. [Mobile design system](https://www.figma.com/design/CPywGGQPpltri1IsAXi0hK/?node-id=1340-14636) · [Mobile prototype](https://www.figma.com/design/CPywGGQPpltri1IsAXi0hK/?node-id=1127-14133)

## Adopt compact styles in one module

`AppTheme.base` preserves the existing global Material defaults. Wrap a module subtree in `Theme(data: AppTheme.mobile, child: ...)` to opt into the compact text, buttons, fields, cards, dialogs, dividers and brand-colored selection controls. Legacy `AppTypography` methods remain available. The compact family names resolve to bundled Inter and Young Serif, including on a first offline launch.

```dart
import 'package:flutter/material.dart';
import 'package:spoonfed_mobile/core/theme/app_theme.dart';
import 'package:spoonfed_mobile/core/theme/mobile_tokens.dart';
import 'package:spoonfed_mobile/core/theme/mobile_type.dart';
import 'package:spoonfed_mobile/core/widgets/mobile_controls.dart';

Widget searchPanel(TextEditingController query, VoidCallback apply) => Theme(
  data: AppTheme.mobile,
  child: Card(
    child: Padding(
      padding: const EdgeInsets.all(AppSpacing.inset),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Search options', style: MobileType.section.style()),
          const SizedBox(height: AppSpacing.gap),
          SpoonFeedField(label: 'Search', kind: MobileFieldKind.search, controller: query),
          FilledButton(onPressed: apply, child: const Text('Apply')),
        ],
      ),
    ),
  ),
);
```

Use `FilledButton`, `OutlinedButton` and `TextButton` for primary, secondary and text actions. Use `SpoonFeedDestructiveButton` for destructive actions and `IconButton` with a tooltip for icon actions. A themed `Card` accepts any child. Use `Divider` and `Text(style: MobileType.metadataStrong.style())` for dividers and compact section labels. `SpoonFeedField` supports text, password and search with caller-owned controllers. `SpoonFeedAvatar` accepts an image provider, initials and an accessible label. `SpoonFeedImagePlaceholder` accepts a label and fits inside a caller-sized image region.

## Tokens

| Source | Roles |
| --- | --- |
| `AppColors` | `brand` #447241, `accent` #F59E0B, `bgCanvas` #F7F5EE, `bgSurface` white, `bgFeature` #1F3527, `textOnFeature` cream. Use the existing primary, secondary, muted, border, success and danger roles. `warning` is warning text, `destructiveFill` is a button fill. `navSelected` and `navUnselected` supply navigation foregrounds. |
| `MobileType` | Young Serif editorial display 22/28 and heading 20/25. Inter page 18/24, section 15/20, title and titleBold 13/17, reading 13/19, body 12/17, control, strong, supporting and navigation 12/16, metadata, secondary and metadataStrong 11/15, eyebrow 10/14. Each role exposes `.style([color])`. |
| `AppSpacing` | Micro gap 4, icon gap 6, item gap 8, card inset 12, section gap 16, screen margin 24. Secondary and auth layouts begin 14 below the safe top. |
| `AppRadius` | Cell 8, control 12, card 16, tray 18, pill 999. |
| `AppDimensions`, `AppMotion` | Header 78, logo slot 190 × 51, bar 342 × 63 with 5 inset, icon 20, minimum control height 44. Navigation uses a 360 ms overshoot curve. |
| `AppIcons` | Outlined home, food and drink, pencil and person for Discovery, Meal Plan, Blog and Profile. Also provides back, chevron, search, filter, bookmark, history, settings, logout, delete and image. |

## Layout and navigation

- `SpoonFeedPrimaryLayout(child:, selected:, onSelected:)` hosts the rectangular `SpoonFeedHeader` and `SpoonFeedFloatingNavBar`. The header and page body fill the available width. The centered floating bar uses the available safe width less 48, up to 560, and floats 24 above the bottom safe edge. At 390 it measures 342 × 63. The indicator animates in tab units and resolves its width and position from the current bar constraints on every frame. It exposes selected semantics and switches immediately when reduced motion is enabled. Labels that cannot fit a narrow cell retain a tooltip and accessible name.
- Primary content can scroll behind the capsule. A default vertical `ListView` consumes the Scaffold’s bottom media padding automatically. When setting explicit scroll padding, include `MediaQuery.paddingOf(context).bottom` from the body context in the final bottom inset. Apply the inset once. Existing Food of the Day lists set their own padding, so the shell reserves this space for that page.
- `SpoonFeedSecondaryLayout(title:, child:, action:, onBack:)` places a green Back control and a separate title above an expanded body. Supply a scrollable child for long content. The optional bottom action remains reachable.
- `SpoonFeedAuthLayout(child:, supportingText:, onBack:)` scrolls the dark hero, cream Back control, logo and form together. Primary and auth backgrounds extend through the native top inset. All layouts use actual device insets and system text scaling.
- `SpoonFeedBack(onPressed:)` defaults to `Navigator.maybePop`. Supply a callback for an in-page transition.

## Secondary destinations and ownership

```dart
import 'package:flutter/widgets.dart';
import 'package:spoonfed_mobile/core/widgets/app_shell.dart';

void openComparison(BuildContext context) =>
    AppShell.openSecondary(context, SecondaryDestination.comparison);
```

Call from a descendant of `AppShell`. Use `SecondaryDestination.foodOfTheDay` for the daily meal. Both destinations retain the originating tab selection. Platform Back returns to that tab. The existing browse-recipes callback selects Meal Plan. The shell retains mounted pages when switching tabs and initializes Food of the Day on its first visit.

The parent module developers own the future visible entry points for Food of the Day and Comparison. Existing feature files were not migrated. Meal detail, history, saved-meal and comment routes still use their feature-owned header. When adopting core layouts, each owner should choose one header per route and review explicit scroll padding and typography in their own module.

## Responsive adoption

Use the width supplied by the immediate parent. A panel in a desktop sidebar can have compact constraints. Typography, logo and icons keep their semantic sizes across window widths. System text scaling still applies. The primary header spans the screen at 78 high with a centered 190 × 51 logo slot. The dark authentication hero also spans the screen.

| Behavior | Shared API or convention |
| --- | --- |
| Fill | Inputs take their parent's bounded width. Use `SizedBox(width: double.infinity, child: button)` for a full-width button. Cards take their grid or column width and grow vertically with content. |
| Intrinsic | Standalone buttons size to their label. Put buttons in `Expanded` children of a bounded `Row` for equal shares. Use `OverflowBar` for actions with variable label lengths. Icons stay at 20 and avatars use their local radius. |
| Locally capped | Auth form 480, secondary bottom action 560, floating navigation 560. Use `AppTheme.mobile` and `AlertDialog(scrollable: true, actions: ...)` for scrollable content, wrapping actions, 24 px dialog insets and a 560 px width cap. |
| Wrap and rearrange | A `Wrap(spacing: 8, runSpacing: 8, children: chips)` starts a new line when needed. `SpoonFeedNavigationRow` wraps its title and description and moves its optional trailing action below the text when space is tight. |
| Preserve image proportions | `SpoonFeedImage(image: provider, label: description, aspectRatio: 4/3)` sizes to its slot, clips rounded corners and crops with `BoxFit.cover`. Omitting the image shows the shared placeholder. |
| Scroll | Primary lists and secondary scrollable bodies own their vertical scrolling. For ordered columns that must stay aligned, put the whole bounded-width table inside one horizontal `SingleChildScrollView`. No comparison-specific scroll controller is provided. |

`AppBreakpoint.fromWidth(constraints.maxWidth)` returns compact below 600, medium from 600 through widths below 1024, and expanded thereafter. Its `gutter` is 24, 32 or 40 respectively for secondary pages and auth content. Grid columns follow available width continuously and use a minimum item width. The last row keeps the same cell widths as the rows above it. The surrounding page owns scrolling.

```dart
import 'package:flutter/material.dart';
import 'package:spoonfed_mobile/core/responsive/responsive_layout.dart';
import 'package:spoonfed_mobile/core/widgets/mobile_controls.dart';

Widget imageGallery(List<ImageProvider> photos) => ResponsiveGrid(
  minItemWidth: 180,
  children: [
    for (var i = 0; i < photos.length; i++)
      Card(child: SpoonFeedImage(image: photos[i], label: 'Photo ${i + 1}')),
  ],
);
```

Existing module bodies render with the additional space supplied by the shell. Several are centered text placeholders. Food of the Day retains its own padded lists, headers and button rows. Each module owner can adopt responsive grids, image slots or action wrapping when building or revising their own screens.
