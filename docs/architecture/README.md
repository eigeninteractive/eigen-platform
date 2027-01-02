# EigenInteractive architecture

These records are the normative design input for the platform. Runtime code is not a
substitute for them: if implementation and an accepted record disagree, either
the implementation is wrong or the record must be superseded explicitly.

| Record                                           | Status   | Subject                                                                    |
| ------------------------------------------------ | -------- | -------------------------------------------------------------------------- |
| [0000](0000-monorepo-import.md)                  | Accepted | History-preserving monorepo import                                         |
| [0001](0001-product-and-modules.md)              | Accepted | Product scope and module boundaries                                        |
| [0002](0002-platform-invariants.md)              | Accepted | Non-negotiable platform invariants                                         |
| [0003](0003-protocol-and-capabilities.md)        | Accepted | Protocol envelopes, errors, and capabilities                               |
| [0004](0004-command-identity.md)                 | Accepted | Mutation identity and canonical fingerprints                               |
| [0005](0005-game-definition.md)                  | Accepted | Authoritative game definition and creation policy                          |
| [0006](0006-portable-schema-profile.md)          | Accepted | Portable JSON Schema profile                                               |
| [0007](0007-replay-retention-privacy.md)         | Accepted | Replay fidelity, retention, and privacy                                    |
| [0008](0008-client-coordinator.md)               | Accepted | Serialized client coordinator                                              |
| [0009](0009-compatibility-simplifications.md)    | Accepted | Contiguous versions and simplified correctness model                       |
| [0010](0010-platform-cutover.md)                 | Accepted | Complete the monorepo cutover and archive predecessor repositories         |
| [0011](0011-commerce-entitlements-and-access.md) | Accepted | Commerce, entitlements, fixed access capabilities, and optional limits     |
| [0012](0012-offline-play.md)                     | Accepted | Offline play against local bots with lazy import                           |
| [0013](0013-device-replica-and-sync.md)          | Accepted | Device replica of the read model, and one sync pass                        |
| [0014](0014-web-application-shell.md)            | Accepted | The web application shell: precache, updates, browser storage, and sign-in |
| [0015](0015-better-auth.md)                      | Accepted | Per-game identity, sessions, guest upgrades and development                |

The machine-readable contract is generated, not hand-written: the HTTP surface as OpenAPI 3.1 (`server/packages/server/openapi.json`) from the Zod schemas in `routes/wire.ts`, and each game's payload schemas as `game-contract.json` from its TypeScript rules.
See [compatibility](../../web/docs/reference/compatibility.md) for release guarantees and [operations](../operations/releases.md) for publication and recovery.

## Status meanings

- **Proposed**: concrete enough to review, but not authority for a destructive
  or externally visible implementation.
- **Accepted**: the implementation must conform or replace the record with a
  new accepted decision.
- **Superseded**: retained for history; its replacement is named at the top.

Records use normative words (`MUST`, `SHOULD`, `MAY`) as requirements, not as
general emphasis.
