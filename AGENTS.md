# Lumie UI implementation rules

These instructions apply to the entire repository.

- All new or modified presentation UI must reference
  `lib/design_system/lumie_design_system.dart`.
- Do not add new raw colors, font families, type sizes, spacing values, corner
  radii, or control heights to feature UI when a design-system token exists.
- If a required role is missing, add it to the design system and document the
  decision in `docs/design_system.md` before using it in a feature.
- Prefer `Theme.of(context)` and shared Lumie components over feature-local
  component styling.
- Migrate existing screens one at a time. Do not restyle unrelated screens as
  collateral work.
- Keep the reader navigation to Home, Library, Growth, and Profile. Practice
  is accessed through a story and must not be restored as a standalone tab.
- Preserve a minimum 44px interactive target and verify accessible contrast,
  semantics, loading, disabled, error, and selected states.
- Before handing off UI changes, run `flutter analyze` and the relevant widget
  tests. Add a focused test when extending a shared design-system component.
