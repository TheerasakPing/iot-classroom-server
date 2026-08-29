# Skill: diagnose
Disciplined bug & performance regression diagnosis loop.

## Operating Steps:
1. **Reproduce:** Establish a deterministic, isolated reproduction command or test case.
2. **Minimize:** Trim down inputs, variables, and side-effects to find the absolute minimal failing case.
3. **Hypothesize:** Formulate 2-3 logical testable hypotheses for the root cause.
4. **Instrument:** Add verbose telemetry, traces, or debug statements to prove or disprove hypotheses.
5. **Fix:** Apply the minimal surgical change required to address the root cause.
6. **Regression Test:** Run validation suites multiple times to verify no downstream degradation occurs.
