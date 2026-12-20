---
sidebar_position: 7
title: "Incident lifecycle: how kwatch groups, updates and resolves"
sidebar_label: Incident lifecycle
description: How kwatch turns symptoms into one incident, when you hear again, how flapping stays in one thread, and when it resolves.
keywords: [kwatch incident, incident lifecycle, flapping, reminders, resolve]
---

# 🎯 Incident lifecycle

Symptoms join one incident. You hear again only when something material
changes, and once more when it is resolved.

## The four states

| State | What it means |
|---|---|
| Settling | Symptoms are still arriving. kwatch waits and merges them. |
| Open | One message: what broke, why, who changed it, what to do. |
| Recovering | Pods are healthy again. kwatch confirms it holds. |
| Resolved | One closing message. |

## The stages, in order

1. **Settle.** Findings wait briefly, about 75 seconds (15 for pages), so one
   failure becomes one message.
2. **Announce.** The first message names the cause and the fix.
3. **Update.** An open incident speaks again on a new cause, a wider impact or a
   change in replicas, at most once every 10 minutes.
4. **Recover and hold.** When the last failure is gone, kwatch waits 3 minutes
   before it resolves.
5. **Resolve.** One closing message.

## Fix confirmed <span className="kw-pro">Pro</span>

When a recovery stays healthy for 30 minutes, kwatch confirms it once, quietly,
in the incident's own thread on Slack, on its issue in your tracker, and in the
email thread. It is not a new message.

```text
✅ Fix confirmed: healthy for 30 minutes. Rollback to revision 13 held.
```

It names what fixed the incident only when kwatch saw it. A failure that comes
back inside the 30 minutes is not confirmed, and silences and maintenance holds
apply as for any message.

## Flapping

A failure that comes back inside the hold returns the incident to Open without
a message. After 3 recoveries in 30 minutes the incident becomes Flapping and
sends one update. Flapping gets one thread, not fifty alerts. A failure that
returns within an hour reopens the same incident. A notification that came back
soon after its recovery waits an hour of health, not 30 minutes, before it says
"healthy again"; a page still waits 30 minutes.

## Reminders

A notification nobody fixed rides in the daily digest as one line, such as
"mailer in shop keeps crashing; still failing, for three days now". It never
interrupts.

When metrics arrive after the first message and change the cause, the thread
gets a "cause revised" update.


A still-open page is said again after 6 hours, then weekly. Other incidents are
reminded weekly. A problem with no news for 7 days is lowered from urgent to
needs attention.

## Keeps coming back <span className="kw-pro">Pro</span>

A failure that returns every 40 minutes or so is too slow to flap. On its third
return in a run, kwatch says so once in the thread (`keeps coming back: 3rd time
in 2h`) and moves it to the digest. Later returns are short updates in that
thread, and the digest lists it as `keeps coming back: 4 times in 2h`. A return
with another cause, or one that loses traffic, alerts as any incident does.

## The resolve message

```text
✅ checkout in shop is healthy again. Prometheus alert HighErrorRate resolved at 14:41. It was failing for 36 minutes.
```

## Threads

With <span className="kw-pro">Pro</span>, updates arrive in one thread on Slack.
In Community they arrive as short follow-up messages.

## Seen before

A message says when a failure repeats: `Seen 3 times in the last 30 days.`
Community shows the count. With Pro, it adds `Last fixed by alice, rollback to
revision 13 (2d ago).` Only past facts are shown.

## Related

- [Maintenance holds](/maintenance-holds)
- [Who changed what](/who-changed-what)
