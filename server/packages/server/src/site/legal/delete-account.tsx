/**
 * Default account-deletion instructions.
 *
 * A neutral starting template, NOT legal advice. This page exists to satisfy
 * app-store requirements for a publicly reachable account-deletion route, so
 * keep it reachable without signing in, and keep the email fallback: a user who
 * has already uninstalled the app cannot follow the in-app steps.
 *
 * The steps below match the reference Flutter shell, where "Delete Account" is
 * a standalone tile at the bottom of Settings opening a confirmation dialog. If
 * your app puts it elsewhere, pass your own fragment as
 * `site.legal.deleteAccount`; a wrong path here is an app-store rejection.
 */

import type { LegalProps } from "./props.js";

export function DeleteAccount({ appName, operator }: LegalProps) {
  const mailto = `mailto:${operator.contactEmail}`;
  return (
    <>
      <h1>Delete Your Account</h1>
      <p class="meta">Effective {operator.effectiveDate}</p>

      <p class="lead">You can permanently delete your {appName} account and its associated data at any time, from inside the app.</p>

      <h2>Steps</h2>
      <ol>
        <li>Open {appName} and make sure you are signed in.</li>
        <li>
          Go to <strong>Settings</strong>.
        </li>
        <li>
          Scroll to the bottom and tap <strong>Delete Account</strong>.
        </li>
        <li>Confirm in the dialog that appears.</li>
      </ol>
      <p>Deletion cannot be undone. You will be signed out on every device once it completes.</p>

      <h2>If you no longer have the app</h2>
      <p>
        If you have already uninstalled {appName} and cannot sign in, email <a href={mailto}>{operator.contactEmail}</a>. We need to verify that the account belongs to you before we can delete it. Never send passwords or sign-in codes.
      </p>

      <h2>What is deleted</h2>
      <ul>
        <li>Your profile, including your display name and profile image.</li>
        <li>Your authentication record, so the account can no longer be signed in to.</li>
        <li>Your device registrations, ending all notifications.</li>
        <li>Your friend connections and any pending requests.</li>
        <li>Your ratings and rating history.</li>
      </ul>

      <h2>What is retained</h2>
      <p>Other players keep their game history and ratings. If you made purchases, we retain transaction records without the link to your account to prevent duplicate claims and resolve disputes. Manage any subscriptions with your payment provider.</p>

      <h2>Games in progress</h2>
      <p>You lose access to games in progress and may forfeit your seat. Other players may continue playing.</p>

      <h2>Questions</h2>
      <p>
        If anything here is unclear, contact {operator.name} at <a href={mailto}>{operator.contactEmail}</a>.
      </p>
    </>
  );
}
