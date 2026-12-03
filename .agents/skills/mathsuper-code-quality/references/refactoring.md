# Refactoring and incremental debt
1. Identify a concrete issue, its consumers, risk and existing tests. Record baseline and desired observable behavior.
2. Choose the smallest safe change. Add or strengthen characterization tests when behavior is not covered. Prefer one cohesive change over unrelated edits.
3. Check references (AST, text paths, dynamic lookups, DI, reflection, framework conventions, generated files, tests, public assets and external consumers). A static report is candidate evidence, not authorization.
4. Remove replaced code only after confirming the canonical replacement and regression coverage; retain necessary compatibility paths and inactive features. For package removal verify manifests and lockfiles, transitive edges and frozen install; use actual package manager resolution when possible.
5. Compare exact diff and test results. Track unresolved debt with evidence, impact, risk and next action in existing PR/handoff. No churn for style-only debt, no automatic rewrites.
6. Weekly audit only new debt since last verified commit; monthly prioritize measured bottlenecks over cosmetic cleanup. If nothing changed, say so and stop.
