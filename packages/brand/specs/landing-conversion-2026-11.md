# Landing conversion round, 2026-11 (kwatch.dev `/` and `/pro`)

Owners: kwatch-web (`apps/web/src/pages/index.astro`, `pro.astro`, `privacy.md`), kwatch-docs (new pages, section 12), kwatch-core (generated sample and accuracy JSON). Designer review before merge. Follows `MESSAGING.md`.

Why: about 12k visitors a week, 18 installer downloads, 2% reach /pro. The page explains well but makes the install and the proof hard to reach. Item numbers match the approved list (1-4, 6-9, 11, 17).

## 0. Rules for every item

- Positive-only copy. No prices, no "trial", no forecasting words (predict, will fail, soon).
- Never write "No LLM", "no AI", "nothing is sent to a model". Say what kwatch does, not what it avoids.
- No tool-specific names in copy or samples (no Argo CD, Karpenter, KEDA, Istio). The generated sample must be checked for this; if it names one, kwatch-core regenerates or the card uses a neutral actor ("deploy pipeline").
- Keep the marquee. No Install pill in the nav. Hover states: one rule for all links and buttons (see 10.3).
- Signal (#C8F542 light, #B5DE3C dark) appears once per view. Today the landing uses it in the headline mark, the card status, the installer heading and the closing band. Keep it on the hero headline mark only; the card status, installer heading and closing band switch to Paper or Ink (on-ink sections use Paper text). Closing band stays a Fog/Ink surface, not Signal.
- Status colours appear inside alerts only. "ROOT CAUSE FOUND" in the card uses failing red #E5484D on its dot, label in Paper.
- Type: Bricolage Grotesque 800 display, Instrument Sans text, Geist Mono for the command, the Helm lines and all cluster output.

## 1. Hero: install command (item 1)

Order inside `.hero-text`: eyebrow line, h1, lede, wedge line (item 4), buttons, command block, trust row (item 8).

### 1.1 Buttons (unchanged)
`Install free` (solid, anchor `#install`), `Pro is free during early access →` (strong link, `#pro`).

### 1.2 Command block (new, directly under the buttons)
- Real text, selectable, in a single `<code>` inside a `<div class="cmd" role="group" aria-label="Install command">`. Never an image, never a pseudo-element.
- Text, exactly: `bash <(curl -fsSL https://kwatch.dev/kwatch.sh)`
- Prefix `$` is `aria-hidden` and `user-select: none` so triple-click copies only the command.
- Copy button on the right, same row. Label `Copy`; on success the label becomes `Copied` for 2s, announced through an `aria-live="polite"` span. Button has `aria-label="Copy install command"`. Without JS the command stays selectable and the button is hidden.
- Click uses `navigator.clipboard.writeText`, with `document.execCommand('copy')` fallback. Failure state: label `Press Ctrl/Cmd+C` and the text is auto-selected.
- Helper line under it (text-muted, 14px): `One command, and it walks you through it.`
- Surface: Ink panel on light pages, Fog panel on dark (inverse of page), 1px border at 16% Paper/Ink, 8px radius. Mono 15px (14px at 375). No gradient.
- Analytics hook (item 3): `data-event="copy_install"` on the button, `data-event="cta_install"` on `Install free`.

### 1.3 Sample output is visually separate
The `#install` terminal and the hero card are output samples, not the command. Rules:
- Command block: Ink panel, solid border, Copy button, no window dots.
- Sample output: `.sample` container with a top label `Sample output` (Geist Mono 12px, uppercase, text-muted), dashed 1px border, no Copy button, `aria-label="Sample output, not a command"`. Text is not styled as a prompt line; the `$ bash <(curl ...)` line is removed from the sample terminal in `#install` because the real command now sits above it.

## 2. Helm line (item 2)

Under the command block in `#install` only (not the hero; one command above the fold), replace "Prefer Helm? See the chart guide." with:

- Lead: `Already use Helm?`
- Block (mono, same `.cmd` component, one Copy button copying both lines joined by a newline):
  ```
  helm repo add kwatch https://kwatch.dev/charts
  helm install kwatch kwatch/kwatch
  ```
- Link after: `Chart options and RBAC modes` to the chart guide (existing URL).
- kwatch-web verifies against `apps/web/public/charts` that `index.yaml` serves a chart named `kwatch` in repo `kwatch` and that the two lines run as written; if names differ, fix the lines, not this spec. `data-event="copy_helm"`.

## 3. Privacy wording (item 3), `privacy.md`

Replace line 39 (`The website does not use analytics or advertising cookies.`) with this section:

> ### Anonymous counts
> kwatch.dev counts three things, as totals only: clicks on the install buttons, clicks on Copy, and downloads of `kwatch.sh`. The counts have no cookies, no IP addresses and no identifiers attached, so they can't be tied to you or your cluster. We use them to see which parts of the page help people install kwatch. There are no advertising cookies.

Engineering note (not copy): counts are incremented server-side or by a cookieless endpoint that stores a day, an event name and a number. No user agent, referrer or IP is stored. kwatch-web confirms the implementation matches every word above before merge; if it can't, change the implementation, not the claim. Add the same three-count sentence to docs `data-and-telemetry` (kwatch-docs).

## 4. Hero wedge line and FAQ (item 4)

### 4.1 Wedge line
Under `.lede`, replacing `.lede-sub` (its content moves to the "how it works" intro, unchanged text):
`Every root cause comes with the evidence from your cluster.`
Style: Instrument Sans 600, 18px, Ink; the word "evidence" links to `#how` (hover per 10.3). One line at 1024+, wraps at 375.

### 4.2 FAQ order and new entries
FAQ order (first two are new or moved):
1. `What leaves my cluster?`
   `Alerts go to the channels you set up. Optional anonymous usage stats and Pro license checks reach kwatch.dev. Cluster names, pod names, logs and events stay in your cluster.` Link: `Read the data details` to `https://docs.kwatch.dev/data-and-telemetry`.
2. `How does kwatch find the root cause?`
   `kwatch reads the events in your cluster, checks what changed and when, and follows what depends on what, from the failing pod upstream to the one thing that started it. The alert shows the evidence for each step.` Link: `See how it works` to `#how`.
3. onward: existing questions in current order.
Do not add any sentence about models, LLMs or AI in either answer. The data-section small print in MESSAGING.md section 2 stays canonical for the facts.

## 5. Proof strip (item 6)

Placement: directly under the marquee, above `<Demo />`. Full-width Fog band (Ink in dark), one row, `.wrap`.

- Source: `apps/web/src/data/accuracy.json`, generated by kwatch-core's accuracy run and committed or fetched at build. Shape: `{ "accuracy": number, "scenarios": number, "version": "x.y.z", "updated": "YYYY-MM-DD" }`.
- Template (numbers never typed in copy): `{accuracy}% root cause accuracy on {scenarios} labelled failure scenarios (kwatch {version})`
- Format: `accuracy` as an integer or one decimal exactly as in the JSON, `version` without a `v` prefix. Numbers in Geist Mono 600; the rest Instrument Sans 500, 16px.
- Link: `How we measure it →` to `https://docs.kwatch.dev/accuracy` (page owned by kwatch-docs; section 12).
- Build rule: if the JSON is missing or invalid, the build fails. It never falls back to a hardcoded or placeholder figure, and the strip never renders empty.
- Mobile: stacks; sentence on top, link below, left-aligned.
- Accessibility: `<p>` inside `<aside aria-label="Measured accuracy">`; no animation.

## 6. Hero card (item 7)

- Content: real kwatch alert output supplied by kwatch-core as a generated sample file (`apps/web/src/data/sample-alert.json` or `.txt`; core decides, agree shape in the PR). Render fields in the existing `dl` layout (Why, Who, Impact, Next) from that file; if core supplies plain text, render it in a `<pre>` in Geist Mono with the same card chrome.
- Remove `<p class="note">Illustrative example.</p>` (approved). Keep the `Sample output` label from 1.3 on the card's top bar instead.
- Card title mono is not required; title stays Instrument Sans 600, rest of cluster output in Geist Mono.
- Quick-section line "The example alert above is what step 3 looks like." stays.
- Neutral-actor check per section 0.

## 7. Trust row (item 8)

One row under the command block in the hero (wraps to two lines at 375), Instrument Sans 14px, text-muted, items separated by a 1px divider, not bullets:

| Item | Text | Target |
|---|---|---|
| License | `Source available (ELv2)` | `https://github.com/abahmed/kwatch/blob/main/LICENSE` |
| Version | `Latest: v{version}` (build time, from the latest release; same value as proof strip when equal) | `https://github.com/abahmed/kwatch/releases/latest` |
| Code | `GitHub` | `https://github.com/abahmed/kwatch` |
| Script | `View the script` | `/kwatch.sh` |
| Script docs | `What it does` | `https://docs.kwatch.dev/kwatch-sh` |

Never "open source". `/kwatch.sh` must serve plain text (`Content-Type: text/plain; charset=utf-8`) so the link shows the script instead of downloading it; kwatch-web confirms (a view of the script is not counted as a download). Version is read at build; if unavailable, the build fails rather than showing a stale or invented number.

## 8. /pro and Pro panel on the landing (item 9)

### 8.1 Landing Pro panel, outcome-first
Panel title `Pro`, sub `Free during early access. No credit card required.` Body replaces the feature list with outcomes:
- `Know who changed it. Every alert names the change, the person or pipeline behind it, and when.`
- `Fix it faster. Each message ends with the command to run.`
- `Hear it where you work. Unlimited channels with routing and threads.`
- `See the whole picture. A read-only dashboard with browser notifications, plus history, audit log, maintenance windows and runbooks.`
Footer: `Get a Pro license` (solid, app.kwatch.dev) and `Compare editions →` (/pro). Existing rows (Support) unchanged. Existing facts line in `.pro-head` unchanged (license term, clusters, no payment details).

### 8.2 Install-now path (landing `#pro` and /pro hero)
A three-step strip, mono numerals:
1. `Install kwatch.` Community works right away.
2. `Get a Pro key at app.kwatch.dev.`
3. `Add it any time from the installer: License / Pro > Add or replace key.`
Heading: `Install now, add your key later.` Under it: `Your alerts keep flowing the whole time.` Licenses are managed only through the installer; never show any other way to enter a key.

### 8.3 Community vs Pro alert comparison (/pro, above the table)
Two alert cards side by side (stack at 375, Community first), same incident, real generated output from kwatch-core for both editions, each labelled `Sample output`:
- Community card: caption `Community: the failure and its type of cause, in one message.`
- Pro card: caption `Pro: the full proof, who made the change, and the command to run.`
- Differences are highlighted by a 2px Ink left rule on the extra lines in the Pro card (not Signal, not colour-only: the extra lines also carry a `+` gutter marker in Geist Mono, `aria-hidden`, with the caption naming them).
Both captions are positive: nothing is described as missing.

### 8.4 Contextual Pro links
- In `#catches` (each failure row that has a Pro-only depth line): a text link `See it with Pro →` to `/pro#compare` , one per section footer, not per row (a single link under the section).
- In the `quiet` section: `Maintenance windows and routing are part of Pro →` to `/pro#compare`.
- Same hover as 10.3. These are links, not buttons, and carry no Signal.
- /pro headline `Pro shows you the whole story.` stays. Add `id="compare"` to the side-by-side section (heading `Community and Pro, side by side`).

## 9. Section order (landing)

Hero (text, command, trust row; visual card) > marquee > proof strip > Demo > DataFlows > how in 30 seconds + benefits > catches > quiet > install (command, sample, Helm) > Pro > FAQ > closing band. Hero hosts the primary install path; `#install` hosts command + Helm + sample.

## 10. Layout, tokens, states

### 10.1 Desktop (1280)
Uneven 7/5 hero grid: text column left (command block max-width 560px), visual column right (noise list behind the card as today). Proof strip full width. Command block and trust row sit inside the text column.

### 10.2 Tokens
Use `packages/brand/tokens.css` only. Command block: `--ink` bg, `--paper` text, border `color-mix` 16% of text colour. Light page uses Ink panel; dark page uses `--fog-dark`-equivalent surface from tokens (engineers pick the existing dark surface token, do not add colours). Copy button: Paper fill with Ink text on the Ink panel (outline variant in dark). No gradients.

### 10.3 Hover and focus (one rule)
Links: underline thickens 1px to 2px, colour unchanged. Buttons: solid darkens 8% via token, outline fills with Fog. Copy button follows the button rule. Focus-visible: 2px Ink outline, 2px offset (Paper on Ink panels), never removed. Transition 120ms, off under `prefers-reduced-motion`.

### 10.4 Copy states
Default `Copy`; success `Copied` 2s; failure per 1.2. Never change button width (reserve with `min-width: 7ch`).

### 10.5 Dark mode
Follows the system. Surfaces swap through tokens; Signal is `#B5DE3C` and still appears once (headline mark). Sample outputs keep their dashed border in text-muted. Check contrast with `packages/brand/check-contrast.mjs` for the Copy button and muted trust row text.

## 11. Mobile at 375 (item 11)

Single column, 16px gutters, no horizontal page scroll. Stack order, top to bottom:
1. Eyebrow line (mono, wraps, max 2 lines).
2. h1 (two lines as written).
3. Lede, wedge line.
4. Buttons: full width, stacked, `Install free` first; the Pro link below as a text link.
5. Command block: full width. The command is 47 characters; at 14px mono it fits 343px only just, so: `overflow-x: auto` inside the block (scroll within the block, not the page), `white-space: pre`, Copy button moves under the command, full width, 44px tall. No wrapping mid-command.
6. Trust row: wraps to two lines, items keep dividers; each target 44px high.
7. Hero card (visual), `Sample output` label above it; noise list hidden at under 600px.
8. Marquee, proof strip (stacked), then the rest.
Tap targets 44px minimum. Install section: command block, then sample (separate, dashed), then Helm block with the same scroll-within-block rule.

## 12. Docs guide outline (item 17), kwatch-docs

Also create (small pages) so the links above resolve: `accuracy` (method, labelled scenarios, how the figure is computed, same JSON values by build), `kwatch-sh` (what the installer script does, step by step), and update `data-and-telemetry` with the three anonymous counts.

Guide: `/guides/kubernetes-failure-alerting-approaches` (title `Four ways to alert on Kubernetes failures`). Names no products or vendors; describe approaches by what they do. Positive-only toward kwatch; neutral and factual toward the others (what each is good at, what question each answers).

1. Intro: what a good failure alert answers (what broke, why, who changed it, what to do). Glossary links.
2. Raw event forwarders: send Kubernetes events to a channel as they happen. Good for: raw visibility, setup in minutes. Question answered: "what did Kubernetes just say?"
3. Metric alert rules: thresholds on CPU, memory, restarts, error rates. Good for: known failure modes, SLOs. Question answered: "did a number cross a line?"
4. AI assistants: ask a model about your cluster. Good for: exploring and explaining on demand. Question answered: "help me understand this."
5. Evidence-based root cause: follow events, changes and dependencies from symptom to cause and show the proof. Question answered: "what started it, and what do I do?" Show one real kwatch alert and its evidence trail.
6. Comparison table: approach, what you get, setup effort, what you still do by hand, best fit. Fair to each row.
7. Combining them: metric rules for your SLOs, kwatch for the cause behind the page.
8. How to try kwatch: installer command, `kwatch.sh` link, Helm line, link to accuracy page.
Rules: no competitor names, no forecasting claims, no "no AI" statements, "source available (ELv2)", no prices.

## 13. Acceptance checks

- [ ] Command text is selectable, copies exactly the command, works with and without JS.
- [ ] Hero shows command, trust row and card at 375 with no page-level horizontal scroll.
- [ ] No number appears in copy; proof strip and version come from JSON/build data; build fails if absent.
- [ ] `Illustrative example.` removed; card is generated output; no tool names in it.
- [ ] Privacy page replaced; three counts only; no cookies, no IP, no IDs in the implementation.
- [ ] FAQ first two entries in order, link to docs data page; no "No LLM"/"no AI" strings anywhere (`grep -ri` in apps/web and apps/docs).
- [ ] Signal appears once per view in light and dark.
- [ ] No "trial", no prices, no "open source" (grep).
- [ ] Pro path reads install first, key later from License / Pro.
- [ ] Contrast script passes; focus rings visible; Copy announces via aria-live.
