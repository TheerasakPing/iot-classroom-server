# Skill: improve-architecture
Codebase dependency and modular architecture boundaries analyzer.

## Directives:
- Avoid circular dependencies at all cost.
- Restructure deep nesting into clean, composable submodules.
- Audit file sizes and split modules exceeding 300 lines of code.
- Enforce strict inward dependency layers (Presentation -> Application -> Domain -> Infra).
