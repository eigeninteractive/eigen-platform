import type { GameModule, JsonObject } from "@eigeninteractive/rules";

// Parse one key at a time so an obsolete value never invalidates another
// setting. Only declared fields may reach the merge or the wire.
export function parsePreferences(module: GameModule, values: JsonObject) {
  const schema = module.preferences?.["~standard"];
  if (!schema) return undefined;
  const defaults = schema.validate({});
  if (defaults instanceof Promise || defaults.issues) throw new Error("Preferences require synchronous defaults");
  const changes: JsonObject = {};
  for (const key of Object.keys(defaults.value)) {
    if (!Object.hasOwn(values, key)) continue;
    const value = values[key];
    if (typeof value !== "boolean" && typeof value !== "string" && typeof value !== "number") continue;
    const parsed = schema.validate({ [key]: value });
    if (!(parsed instanceof Promise) && !parsed.issues && parsed.value[key] === value) changes[key] = value;
  }
  return { changes, values: { ...defaults.value, ...changes } };
}
