# Pro page v3 (supersedes v2)

Mockup: `packages/brand/specs/pro-page-v3-mockup.html`, the approved source (inline tokens, light/dark via prefers-color-scheme, checked at 375 and 1280).
Goal: attractive, easy for non-experts, about 80% fewer words (old body 1303).

## Sections, exact copy

1. **Hero** (5/7 grid desktop, stacked mobile, alerts below text)
   - Badge: "Free during early access. No payment details."
   - H1 (Bricolage 800): "See why it broke."
   - Sub: "Pro adds the cause, the change behind it and the fix."
   - One CTA (ink pill) "Get a free Pro license" -> app.kwatch.dev. The old "Already have a key" link is dropped; step 3 covers it.
   - Visual: same failure twice, hardcoded (not generated sample data). Title "checkout is down in prod". Community card: What "3 of 3 checkout-api pods fail health checks.", Cause "A config problem." Pro card (Ink panel): same two lines plus five lines with a left rule and a "Pro adds" chip: Why "ConfigMap checkout-config lost DB_HOST at 03:03.", Who "dana@shop.io, 4 minutes before it broke.", Also hit "cart and payments, 2 more services.", Proof "Logs: DB_HOST is not set on every restart.", Fix "Put DB_HOST back, then kubectl rollout restart deploy/checkout-api -n prod". Status dot uses the failing token.
2. **What Pro adds** (Fog band, 4 tiles, 4-up desktop uneven 1.3/1/1/1.3, 2-up tablet, 1-up mobile). Line icons are custom 40px strokes, no stock set.
   - "The real cause" / "Proof and confidence, in the alert."
   - "Who changed it" / "The change just before, and who made it."
   - "The fix to run" / "One command, ready to copy."
   - "Alerts to the right team" / "Every channel, routed your way."
3. **Community and Pro** (`#compare`). Full grouped table, always visible, full width: label 50%, Community 25%, Pro 25% (Fog fill, ink header). Groups: Know what broke (9), Know why (5), Know what to do (1), Fewer better alerts (3), Send it on (3), Look back (5), Support (2). Tick = success token plus sr-only "Included"; dash = muted plus "Not included". At 640px and below: label left, two compact value cells right, sticky Community | Pro header.
4. **Get Pro in 3 steps** (`#get-pro`, Fog band). Numbered ink discs joined by a dashed line: horizontal on desktop, vertical on mobile.
   1. "Get a key" / "Sign in at app.kwatch.dev."
   2. "Run the installer" / mono block `bash <(curl -fsSL https://kwatch.dev/kwatch.sh)` (use the existing Cmd copy component).
   3. "Add the key" / "Choose License / Pro."
5. **Questions** (8 `details`, full width, +/- marker): What does Pro cost? / Do I need to be a Kubernetes expert? / How long does it take to set up? / Where does my data go? / What if my cluster can't reach kwatch.dev for a while? / Can I move my key to another cluster? / How many clusters can I run Pro on? / Can I go back to Community? Answers are the exact text in the mockup.
6. **Closing CTA**: Signal band, "Get your free Pro license." and the same button (ink pill). This is the only Signal use on the page; hero has none.

## Old to new mapping
- Hero badge, CTA: kept. Hero InstallPath graphic: replaced by the alert pair. "Already have a key" link: removed.
- "At a glance" two panels and "Which one is for me?": removed (the tiles and table do this).
- Alert comparison section: moved into the hero.
- Table rows: Know what broke (9 rows) -> one row "Crashes and memory kills" plus detail table; Know why -> rows Type of cause, Proof and confidence, Who changed it (affected services and one-machine cause in detail); Fix commands -> "Command to run"; One incident per cause -> "One alert per problem"; Where alerts go + routing -> "Every alert channel"; History -> "Incident history"; dashboard, Prometheus, status, audit, runbooks, support rows -> detail only.
- Removed: "Pro checks still run in Community" footnote, offline 7-day FAQ, DataFlows section (data FAQ is one line; product must confirm a "what leaves" link target if wanted), key-per-cluster FAQ, glossary link.

## Tokens, responsive, dark
- Tokens from `packages/brand/tokens.css` only: bg, surface, line, text, text-soft, text-muted, signal, ink, ink-text, ink-muted, ink-line, control-border, success, failing. Fonts: Bricolage 800 display, Instrument Sans text, Geist Mono for cluster output.
- Breakpoints 560 (alerts side by side, tiles 2-up), 700 (gutter 16), 860 (stepper horizontal), 960 (hero two columns), 1000 (tiles 4-up).
- Dark: Pro alert stays Ink with ink-line edge, Fog becomes surface, Signal becomes #B5DE3C, command blocks use surface, step discs invert.
- No tables wider than the viewport; the compare table has compact row layout on 375.

## Accessibility
- One h1, h2 per section, tiles use h3. Alert pair is a labelled group; the dot is decorative. "Pro adds" is text, not colour alone.
- Tick and dash carry sr-only text. Focus ring 3px text colour. `details` are native and keyboard operable. Hit targets at least 44px.
- Signal never used as text; CTA label is Ink on Signal.

## Copy checks
No prices, no "trial", positive-only (no limits), no forecasting, "License / Pro" menu named, installer-first.
