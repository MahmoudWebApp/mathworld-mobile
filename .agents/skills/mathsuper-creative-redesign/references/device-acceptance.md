# M11 — Device and report acceptance, 2026-12-01

## Actual CI evidence and release boundary
Candidate: 3c6135acbf9762289756f31a72a7fc15b8e46921 (PR #137).
Five workflow conclusions successful. Run 46669627886 job 142720968051 passed full Flutter regressions, analyzer and ephemeral signing-certificate verification; signed app job 142726240253 was skipped and no release artifact exists for that run. Separate social-auth Android test job 142720968156 (run 46669627795) built a test APK with social login disabled. This is not a signed production APK or physical-device evidence. Do not distribute that test APK as release or enable Google based on it.

## Offline report-scope audit
Web student navigation links /dashboard/analytics. That route uses GET /users/premium-analytics. Its scope/time filter is enabled only when the journey says LearningSessionsEnabled; otherwise it passes undefined (unfiltered API request). It displays SolvedProblems, TotalProblems, Attempts, CorrectAttempts, AwardedPoints and calculates rounded accuracy. Exports use the corresponding premium-analytics endpoints.
Flutter CurrentGradeReportScreen uses currentGradeReportProvider, GET /users/current-grade-report?allowSharedPractice=true plus trackSelectionProvider in parallel. It checks actor stage, selected TrackId, MetricsScope=CurrentTrack and recognized ProgressScope/HistoryScope; mismatches fail rather than display another track's numbers. It shows Solved, ProblemsCount, Points, Attempts, AccuracyPercent from that response; exports explicitly scoped current-grade-report/export.xlsx or .pdf.
Both home journeys use /users/journey, but mobile has a legacy dashboard fallback and web and mobile have different report endpoints. This proves different request contracts, not that either backend number is wrong. Do not equate current-cycle completion, lifetime attempts, shared-stage practice, track history or time-window analytics. Earlier screenshot 7/142, 70 points, 11 attempts and 72.7% cannot be reconciled against an asynchronous Web screenshot of zeros without matching API responses. No production query, no DB access, no changes to calculation or entitlement.

## Remaining physical acceptance
Use an explicitly approved candidate signed APK on a real device; until then these are pending checks, not results.
- Record candidate commit/version, device model, Android version, logical width, theme, locale, font scale, gesture/three-button navigation. Use test data and redact account information.
- Home/stage/category: check actual progress, resume destination, selected track, free/locked categories, reset confirmation, long labels.
- Solve/result (P0): 320/360/390 logical widths, 1.3x font, both languages/themes; scroll long equation/solution, correct/wrong states, disabled/pending submit, bottom system inset, PDF/Word after correct answer, next/back both reachable.
- Favorites, solved, error notebook: five per page, direct removal confirmation/state, retry, consistent selected scope.
- Badges/rank/challenge/exams/certificates: earned versus locked, actual ranks, red challenge, certificate PDF, no entitlement change.
- Reports: compare same test account, same stage and track, same practice cycle and window; capture both API response field sets and scope markers through approved safe means. Compare display against its own response before comparing surfaces; check math rendering, scoped PDF/Excel, zero versus unknown. Do not access Aiven.
- Settings/account: keyboard/safe area, actual Google sign-in, email verification/recovery, sign-out, language/theme; verify native press and reduced motion and record frame metrics on device.
- No approval by CI alone. Owner approval before main merge, production deploy or final signed release.
