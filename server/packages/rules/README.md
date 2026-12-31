# <img src="https://eigeninteractive.com/brand/favicon-32.png" width="16" align="top"> @eigeninteractive/rules

The game-rules contract for the
[EigenInteractive engine](https://eigeninteractive.com), a server-authoritative
engine for turn-based multiplayer games.

This package provides the rules types and decision helpers without engine
dependencies. Declare each version's schemas, transitions, observations and
creation settings on its `GameRules` unit.

```ts
import type { GameModule, GameRules, Envelope } from "@eigeninteractive/rules";

export default { versions: { 1: rulesV1 } } satisfies GameModule;
```

## Documentation

Full documentation: **<https://eigeninteractive.com/docs/build-a-game/the-contract>**

- [Quickstart](https://eigeninteractive.com/docs/getting-started/quickstart)
- [Rules API reference](https://eigeninteractive.com/docs/reference/typescript/rules)
- [For agents: llms.txt](https://eigeninteractive.com/llms.txt)

## License

MIT © EigenInteractive
