# Matt Pocock Engineering Guidelines

These rules are enforced dynamically by the **TokClean Optimizer** in your AI workflows.
Reference upstream: https://github.com/mattpocock/skills/tree/main/skills/engineering

## 🛠️ Active Engineering Sub-Modules:
1. **[diagnose](file:///./.skills/diagnose.md)** — Dynamic rule injector sheet.
2. **[grill-with-docs](file:///./.skills/grill-with-docs.md)** — Dynamic rule injector sheet.
3. **[triage](file:///./.skills/triage.md)** — Dynamic rule injector sheet.
4. **[improve-architecture](file:///./.skills/improve-architecture.md)** — Dynamic rule injector sheet.
5. **[tdd](file:///./.skills/tdd.md)** — Dynamic rule injector sheet.
6. **[to-issues](file:///./.skills/to-issues.md)** — Dynamic rule injector sheet.
7. **[to-prd](file:///./.skills/to-prd.md)** — Dynamic rule injector sheet.
8. **[zoom-out](file:///./.skills/zoom-out.md)** — Dynamic rule injector sheet.
9. **[setup-skills](file:///./.skills/setup-skills.md)** — Dynamic rule injector sheet.
10. **[review](file:///./.skills/review.md)** — Dynamic rule injector sheet.

## Core Directives:
- **Zero "any" policy:** Never use `any`. Favor `unknown` with custom guards.
- **TDD first:** Draft specs & verification steps before coding anything.
- **Vertical slices:** Build features incrementally; isolate changes.
