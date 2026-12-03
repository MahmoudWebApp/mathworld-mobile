# ASP.NET Core quality
- Preserve DI lifetimes, public DTOs, routes, auth policies, role/Premium checks, localization and transaction semantics. Do not delete registered/feature-flagged services or public methods solely on static search.
- Review async/cancellation, disposal, HTTP client reuse, exception handling, structured logs and nullability. Remove private fields only when proven unused.
- Prefer measured EF Core query improvements: project only needed fields, avoid N+1 and unbounded reads, paginate, use no-tracking for appropriate read-only queries, preserve consistency and query authorization. Don't parallelize operations on one DbContext or increase pool pressure blindly.
- Use existing Release build, policy/config safety, integration and disposable PostgreSQL tests. No production connection, schema migration, database writes or bank content changes from hygiene work. Preserve offline bank workflow, migrations, embedded content and exports.
- Dependency review includes DI/reflection, build tooling, native libraries, configuration and resource consumers; do not remove packages merely because no using directive exists.
