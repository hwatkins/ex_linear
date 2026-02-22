# Changelog

All notable changes to this project will be documented in this file.

## [0.1.0] - 2026-02-22

### Added

- Initial Hex-ready library structure for `ex_linear`.
- Core GraphQL client (`ExLinear.Client`) with:
  - API key and bearer token auth modes
  - GraphQL and transport error normalization to `%ExLinear.Error{}`
  - Retry behavior for HTTP `429` using `Retry-After`
- Cursor pagination helper (`ExLinear.Pagination`) for connection-style GraphQL responses.
- Typed resource structs with forward-compatible `__info__` unknown-field capture:
  - `ExLinear.Team`
  - `ExLinear.User`
  - `ExLinear.WorkflowState`
  - `ExLinear.Issue`
- Resource modules:
  - `ExLinear.Teams` (`list/2`, `get/2`)
  - `ExLinear.Users` (`me/1`, `list/2`, `get/2`)
  - `ExLinear.WorkflowStates` (`list/3`)
  - `ExLinear.Issues` (`list/3`, `get/2`, `create/2`, `update/3`, `archive/2`, `search/3`)
- CI and release infrastructure:
  - `mix ci` and `mix ci.fast` aliases
  - GitHub Actions workflows for CI and Hex publishing
  - Credo and Dialyzer project configuration
- Test suite for client, pagination, and all first-wave resources.
