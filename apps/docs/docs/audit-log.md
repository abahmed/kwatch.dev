---
sidebar_position: 12
title: "Audit log: one JSON line for every decision kwatch makes"
sidebar_label: Audit log
description: kwatch Pro writes one JSON line for every incident decision, to stdout or a file, ready for your log pipeline.
keywords: [kwatch audit log, auditLog.output, JSON log, incident decisions]
---

# 🧾 Audit log <span className="kw-pro">Pro</span>

For every incident decision (announced, updated, resolved) kwatch writes one
JSON line. Feed it to your log pipeline for a searchable history of what kwatch
decided and what people were told to run.

```yaml
auditLog:
  enabled: true
  output: stdout   # or a file path
```

By default the lines go to stdout, so your cluster's log collector picks them
up. Set `output` to a file path to write there instead. If the file cannot be
opened, kwatch falls back to stdout.

## A line

Field names are stable. Common ones:

| Field | Meaning |
|---|---|
| `ts` | When the decision was made |
| `action` | `create`, `update`, `resolved` or `summary` |
| `incident` | The incident id |
| `namespace`, `root` | Where, and the root object |
| `severity`, `tier` | How loudly it was delivered: page, notify or digest |
| `causeState`, `rootCause`, `confidence` | What kwatch concluded |
| `decisionReason` | Why this message was sent |
| `steps` | What people were told to run, each marked `read-only`, `changes the cluster` or `advice` |
| `message`, `level` | A readable sentence, and `info`, `warning` or `error` |

Steps are redacted like the message itself.

The audit log is part of Pro, which is free during early access. Community
writes none.
