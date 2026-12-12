---
sidebar_position: 8
title: "Weekly summary: one short message a week"
sidebar_label: Weekly summary
description: Turn on the kwatch weekly summary, one short message a week to one alert channel listing what opened and resolved. Off by default.
keywords: [kwatch weekly summary, weekly message, alert channel, incidents opened resolved]
---

# Weekly summary

One short message a week, to one alert channel, listing what opened and
resolved in the last 7 days. It is off by default. It adds no alert, no ping and
no mention. Community and Pro both get it.

## Turn it on

The installer asks at the end of an install, and the answer defaults to No.
Say yes and it asks for the day, the hour and the timezone (monday, 9 and UTC
if you press Enter). With Pro it also asks which alert channel gets it. You can
change any of it later under Settings, in Operations.

To set it yourself, set `weeklySummary.enabled` in your kwatch config:

```yaml
weeklySummary:
  enabled: true
  day: monday
  hour: 9
  timezone: UTC
  channel: ""
```

With Helm, the same keys go under `config:` in your values.

| Key | Default | Meaning |
|---|---|---|
| `weeklySummary.enabled` | `false` | Send the summary |
| `weeklySummary.day` | `monday` | Day of the week, in `timezone` |
| `weeklySummary.hour` | `9` | Hour of that day, 0 to 23, in `timezone` |
| `weeklySummary.timezone` | `UTC` | IANA zone for the day and hour, for example `Europe/Berlin`. Times inside the message stay UTC |
| `weeklySummary.channel` | empty | Name of the one alert channel that gets it. Empty uses the first configured channel |

A `channel` that names no configured provider fails config validation. Run
`kwatch lint` after changing it.

## What it sends

- One message a week. No paging, no thread, no reminder.
- Nothing is sent in a week where no incident people were told about opened or
  resolved.
- At most 12 lines, in this order: a lead line with the counts, repeated causes
  (top 3), the longest open incident, what is open now (top 3), and an
  <span className="kw-pro">Pro</span> dashboard link.
- Every number matches what people saw in their channel.

Community sends it to its one channel. <span className="kw-pro">Pro</span> can
choose the channel with `weeklySummary.channel` and adds the dashboard link.

## Example in Slack

```text
kwatch, prod-eu, Mon 1 Dec to Mon 8 Dec
9 incidents opened, 7 resolved.

Repeated
checkout, OOMKilled at the 256Mi limit: 4 times. Fixed by raising the limit (3), recovered without change (1).
ingest, readiness probe failing after rollout: 2 times. Rolled back (2).

Longest
payments, ImagePullBackOff, 2d 4h, resolved Thu 09:12 UTC.

Open now (2)
api, FailedScheduling, since Sat 14:03 UTC
worker, CrashLoopBackOff, since Sun 02:40 UTC

Open dashboard
```

## If kwatch was down

If kwatch was not running at the send time, it sends the summary once it is back,
as long as that is within 12 hours. After that, the week is skipped. Only the
leader replica sends it.

See also [Incident lifecycle](/incident-lifecycle) and [Channels](/channels).
