# Lumie night design system

This document is the implementation contract for Lumie's centralized visual
language. The source reference is `referenceImages/lumie-night-system.png`.

## Source of truth

UI code imports `lib/design_system/lumie_design_system.dart`. Feature screens
must not create parallel palettes, typography scales, radius scales, or button
styles. If the system lacks a needed role, extend and document the system
before using that role in a feature.

## Approved foundations

- Color: Night `#241C32`, Surface `#332840`, Raised purple `#47365D`,
  Lavender `#B69BE8`, Moonlight `#F2EAFA`, Starlight `#FFE58C`, Soft mint
  `#CDEBDE`, and Soft peach `#F6D6C9`.
- Type: Fredoka Medium for display/title; Nunito Regular/Semibold for body,
  actions, and labels.
- Type sizes: `32/38` display, `24/30` title, `16/24` body, `16/20` action,
  and `14/20` label.
- Shape: 28px card radius, 16px control radius, 52px control height, and fully
  rounded labels with at least a 44px target.
- Spacing: 4, 8, 12, 16, 24, and 32.
- Icons: rounded outline icons; selected states may use the filled companion.
- Imagery: soft-clay Lumie artwork with a matte finish and gentle expression.

## Component rules

- Night is the page foundation; Surface is the ordinary card/input layer;
  Raised purple marks selection or stronger tonal elevation.
- Starlight is reserved for the single primary action in a region.
- Secondary actions use lavender text or outlines. Text-only actions are
  lower priority.
- Cards represent one coherent item or task. Headings and explanatory copy do
  not need a card merely for decoration.
- Positive feedback uses Soft mint; Soft peach is a supporting accent.
- Top-level reader navigation has four destinations: Home, Library, Growth,
  and Profile. Practice remains attached to stories and is not a standalone
  tab.
- Story, feeling-check, and practice flows remain focused full-screen routes
  without bottom navigation.

## Migration policy

Existing screens are migrated one at a time. A screen migration must preserve
its behavior and states, replace feature-local visual constants with design
system tokens, and promote repeated UI into shared components when useful.
Unrelated screens should not be restyled opportunistically.

## Open roles

The reference does not yet specify destructive/error colors, secondary-text
opacity, responsive breakpoints, or all pressed/hover/focus states. The theme
contains an explicitly provisional accessible error pair. Other unresolved
roles must be documented rather than guessed silently.
