---
name: mathsuper-code-quality
description: Required continuous code quality, cleanup, refactoring, code review, performance and security workflow for every MathSuper engineering change across Next.js, Flutter and ASP.NET Core. Read before implementing, reviewing or continuing any code task.
---

# MathSuper Continuous Code Quality

Owner principle: الجودة قبل الكمية — improve quality continuously without rushing release or repeatedly reopening completed work.

## Start every task
1. Read repository AGENTS.md and this skill; read the relevant reference files below. Discover and read actually available external skills when relevant (e.g. React best practices, hosting/deployment, PostgreSQL). Never claim an unavailable skill was used. If a user-installed skill cannot be accessed, state that and use this repository's rules.
2. Verify actual branch, base, open PR, latest handoff and CI evidence. Resume the next incomplete task; do not repeat completed audits. Do not change unrelated code or create duplicate plans.
3. Establish scope, expected behavior and existing canonical components/services. Keep the smallest sufficient diff. Before implementing, search for equivalent code and existing conventions. Read the design skill for UI work and applicable content/bank instructions for bank work.

## Continuous cleanup, not periodic rewrites
- Apply KISS, YAGNI and DRY with judgement. Prefer simple existing abstractions; do not extract speculative helpers or merge merely similar behavior.
- When replacing code, check all consumers, remove proven obsolete implementation/imports/styles/translations/assets/dependencies in the same change if safe, and test the remaining path.
- Do not confuse zero static imports with dead code. Check dynamic imports, reflection, DI, routes, generated resources, configuration, tests, feature flags and external/public URLs. Retain dormant features and compatibility aliases unless explicitly approved for removal.
- Refactor touched code only when it improves clarity, removes duplication or fixes a demonstrated problem; preserve behavior. Separate larger/riskier refactors into independently reviewable PRs. No broad formatting churn, unnecessary rewrites, dependency upgrades or new architecture.
- Preserve existing security, math correctness, API contracts, role/entitlement logic, AR/EN RTL/LTR, design identity, accessibility, motion, caching and performance. Use platform-native patterns and shared canonical components per platform.

## Required verification
Use existing CI, not duplicate workflows. Compare against the actual accepted baseline. Fix new compiler/linter/analyzer errors and warnings introduced by the change; track existing findings separately, never suppress or disable a check to pass. Test affected flows plus regression coverage. For UI changes verify representative before/after views and interaction in both locales/themes and supported sizes; for performance claims use comparable measurements. Never infer faster runtime from removed lines or a single build time. Do not claim a test passed if it was skipped or still running.

## Scope and release gates
Work on short-lived review branches from current main; preserve accepted work. No merge, production deployment, signed release, destructive operations, paid services, live database/Aiven or bank edits without the relevant explicit owner approval. Tests use fixtures or disposable CI data. Keep credentials private. Never delete existing branches outside approved scope.

## Cadence
Every task: targeted cleanup and code review. Every PR: review exact diff, security and regression gates. Weekly: read-only incremental debt audit against last accepted baseline (new candidates, regressions, dependencies, duplication); propose only evidenced fixes. Monthly: review architecture/performance using measured bottlenecks and prioritized debt. No automatic deletion, merge or publication; no repeat audit if inputs unchanged. Use existing infrastructure and free tooling; add no paid or heavyweight scan without approval.

## Required references
- [Clean code](references/clean-code.md)
- [Refactoring and debt](references/refactoring.md)
- [React / Next.js](references/react-nextjs.md) for Web
- [Flutter](references/flutter.md) for mobile
- [.NET](references/dotnet.md) for Backend
- [Security](references/security.md)
- [Review checklist](references/review-checklist.md)

End each engineering batch with the actual skills read, exact changed files/commits/PR, evidence of cleanup and tests, retained candidates and reasons, measurable results or limitations, approval status, and the next incomplete task. Record durable decisions in existing handoff/PR, not a new duplicate report.
