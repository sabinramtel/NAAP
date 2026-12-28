# NAAP design system

One source of truth for how NAAP looks. Screens use these files instead of
typing numbers or colours by hand, so a Figma change touches one file.

## Files

| File | What it holds |
|---|---|
| `app_colors.dart` | Every colour. Getters that give the light or dark value (US-060). |
| `app_spacing.dart` | The spacing scale: 4, 8, 12, 16, 20, 24, 32, and `minTap` 48. |
| `app_radius.dart` | Corners: card 16, sheet 24 (top only), chips and buttons fully rounded. |
| `app_motion.dart` | Durations: fast 150 ms, normal 250 ms, slow 400 ms. Curves: easeOutCubic to enter, easeInOutCubic to move. |
| `app_theme.dart` | The full `ThemeData`, built from the files above. `main.dart` uses it. |
| `app_strings.dart` | Every piece of text, in English and Nepali. |

## Colours

- Navy (`AppColors.navy`) for headings, blue (`AppColors.blue`) for the main action and links.
- Tape yellow (`AppColors.tape`) is the signature accent: badges, fit and scan highlights. Never use it for body text.
- `textSecondary` for helper text and captions, `error` for errors, `success` for good news.
- `background` behind screens, `card` for cards and sheets, `border` for outlines and dividers.
- Every text colour meets 4.5 to 1 on `background` and `card` in both modes (checked in `test/theme_contrast_test.dart`).
- Never put an `AppColors` getter inside a `const` widget, and use `withValues(alpha:)`, not `withOpacity`.

## Type

Read styles from the theme: `Theme.of(context).textTheme.titleLarge`.

| Style | Size | Use |
|---|---|---|
| display | 34, 30, 26 | Splash and welcome titles |
| headline | 26, 24, 22 | The title at the top of a screen's content |
| title | 20, 17, 15 | Section headers, card titles |
| body | 16, 14, 12 | Running text. Line height 1.4 so Nepali is never clipped |
| label | 15, 13, 11 | Buttons, chips, tab labels |

Display, headline and title use Plus Jakarta Sans (SIL Open Font License,
`assets/fonts/OFL.txt`). Body, labels and all Nepali text use the phone's own font.

## Buttons

| Button | When |
|---|---|
| `PrimaryButton` / `FilledButton` | The one main action on a screen. Full width, pinned at the bottom when the screen has one main action. |
| `PrimaryButton(outlined: true)` / `OutlinedButton` | The second choice next to a main action. |
| `FilledButton.tonal` | A helpful but optional action inside a card. |
| `TextButton` | Small, low-key actions like "Forgot password?" or "Skip". |
| `IconButton` | Always with a `tooltip`, which screen readers also read. |

All buttons are at least 48 px tall.

## Shared widgets (`lib/widgets/ui/`)

- `Skeleton`: shimmer placeholders for first loads (feed card, list tile, grid cell).
- `FadeInImageBytes`: a photo that fades in with a fixed aspect ratio, so lists never jump.
- `StateView`: one look for empty, error and offline states.
- `Pressable`: a card that shrinks to 0.97 with a light tap feel when pressed.

All of them show the final state at once when the phone asks for fewer animations.
