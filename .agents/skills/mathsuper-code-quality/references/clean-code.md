# Clean code
- Search for existing implementations before adding functions, components or services. Reuse the canonical implementation for the same responsibility, preserving context-specific behavior.
- Prefer descriptive names, small cohesive functions, explicit types/contracts, early returns, and simple data flow. Separate UI, business rules and transport at existing boundaries; avoid speculative layers and generic factories.
- Remove confirmed unused locals/imports/private fields and redundant unreachable branches. Keep meaningful comments explaining why; update stale comments. Never remove a feature just because its use is not obvious.
- Keep source, tests, translations and styles aligned; do not copy large sections between routes. Preserve RTL, accessibility and semantic status colors.
- No arbitrary file-length or line-count quotas; quality is clarity and behavior, not fewer lines alone.
