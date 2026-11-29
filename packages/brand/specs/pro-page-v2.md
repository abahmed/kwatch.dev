# Pro page v2 spec (kwatch.dev/pro)

Owner: kwatch-web (`apps/web/src/pages/pro.astro`). Supersedes the layout in `pro-page.md`; copy follows `../MESSAGING.md`. Designer review before merge.

## Goal

A reader who has never run Kubernetes understands, in plain words, what Community gives, what Pro adds, and which one to pick. An expert finds the precise names beside every plain label. Every row comes from the current `pro.astro`; nothing is new.

## Rules applied

- Pro: "free during early access". No prices, no "trial", no limits phrasing, no forecasting words (predict, prevent, anticipate).
- Generic Kubernetes signals only. No tool names.
- Each fact appears once. The cards, the table and the helper do not repeat each other's sentences: cards say outcomes, the table says detail.
- Licenses only through the installer's License / Pro menu.
- Signal appears once per view: only the closing band. Status colours stay out of this page (alerts inside Sample keep their own).
- Say "source available" if the license is mentioned. This page does not mention it.

## Section order

1. Hero. Say what Pro is and offer the key.
2. Two cards, "What each gives you". Outcomes in plain words, 3 lines each.
3. Which one is for me? Three scenarios, each ends in a pick.
4. Compare (`id="compare"`). Sample alerts side by side, then the matrix.
5. Get Pro (`id="get-pro"`). Three steps, installer first.
6. DataFlows (existing component, unchanged).
7. Questions (FAQ, 4 items).
8. Closing CTA band (the one Signal use).

Removed: the standalone "Free during early access" section (the badge and the cards carry it) and the "How the license works" list (moved into FAQ, positive wording).

## Copy

### 1. Hero
- Badge: `Free during early access. No payment details.`
- H1: `Pro shows you<br>the whole story.`
- Lede: `Community tells you what broke and the kind of cause. Pro adds the full chain: who changed what, what else is hit, and the logs that prove it.`
- Primary: `Get a free Pro license` (https://app.kwatch.dev)
- Link: `Already have a key? Add it in the installer` (`#get-pro`)
- Below: `<InstallPath />` unchanged.

### 2. Two cards (Panel tone soft; grid 5fr / 7fr, Pro wider)
Eyebrow: `At a glance`. H2: `Start free. Add the full story when you want it.`

Community, sub `Free forever. No account, no key.`
- `You get told when something breaks, with the type of cause.` (plain)
- `The common failures: crash loops, memory kills, pods that won't start, nodes down.`
- `One alert channel, and one message per problem.`

Pro, sub `Free during early access.`
- `You see the whole chain: the proof, how sure kwatch is, and the command to run.`
- `You see who changed what, which services are affected and the logs behind it.`
- `You send alerts to every channel, routed to the right people, with history to look back on.`

Each Pro line may carry a mono expert tail in text-muted under it, small: `root cause with confidence`, `recent changes, affected services, log excerpts`, `unlimited channels, routing, incident history`.

### 3. Which one is for me? (`h2`: `Which one is for me?`)
Three rows in an uneven grid (4fr label, 8fr answer), each ending with a pill-less text answer in bold:
1. Scenario: `I run one small cluster and just want to know when something breaks.` Answer: `Community is enough.`
2. Scenario: `When it breaks I need to know why, and who changed it, before I touch anything.` Answer: `Pro.`
3. Scenario: `Several people need different alerts, and I want a record of past incidents.` Answer: `Pro.`
Closing line: `Not sure? Start with Community. Add a Pro key later, in the installer.`

### 4. Compare
- Eyebrow: `Compare`. H2: `Community and Pro, side by side`.
- Intro (one line): `Same failure, two messages.`
- Two Sample figures (existing, from `samples.community` / `samples.pro`).
  - Community caption: `Community: what broke, and the type of cause.`
  - Pro caption: `Pro: the proof, who made the change, and the command to run. Added lines: {proExtra}.`
- Matrix below. Reader's key above the table, mono 13px muted: `Plain words first. The exact Kubernetes term is underneath.`

#### Matrix
Columns: What you get | Community | Pro. Legend: `✓` included, `—` not included, text where it differs. The ✓ and — are real glyphs with `aria-label="Included"` / `"Not included"`.
Each row: plain label (16px text), expert term (13px Geist Mono, text-muted, on its own line).

**Know what broke**
| Plain label | Expert term | Community | Pro |
|---|---|---|---|
| Apps that keep crashing or run out of memory | CrashLoopBackOff, OOMKilled, image pull and config errors | ✓ | ✓ |
| Apps that never start or get removed | Pending, Unschedulable, Evicted, Failed, stuck Terminating | ✓ | ✓ |
| Apps that stop answering health checks | Liveness and startup probes | ✓ | ✓ |
| Apps not ready to take traffic | Readiness probe failures | — | ✓ |
| Machines that go down | Node NotReady | ✓ | ✓ plus pressure and draining |
| Apps pushed out or refused | Preemption, admission rejection, grace-period kills, scheduling gates | — | ✓ |
| Updates and scheduled jobs that fail | Stuck rollouts, failed Jobs and CronJobs | — | ✓ |
| Problems with disks, network, certificates and limits | Storage, network, certificates, quota, admission | — | ✓ |
| The cluster itself and custom add-ons | Control plane, custom resources, unusual events | — | ✓ |

**Know why**
| Plain label | Expert term | Community | Pro |
|---|---|---|---|
| The cause of each failure | Root cause | The type of cause | Full proof and confidence |
| One machine behind many failures | Shared-factor cause ("node X explains N failures") | — | ✓ |
| What changed just before, and who did it | Recent changes and who made them | — | ✓ |
| Which services are hit, and the logs | Affected services and log excerpts | — | ✓ |

**Know what to do**
| Plain label | Expert term | Community | Pro |
|---|---|---|---|
| The command to run, and a note when it comes back | Fix commands and recurrence lines | — | ✓ |

**Fewer, better alerts**
| Plain label | Expert term | Community | Pro |
|---|---|---|---|
| Related alerts arrive as one message | One incident per cause | ✓ | ✓ |
| Quiet by default | Noise control and silences | ✓ | ✓ plus flapping control and maintenance windows |

**Send it to the right people**
| Plain label | Expert term | Community | Pro |
|---|---|---|---|
| Where alerts go | Alert channels | 1 | Unlimited |
| Different alerts to different teams | Routing by namespace and severity, threads, templates | — | ✓ |

**Look back and connect**
| Plain label | Expert term | Community | Pro |
|---|---|---|---|
| Past incidents, kept after a restart | Incident history across restarts | — | ✓ |
| A page you can open to see what is happening | Read-only dashboard with browser notifications | — | ✓ |
| Charts in your own tools | Prometheus `/metrics` | — | ✓ |
| A health page and a heartbeat check | `/status` page, heartbeat monitor | — | ✓ |
| Who did what, and your team's playbooks | Audit log, runbooks | — | ✓ |
| Account | Email only | None | Email only |

**Support**
| Plain label | Expert term | Community | Pro |
|---|---|---|---|
| Where to ask | | GitHub issues and Discussions | Get help (https://app.kwatch.dev/help) |
| Who answers | | Community on GitHub | Dedicated support |
| Help installing | | Docs and GitHub | ✓ |
| Your feature requests | | Read on GitHub | Weighed first |
| kwatch fixes | | Normal queue | Looked at first |

The old "Dedicated support" block above the table is dropped; the Support group carries it.

Closing line under the table: `In Community, Pro checks still run and show how many issues they found, by category only.` (existing fact, keep as the only note.)

### 5. Get Pro (`id="get-pro"`)
- Eyebrow `Get Pro`. H2 `Get Pro in three steps`.
1. `Get a key` / `Sign in at app.kwatch.dev with your email and press "Get a free Pro license". Your key appears right away.`
2. `Run the installer` / `One command, and it walks you through it.` + Cmd (`bash <(curl -fsSL https://kwatch.dev/kwatch.sh)`, `event="copy_install"`). Note `Already installed? Run it again.`
3. `Add the key` / `Choose License / Pro, then Add or replace key.`
- Helper: `Licenses are managed only through the installer.`

### 7. Questions (h2 `Questions`; reuse the landing FAQ markup)
- `What does Pro cost?` / `Pro is free during early access. No payment details.`
- `How many clusters does a key cover?` / `One license runs one cluster. You can move it from the installer or your account.`
- `What happens if kwatch can't reach kwatch.dev for a while?` / `Pro keeps working through short outages. Monitoring never stops.` (Check the 7-day figure with kwatch-core before adding it.)
- `Where does my data go?` / `Root cause, without your data leaving the cluster. Details above.` (pointer to DataFlows, no new claims)
- `Do I need Kubernetes experience?` / `No. Every message says what broke, why, and the command to run. Terms are explained in the docs glossary.` (link https://docs.kwatch.dev glossary)

### 8. Closing CTA (`.cta.on-signal`)
- H2: `Get your free Pro license.`
- Button: `Get a Pro license` (btn-solid big)

Dropped line "If it ends, falls back to Community": it is a caveat. If kwatch-core wants it stated, put it in docs, not marketing.

## Layout and tokens

- Components: Panel (cards), Sample (alerts), Cmd, InstallPath, DataFlows. No new component except an inline `Matrix` block inside `pro.astro` (reuse existing table CSS).
- Tokens only: `--text`, `--text-soft`, `--text-muted`, `--surface`, `--line`, `--ink`, `--ink-text`, `--signal`. Fonts: `--font-display` for H1/H2/card titles, Instrument Sans body, `--font-mono` for expert terms and group labels.
- Uneven grids: cards 5fr/7fr; "Which one" 4fr/8fr; table first column 46%, Community 22%, Pro 32%.
- Pro column header keeps the ink fill. Pro cells carry a 2px left rule in `--text` on the first row of each group to guide the eye. No Signal in the table.
- Group names in Geist Mono 13px, uppercase, muted, as today, but use the outcome names above.
- `✓` in `--text`; `—` in `--text-muted`. Differing values in plain text. Never colour-only meaning.
- Group headers span all columns. Add `scroll-margin-top` to `#compare` and `#get-pro` for the sticky header.

## Responsive

- Under 960px: cards and "Which one" stack, Community first.
- Under 640px: table becomes stacked cards (current behaviour, kept). Per row: plain label bold, expert term mono muted under it, then two lines `Community: …` and `Pro: …` via `data-label`. Pro line is `--text`, Community `--text-soft`. Group header stays as a sticky-less divider.
- Between 640 and 960px: table stays a table, first column 40%; expert terms wrap.
- Sample figures stack under 700px.

## Dark mode

Follow system via tokens. Pro header uses `--ink` / `--ink-text` (inverts correctly). `--signal` in dark is #B5DE3C; CTA text stays `--on-signal`. Check contrast with `packages/brand/check-contrast.mjs`.

## Accessibility

- One H1; sections H2; groups are `tbody` with `th scope="colgroup"`; rows `th scope="row"`.
- Expert term is inside the row header (`<span class="term">`), so screen readers read both.
- ✓ and — have `aria-label` ("Included", "Not included") or visually hidden text.
- Scroll region keeps `tabindex="0"` and an aria-label; on mobile the region is not scrolling.
- Focus rings use the existing token; the two CTAs and the copy button are 44px min targets.
- FAQ uses native `details/summary`.

## Acceptance checks

- `/pro#compare` and `/pro#get-pro` still land on their sections.
- No "trial", price, "limit", "up to", "predict", "forecast", "open source", or tool names on the page. (Remove the old "up to 2 per account", "3 times in 30 days" and "7 days" sentences from visible copy unless kwatch-core confirms them for the FAQ.)
- Every matrix row maps to a row in the old table; counts: 9 + 4 + 1 + 2 + 2 + 6 + 5 rows.
- Screenshots at 375, 768, 1280 in light and dark for designer review.
