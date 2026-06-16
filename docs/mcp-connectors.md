# MCP connectors

MCP (Model Context Protocol) servers give Claude Code tools to act in external services —
generate images, post to a calendar, query a CRM, deploy a project. They connect via
account authorization (usually a browser OAuth flow), not by copying files.

> **None of these are required.** The kit works with zero connectors. Add only the ones
> you'll actually use. Each connector grants Claude tools that act on a real account — so
> treat every one as a permission decision, not a default.

> **Least privilege, always.**
> - Connect with the **narrowest scope** the service offers.
> - Prefer a **test / sandbox / secondary account** over your primary, especially for
>   payments and email, while you learn what the tools do.
> - **Never paste tokens or secrets into `settings.json` or any skill.** Authorization
>   happens in the provider's own flow; the credential lives in the connector, not your repo.
> - Review what tool calls do before approving them in auto-accept modes.

## How connecting works (general shape)

Most remote connectors follow the same flow:

1. Add/enable the connector in your Claude client (desktop app, web, or via your MCP config).
2. Claude triggers an **authenticate** step — you're sent to the provider in a browser.
3. You approve the requested scopes. The provider hands back a token to the connector.
4. The connector's tools become available to the session.

Exact UI differs by client and changes over time — follow the in-app prompts and the
provider's current docs rather than a fixed click-path.

## Tier 1 — lower risk (creative / build tooling)

These act on creative assets or your own project infrastructure. Lower blast radius.

| Connector | What it does | Scope notes |
|-----------|--------------|-------------|
| Higgsfield | Image / video / audio generation | Creative output; spends credits. Watch your balance. |
| Canva | Branded designs, social cards, dashboards | Designs land in your Canva for editing. |
| Vercel | Deploys, env, logs, project management | Can deploy to production — review deploy actions. Scope to the right team/project. |

## Tier 2 — higher risk (broad account access)

These read and write real accounts: email, calendar, files, payments, CRM. Connect
deliberately, scope tightly, and consider a test account first.

| Connector | What it does | Why higher risk |
|-----------|--------------|-----------------|
| Gmail | Read/send/manage email | Full mailbox access. Sending email is outward-facing and hard to undo. |
| Google Calendar | Read/create/modify events | Can create/cancel real meetings. |
| Google Drive | Read/manage files | Broad document access. |
| Stripe | Payments, customers, invoices | **Financial.** Use restricted keys / test mode. Highest caution. |
| WordPress.com | Publish/manage posts | Publishing is public and outward-facing. |
| Small-business connectors (HubSpot, QuickBooks, Square, PayPal, MS365, Slack, DocuSign) | CRM, accounting, payments, messaging, e-signature | Each touches real business/customer/financial data. Connect one at a time, only as needed by the `small-business` plugin workflows. |

## Recommendations

- Start with **zero**. Add a Tier 1 connector when a task actually needs it.
- Before any Tier 2 connector, ask: *do I want Claude able to act on this account?* If
  unsure, use a sandbox account or skip it.
- For payments (Stripe, Square, PayPal), use **test mode / restricted keys** until you're
  confident.
- Periodically review connected apps in each provider's security settings and revoke what
  you no longer use.

## Note on peer agents

Codex CLI and Gemini CLI are **not** MCP connectors — they're command-line tools on your
PATH. See `docs/peer-agents.md`.
