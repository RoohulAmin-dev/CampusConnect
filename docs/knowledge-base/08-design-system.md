# 08. Design System

## Source (VERIFIED)

Design reference: `design_reference/campusconnect_design_system.md` ("CampusConnect Design System"). It describes a desktop-first university-community SaaS: "One Campus. One Community. Endless Connections." Visual sticker-sheet HTML references live under `design_reference/` (one folder per screen: overview, community feed, my complaints, department rep view, marketplace, projectmates, profile, settings, listing/project details, creation, team screens).

## Identity (from design reference)

- Default polarity: **light mode** over Cloud (`#F4F6FA`) canvas, white cards, Midnight Blue (`#101827`) fixed left sidebar.
- Primary accent: Electric Indigo (`#536DFE`) / primary `#314DDF`. Secondary: Teal (`#18B6A4`) / secondary `#006B5F`.
- No heavy drop shadows, no glassmorphism/backdrop-blur. Tonal layering with 1px hairline borders (`#DCE1EC`) and subtle ambient shadows.
- Card radius `16px` (`rounded-lg`), stepping down to `12`/`8`/`6` px.
- 8px base grid (4px micro-steps). Spacing tokens: 4/8/16/24/32 px.
- Typography: Mulish (display/headings), Instrument Sans (body/labels), Source Code Pro (mono for codes/IDs/timestamps). Tabular numerals for metrics/timestamps.
- Motion: 150ms ease-out state changes.

## Implementation in Flutter (VERIFIED)

- Theme tokens: `lib/core/theme/app_colors.dart` (`AppColors`: midnightBlue `0xFF101827`, electricIndigo `0xFF536DFE`, indigo `0xFF314DDF`, teal `0xFF18B6A4`, cloud `0xFFF4F6FA`, etc.).
- `lib/core/theme/app_theme.dart` (`AppTheme.light`/`AppTheme.dark`): Material 3, seed color electric indigo, Instrument Sans + Mulish via `google_fonts`, outlined inputs (10px radius), filled/outlined button themes, card theme (16px radius, 0 elevation, 1px outline border).
- Reusable `Cc*` widgets: `lib/core/widgets/{cc_avatar,cc_button,cc_card,cc_feedback,cc_status_chip,cc_text_field}.dart`.
- Layout: `lib/features/shell/campus_shell.dart` — desktop >=1024px fixed 256px sidebar + fluid workspace with 72px header; mobile drawer. `maxWidth: 1440` content constraint. 8-column primary / 4-column right panel on wide community feed (verified in `community_feed_page.dart`).
- Responsive breakpoints: desktop >=1024px (sidebar), mobile <640px compact header in community feed.

## Voice & terminology (from design reference, INFERRED as guidance)

- Helpful, direct, campus-native tone. Sentence case for greetings/previews/descriptions; Title Case for navigation/section headers.
- Consistent terms: Community, Complaints, Marketplace, ProjectMates. Example institution "Northern University"; example signed-in student "Ahmed".
- Dates/counts use tabular numerals (`2h ago`, `Dec 8 · 2:00 PM`, `#CMP-204`).

## Conventions for future developers

- Reuse existing `Cc*` widgets and `AppColors`/`AppTheme` tokens rather than introducing new colors or custom shadow styles.
- Match the design-reference HTML as visual guidance; implement in Flutter; preserve API behavior rather than copying unsupported data or interactions.
- Theme preference is in-memory only; do not assume persistence.
- Notifications are a placeholder: the shell button shows "Notifications are not available yet" and no notification API exists.
