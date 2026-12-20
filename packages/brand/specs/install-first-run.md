# Install and first-run copy

Source of truth for the strings below. kwatch-core (Go, chart) and kwatch-web
(`apps/web/public/kwatch.sh`) copy them verbatim. Voice follows
`MESSAGING.md`: calm, cause first, then the fix. Never "agent"; never
"trial"; no prices. Installer lines keep the existing prefix style (one
leading emoji per line, as in `kwatch.sh` today); product, chart and
dashboard strings have no emoji. `<docs>` is a placeholder for the final
docs.kwatch.dev URL; core and docs fill it in and confirm each page exists.

Placeholders: `{n}` number, `{x}` value, `{reason}` short cause from the
failing call. Keep every string on one line unless marked.

## 1. Installer (kwatch.sh)

### 1a. Install method

Shown only on a fresh install, only when `helm` is on PATH. Existing
installs silently keep their method. Interactive menu, same selector as
other prompts; default is 1.

- Title: `📦 How should kwatch be installed?`
- Option 1: `Helm (recommended)`
- Option 2: `kubectl manifests`
- Echo after choice: `📦 Installing with Helm.` / `📦 Installing with kubectl manifests.`

Configure menu entry (only for kubectl-manifest installs, only when `helm`
is on PATH):

- Menu label: `⎈ Switch to Helm`
- Confirm: `Switch this install to Helm? kwatch keeps its settings and state, and restarts once.`
- Confirm choices: `Switch` / `Cancel`
- Done: `✅ kwatch is now managed by Helm.`
- Cancel: `↩️ Nothing was changed.`

Copy rule: never say "recommended because"; the label is enough.

### 1b. Cluster sizing

One info line after counting. Tiers by pods: <=3k 512Mi, 3-8k 768Mi, 8-15k
1Gi, 15-30k 1.5Gi, >30k 2Gi.

- Info: `📏 Found {pods} pods on {nodes} nodes. Memory limit set to {x}.`
- Over 30k (warning, after the info line):
  `⚠️ Clusters this large can need more than 2Gi. Watch kwatch's memory after install, and raise the limit if it restarts.`
- Count failed (no list permission): `ℹ️ Cannot count pods; using the default memory limit of 512Mi.`

### 1c. Alert destination (final required step)

Runs last, after kwatch is running. Title: `📣 Where should kwatch send alerts?`

- Choice 1: `Add an alert destination now`
- Choice 2: `Later`
- Choice 1 leads into the existing provider menu. On Community only one
  channel is allowed; the existing Pro nudge text is unchanged.

"Later" warning (warn style, two lines):

- `⚠️ No alert destination is set. kwatch is watching, but no alert will reach you.`
- `  Add one any time: run this installer again and choose "Edit notification providers".`

Test alert after a destination is saved (automatic, no prompt):

- Sending: `📨 Sending a test alert to {provider}...`
- Sent: `✅ Test alert sent to {provider}. Check the channel.`
- Failed: `⚠️ Test alert to {provider} failed: {reason}. Fix the setting under "Edit notification providers" and run the test again.`

Reasons are the provider's own short error (for example `401 unauthorized`,
`channel not found`, `connection timed out`); never paraphrase them into
guesses.

### 1d. NetworkPolicy

Detection: CNI enforces NetworkPolicy (e.g. Cilium, Calico) or not (e.g.
flannel, kindnet).

- Enforcing, prompt: `🛡️ This cluster enforces NetworkPolicy. Let kwatch reach the API server and your alert destinations?`
- Enforcing, choices: `Yes, allow these (recommended)` / `No, I will add rules myself`
- Enforcing, after yes: `🛡️ NetworkPolicy created: kwatch can reach the API server and your alert destinations.`
- Enforcing, after no: `ℹ️ No rules added. kwatch cannot send alerts until you allow its egress. <docs>/network-policy`
- Not enforcing, info (no prompt): `ℹ️ This cluster does not enforce NetworkPolicy, so kwatch's policy is left off.`
- Unknown: `ℹ️ Cannot tell if NetworkPolicy is enforced; leaving kwatch's policy off. Turn it on under "Edit settings" if you need it.`

### 1e. No default StorageClass

Short post-install hint; the existing choice prompt stays as is.

- Hint: `ℹ️ No default StorageClass: kwatch is using an emptyDir, so incident history resets when the Pod moves. Set a default StorageClass and re-run the installer to keep it.`
- If the user picked an explicit class: no hint.

## 2. Product (kwatch Go)

When no destination is configured, at startup and once every 24h while true:

- Kubernetes Event on the kwatch Deployment: type `Warning`, reason
  `NoAlertDestination`, message:
  `No alert destination is configured, so no alert will be delivered. Add one: <docs>/providers`
- Status field `alerting`: value `none_configured`. Human label in the
  status output, dashboard and `/status`: `Alerting: no destination`.
  When configured the value stays the provider name(s) list; no other
  new states.
- Startup log (existing warning, align text): `no alert destination configured; alerts will not be delivered`
- Dashboard banner (top of every page, text only, dismissible only by
  fixing it; Signal not used, uses the degraded status colour inside an
  alert): 
  - Title: `No alert destination`
  - Body: `kwatch is watching your cluster, but no alert will reach you. Add a destination to start receiving them.`
  - Action: `Add a destination` (links to the providers page)
  - Accessibility: `role="status"`, the title is the first text read, the
    action is a real link, colour is never the only signal.

## 3. Chart

One-line `fail` messages, each ending in the docs link.

- Empty `apiServerPorts` with networkPolicy enabled:
  `networkPolicy.apiServerPorts is empty, so kwatch could not reach the API server. Set it to your API server port (often 443 or 6443): <docs>/network-policy`
- `networkPolicy.allowDefaults=false` with no rules:
  `networkPolicy.allowDefaults is false and no rules are set, so kwatch would have no network access. Add egress rules or set allowDefaults to true: <docs>/network-policy`

NOTES.txt, shown when no provider is configured:

```
No alert destination is configured. kwatch is watching, but no alert will reach you.
Add one: <docs>/providers
```

NOTES.txt when configured: unchanged.

## 4. License prompt notice

One sentence, shown once under the "License / Pro" key prompt, plain text,
no emoji in product; installer may prefix `ℹ️`:

- `kwatch is source available under ELv2, which does not allow bypassing license checks.`

## Notes for engineers

- Dark/light and responsive: strings are text only; banner wraps, action
  stays on its own line under 480px.
- Every string is checked against code before merge: sizing tiers, the
  `none_configured` value, the Event reason and the 24h cadence are the
  contract; change them here first.
- Pro stays free during early access; none of these strings mention price.
