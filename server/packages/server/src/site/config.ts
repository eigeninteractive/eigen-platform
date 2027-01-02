/**
 * Public configuration types for the game's web surface, kept beside the code
 * that renders it. `engine.ts` re-exports them, so an implementor still imports
 * everything from `@eigeninteractive/server`.
 */

/** The legal entity publishing the game. Required whenever `site` is present:
 * the default legal documents take it as a prop and cannot render without it. */
export interface OperatorConfig {
  /** Legal entity name. Also the page footers' copyright holder. */
  name: string;
  /** Governing jurisdiction, e.g. `India`. */
  jurisdiction: string;
  /** Support and privacy contact address. */
  contactEmail: string;
  /** Effective date of the legal documents, as displayed. A plain string, not a
   * Date, since it is prose and its format is the operator's choice. */
  effectiveDate: string;
}

/** Optional trusted HTML body fragments for the site's default pages.
 * The Worker supplies the page layout, styles and footer. */
export interface LegalConfig {
  terms?: string;
  privacy?: string;
  /** Plain-text disclosures added to the default privacy policy. Ignored when privacy is replaced. */
  dataPractices?: readonly string[];
  deleteAccount?: string;
}

/** The credit line in every page footer. Set `site.madeByCredit` to your own
 * string, or to `null` to drop it.
 *
 * The footer links whichever part of the line reads `EigenInteractive`, so a
 * custom credit that names the engine gets the link too, and one that does not
 * renders as plain text rather than pointing somewhere it never mentioned. */
export const DEFAULT_CREDIT = "Built with EigenInteractive";

/** The linked span inside {@link DEFAULT_CREDIT}, and its destination. */
export const CREDIT_BRAND = "EigenInteractive";
export const CREDIT_URL = "https://eigeninteractive.com";

/** The public web surface a deployed game serves on its own host: download page,
 * legal documents, and the crawler files. Absent → none of it is mounted and
 * the worker stays API-only.
 *
 * The scaffold reserves these paths for the Worker with Static Assets'
 * `run_worker_first`; customize legal prose through this typed config. */
export interface SiteConfig {
  /** Public game name in titles and OG tags. Defaults to `appName`. */
  name?: string;
  /** One-sentence hook. The meta description and OG description. */
  tagline: string;
  /** Longer download-page prose. Defaults to `tagline`. */
  description?: string;
  /** Hex accent colour, e.g. `#1a237e`. Also the `theme-color`. */
  primaryColor: string;
  /** Filenames under `public/screenshots/`, shown as a scrolling strip. */
  screenshots?: string[];
  /** Path under `public/` to the 1200x630 OG image. Defaults to
   * `/og-image.png`, the name the
   * {@link https://eigeninteractive.com/docs/ship-it/branding | branding guide}
   * prescribes for the Flutter app's own share card: one image, both
   * surfaces. The engine never generates images. */
  ogImage?: string;
  /** Footer credit line. Defaults to “Built with EigenInteractive”. Use `null` to remove it. */
  madeByCredit?: string | null;
  operator: OperatorConfig;
  /** Optional trusted HTML fragment replacing the default support content. */
  supportHtml?: string;
  legal?: LegalConfig;
}

/** {@link SiteConfig} with every default applied and every legal document
 * already rendered to an HTML fragment: what the routes see. Rendering happens
 * once, at startup, so a request never builds prose. */
export interface ResolvedSite {
  name: string;
  tagline: string;
  description: string;
  primaryColor: string;
  screenshots: string[];
  ogImage: string;
  madeByCredit: string | null;
  operator: OperatorConfig;
  supportHtml?: string;
  legal: { terms: string; privacy: string; deleteAccount: string };
}
