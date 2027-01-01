/**
 * The twin-drift suite: every JSON fixture under src/module/fixtures/ runs
 * against the TS rules unit here, and against the Dart `GameRules` twin in
 * the client repo's CI: one recorded behavior, two implementations.
 */

import { readFileSync } from "node:fs";
import { fileURLToPath } from "node:url";
import { transcriptFixtureCase, twinFixtureTests } from "@eigeninteractive/testkit";
import { expect, it } from "vitest";
import gameModule from "../../src/module/index.js";
import { rulesV1 } from "../../src/module/v1.js";

twinFixtureTests(gameModule, new URL("../../src/module/fixtures/", import.meta.url));

it("records each private view and a reproducible bot reply", () => {
  const fixture = transcriptFixtureCase(rulesV1, {
    name: "A hidden throw followed by a seeded bot response",
    playerCount: 2,
    seed: "rps",
    config: { targetWins: 1 },
    transitions: [
      { kind: "game", playerIndex: 0, data: { move: "paper" } },
      { kind: "bot", playerIndex: 1, username: "rps-random" },
    ],
  });
  const recorded = new URL("../../src/module/fixtures/v1/hidden.json", import.meta.url);
  expect(JSON.parse(readFileSync(fileURLToPath(recorded.href), "utf8")).cases).toEqual([fixture]);
});
