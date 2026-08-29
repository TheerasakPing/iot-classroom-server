# Skill: review
Unified plan/code review loop with severity gating.

## 1. Detect Mode
- `/review plan` or `/review code` — explicit override.
- Plan file exists (non-.done.md) + no commits beyond main → **plan mode**.
- `git diff main...HEAD` produces output → **code mode**.
- Ambiguous → ask: "Reviewing the plan or the code?"

## 2. Panel Assembly
| Signal | Reviewer added |
|---|---|
| Architecture / DI / new modules | architect-reviewer |
| AGENTS.md / config.toml / skills | codex-specialist |
| Auth / tokens / secrets | security-auditor |
| UI / CSS / accessibility | ui-designer / design-reviewer |

## 3. Severity Loop
- Default cap: 3 rounds. "thorough" → 5, "quick" → 1.
- Gate: plan mode = P2 | code mode = P3. "strict" → P1.
- Fix P0..P{gate} immediately. Commit: `fix: address R{N} review findings`.
- Record below-gate findings (Deferred Findings / gh issue / .branch-context.md).
- Terminal P3 sweep (code mode): apply nits → commit → validate → do NOT re-dispatch.

## 4. Summary
```
Review Summary
───────────────────────────────────────
Mode:      plan | code
Target:    <file or diff summary>
Rounds:    <N of cap>
Gate:      P<N>
│ Round │ P0 │ P1 │ P2 │ P3+ │ Fixed │ Recorded │
Verdict:   APPROVE | ESCALATE
```

## Guardrails
- Hard max 5 rounds. Never auto-merge or auto-approve.
- Never modify protected files (see AGENTS.md).
