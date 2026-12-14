---
sidebar_position: 8
title: "Likely causes from log lines"
sidebar_label: Likely causes
description: When no other signal names a cause, kwatch reads the last error line and names a likely cause. It shows the line it read, and it never shows this as certain.
keywords: [kwatch likely cause, log line, root cause, rootcause.logLines]
---

# Likely causes from log lines

When no other signal names a cause, kwatch reads the last error line and names a likely cause. It shows the line it read, and it never shows this as certain.

## What you see

The alert carries one extra line:

```text
Likely cause: credentials the server rejects
```

The error line it was read from sits right below. The dashboard adds a short hint under the cause: read the line, then the fix.

A cause named by a signal keeps its own wording, `Cause: …`. A Likely cause only appears when nothing else names one. It never replaces a named cause and never changes which root kwatch names.

## When it appears

kwatch reads the failing container's own last error line. It names a cause only when the line clearly states one. It stays silent for:

- info or debug lines
- stack frames
- empty lines
- lines that state no clear cause

Some classes also need a matching word in the line. A forbidden request needs a Kubernetes API word, and a missing database object needs a database word.

## What it can name

| Likely cause | What the line says |
|---|---|
| a connection that does not arrive | The program cannot reach what it calls |
| a configuration value the program cannot read | A setting is missing or unreadable |
| credentials the server rejects | Login or token refused |
| a database object the schema lacks | A table or column is missing |
| a disk that is full or read-only | The program cannot write |
| an API request the cluster forbids | Permission denied by Kubernetes |
| an expired certificate | A certificate has expired |
| a certificate the program rejects | A certificate fails to verify |
| a defect in the program's own code | The program fails in its own code |

## Where it runs

A small classifier ships inside kwatch and runs in your cluster. Log lines are read there, and nothing leaves the cluster.

## Turn it off

It is on by default in Community and Pro. Set `rootcause.logLines` to `false` in your configuration to turn it off. kwatch then names causes only from its other signals. See [Configuration reference](configuration-reference.md).
