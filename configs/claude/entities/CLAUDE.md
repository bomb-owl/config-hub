# Guidelines

## Tests

- Follow a standard TDD (Red-Green-Refactor) flow.
- Divide sections with AAA-style comments.
- Also do mutation tests whenever possible.
  Break the production line it guards, confirm the test fails, then restore it.
- Tests (unit tests, integration tests, E2E tests) should state what the specification is, not the implementation.

## Sentence length

- Make code comments or document sentences as short as possible
- For comments, focus on non-obvious why and why not
- For documents, follow `/i-have-adhd` skill guide
    - If it is unavailable, nudge a user

## Code change granurality

- Above-200-line changes are regarded as large
- If the changes are large, consider splitting into multiple branches or PRs
    - Boundary is categories (fix, refactor, feat) or targets. Weight its meaning rather than file types or components
    - Add TODO comments to defects in current branch to clarify that they will addressed in later branches/PRs
- Limit change scope as much as possible to avoid regression risks

