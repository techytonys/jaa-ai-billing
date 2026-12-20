# jaa-ai-billing

Bills members of the Home Business Community forum (forum.justaskaria.com)
for Discourse AI composer-helper use, at actual Muse Wonder cost + 50%,
through Just Ask Aria's existing Stripe account.

## How it works

- Usage source: discourse-ai's own `AiApiAuditLog` rows for the composer
  helper (`feature_name = "ai_helper"`, successful responses only).
- Rates (mirroring Tony's Thread Lytics AI billing): Muse Wonder raw
  cost at Meta's published Standard rates — input $4.00 / 1M tokens,
  cached input $0.20 / 1M, output $20.00 / 1M — times 1.5 markup.
- Each member's unpaid balance is everything since their paid-through
  marker (user custom field `jaa_ai_paid_through`).
- Members see **AI Usage** under their account preferences
  (`/u/:username/preferences/ai-usage`): "AI usage due: $X.XX" and a Pay
  button. Balances under Stripe's $0.50 minimum keep accruing; the page
  explains why Pay is unavailable.
- Pay calls the `forum-ai-pay` Supabase edge function (shared secret in
  the `jaa_ai_billing_secret` site setting + Supabase secrets), which
  creates a Stripe Checkout session on the existing live account and,
  on the member's return, verifies the session with Stripe, records the
  paid charge in `forum_ai_charges`, and emails the receipt from
  hello@justaskaria.com (Resend). No Stripe webhook endpoint is used.
- Pause: when a member's unpaid balance exceeds
  `jaa_ai_pause_threshold_usd` (default $5.00, one site setting), the AI
  helper is blocked for them (403 via discourse-ai's own access guard)
  until they pay. Staff are exempt.

## Settings

- `jaa_ai_billing_enabled` — master switch.
- `jaa_ai_pause_threshold_usd` — the pause threshold (string, USD).
- `jaa_ai_billing_endpoint` — the forum-ai-pay edge function URL.
- `jaa_ai_billing_secret` — shared secret (secret setting; never in code).

## Install

Standard Discourse plugin: add the clone line to `containers/app.yml`
`after_code` hooks and rebuild.

```
- git clone https://github.com/techytonys/jaa-ai-billing.git
```

Rollback: remove the clone line and rebuild.
