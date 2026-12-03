# Security and dependency review
- Verify authorization server-side; preserve public/student/admin boundaries, Free/Premium restrictions, validation, ownership and safe error messages.
- Never expose secrets or production data. Use fixtures or disposable CI services; no production database probes without scope approval.
- Use existing dependency/security audits. Inspect actual advisories and affected dependency paths; prefer minimal supported fixes, lockfile reproducibility and full regression tests. Do not hide findings, weaken gates or upgrade unrelated packages.
- Treat client-side hiding as UX, not access control. Check untrusted input, URL/redirect safety, injection risks, PII logging, cache isolation and export permissions when relevant.
- Distinguish development vs production advisory exposure; report exact verified result and scope, not absolute security guarantees.
