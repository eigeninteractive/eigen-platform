#!/usr/bin/env node

// Keep scaffolding separate from commands run in an existing project.
const [command] = process.argv.splice(2, 1);
switch (command) {
  case "assets":
    await import("./assets.mjs");
    break;
  case "dev":
    await import("./dev.mjs");
    break;
  case "build-service-worker":
    await import("./build-service-worker.mjs");
    break;
  case "check-deploy":
    await import("./check-deploy.mjs");
    break;
  case "enable-firebase":
    await import("./enable-firebase.mjs");
    break;
  default:
    throw new Error("Expected assets, dev, build-service-worker, check-deploy or enable-firebase.");
}
