# Contributing

Thanks for contributing to `ex_linear`.

## Development Setup

```bash
mix deps.get
mix ci.fast
```

## Pull Request Expectations

- Keep changes scoped and focused.
- Add or update tests for behavioral changes.
- Keep formatting and lint checks passing.
- Update docs/changelog for user-facing changes.

## Quality Gate

Before opening a PR, run:

```bash
mix ci.fast
```

For release-critical or dependency changes, also run:

```bash
mix ci
```

## Commit Guidance

- Use clear, imperative commit messages.
- Prefer small commits grouped by concern.
- Avoid mixing refactors with feature changes unless required.
