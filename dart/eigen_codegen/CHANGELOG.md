# Changelog
## [0.5.0] - 2027-01-02
### Changed
- BREAKING: Generate typed configuration encoders and defaults for empty configurations. Regenerate game payloads with the matching Flutter release.

## [0.4.1] - 2027-01-01
### Added
- Generate typed preferences with defaults, copyWith and shared access for Flutter widgets.

## [0.4.0] - 2026-12-31
### Added
- Generate sealed action variants from discriminated oneOf schemas and validate pattern and multipleOf.

### Changed
- BREAKING: Generate a typed board context for each version. Regenerate with the matching Flutter package and implement the four creation hooks on the rules unit.

## [0.3.0] - 2026-12-29
### Changed
- Require Dart 3.14 for payload generation.

## [0.2.0] - 2026-10-29
### Changed
- The fixtures-output directory is exclusively generated output. Regeneration replaces every file; keep authored fixtures in the server contract.

### Fixed
- Replace the generated fixture directory on regeneration and reject stale extra files in check mode.

## [0.1.3] - 2026-09-13
### Added
- Generate a State payload type per version, and a per-version local rules base (RpsV1LocalRulesBase for a game named Rps) that a game on-device rules unit extends.

## [0.1.2] - 2026-09-09
- Generate public payload classes from root-local `$defs` when draft 2020-12
schemas represent the root as a `$ref`.

## [0.1.1] - 2026-08-21
- Format generated payloads against the package's Dart 3.12 language baseline
instead of the formatter library's moving latest version, keeping generation
deterministic across newer SDK releases.

## [0.1.0] - 2026-08-21
- Initial package: extract the contract payload generator and CLI from
`eigen_flutter`.

[0.5.0]: https://github.com/eigeninteractive/eigen-platform/compare/eigen_codegen-v0.4.1...eigen_codegen-v0.5.0
[0.4.1]: https://github.com/eigeninteractive/eigen-platform/compare/eigen_codegen-v0.4.0...eigen_codegen-v0.4.1
[0.4.0]: https://github.com/eigeninteractive/eigen-platform/compare/eigen_codegen-v0.3.0...eigen_codegen-v0.4.0
[0.3.0]: https://github.com/eigeninteractive/eigen-platform/compare/eigen_codegen-v0.2.0...eigen_codegen-v0.3.0
[0.2.0]: https://github.com/eigeninteractive/eigen-platform/compare/eigen_codegen-v0.1.3...eigen_codegen-v0.2.0
[0.1.3]: https://github.com/eigeninteractive/eigen-platform/compare/eigen_codegen-v0.1.2...eigen_codegen-v0.1.3
[0.1.2]: https://github.com/eigeninteractive/eigen-platform/compare/eigen_codegen-v0.1.1...eigen_codegen-v0.1.2
[0.1.1]: https://github.com/eigeninteractive/eigen-platform/compare/eigen_codegen-v0.1.0...eigen_codegen-v0.1.1
[0.1.0]: https://github.com/eigeninteractive/eigen-platform/tree/eigen_codegen-v0.1.0
