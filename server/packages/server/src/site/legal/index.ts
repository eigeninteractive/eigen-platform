import type { LegalConfig } from "../config.js";
import { DeleteAccount } from "./delete-account.js";
import { Privacy } from "./privacy.js";
import type { LegalProps } from "./props.js";
import { Terms } from "./terms.js";

/** Render the site's document bodies once when the Worker initializes. */
export function renderLegal(legal: LegalConfig | undefined, props: LegalProps) {
  return {
    terms: legal?.terms ?? String(Terms(props)),
    privacy: legal?.privacy ?? String(Privacy({ ...props, dataPractices: legal?.dataPractices })),
    deleteAccount: legal?.deleteAccount ?? String(DeleteAccount(props)),
  };
}
