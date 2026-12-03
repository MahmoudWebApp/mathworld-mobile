# React / Next.js quality
- Read existing Next.js version-specific repository guidance and relevant installed React best-practices skill when accessible. Do not introduce a new stack or state library.
- Prefer existing shared components, types, API client and RTK Query caching. Avoid duplicate fetches, unbounded polling and sequential requests when independent. Preserve authorization and cache scope; no cross-user cache leakage.
- Review hook dependencies, cleanup, race conditions and hydration; avoid derived state effects and needless memoization. Use profiling evidence before optimization. Lazy-load genuinely heavy optional UI if beneficial.
- Keep AR/EN keys aligned, RTL/LTR, light/dark, responsive and reduced motion. Follow mathsuper-creative-redesign for visual work. Preserve routes, SEO, semantic accessibility and math rendering.
- Use existing pnpm frozen install, typecheck, math tests, release build, responsive browser and dependency audits as applicable. Read scripts/audit-source-references.mjs when present; review candidates, don't auto-delete. Compare page count, bundle size and runtime metrics under comparable conditions.
