# Definition of done / review checklist
- [ ] Read AGENTS.md, repository skill, platform reference and any applicable available external/design/bank skills; list actual skills read.
- [ ] Verified baseline, exact scope and prior handoff; reused canonical code before writing new code.
- [ ] Minimal change; reviewed dead code, duplication, styles/assets/translations and dependencies in touched area; evidence for any removal.
- [ ] Contracts, authorization, math/content quality, UX and cross-platform parity preserved; no unrelated edits or data writes.
- [ ] Reviewed actual diff, no new avoidable diagnostics, no suppressed tests or security gates.
- [ ] Relevant build, analyzer/typecheck, regression, security and visual/device tests executed; report passed/failed/skipped/pending separately.
- [ ] Measurements comparable; no unsupported claims of speed, size or visual acceptance.
- [ ] Existing PR/handoff updated with commits, evidence, debt retained and next action; release and destructive operations still require owner approval.

Weekly: compare last accepted SHA, record only changed findings (candidate, evidence, impact, risk, next action); group small safe fixes for separate review. Monthly: review measured architecture/performance/security debt and prioritize the few highest-value items. Avoid recurring full scans when baseline unchanged.
