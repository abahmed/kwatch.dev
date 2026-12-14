---
title: Rootly provider settings for kwatch Kubernetes alerts
sidebar_label: Rootly alerts
description: Configure Rootly Kubernetes alerts with kwatch. Required settings include Service key; review Secret handling and routing.
keywords: [kwatch, Kubernetes alerts, Rootly, notification channel]
---

# Rootly alerts

Send kwatch incident alerts to **Rootly**. Use the
[interactive manager](/installation) for installation and
credential setup. This page explains the provider fields and shows
a minimal configuration fragment.

**Before you start, have these values ready:**

- `token` — Generic webhook secret.
- `url` — optional webhook URL.

Credentials, tokens, keys, passwords, and webhook URLs must be mounted
from a Kubernetes Secret. Use an exact `${file:/absolute/path}` reference
for every field marked **Secret**.

## Configuration

| Field | Type | Required | Secret | Validation | Default | Description |
|:--|:--|:--:|:--:|:--|:--|:--|
| `token` | `string` | yes | yes | — | — | Generic webhook secret |
| `url` | `string` | no | yes | url | — | Optional webhook URL |
| `routes` | `json` | no | no | json | — | Optional JSON route filters. |
| `retry.maxAttempts` | `integer` | no | no | integer | — | Optional maximum retry attempts. |
| `retry.delay` | `string` | no | no | — | — | Optional retry delay, for example 5s. |
| `fallback` | `string` | no | no | — | — | Optional fallback provider name. |

## Minimal example

```yaml
alert:
  rootly:
    token: "${file:/config/rootly-token}"
```

Add `routes`, `retry`, and `fallback` when you need delivery filtering or recovery. See the [channels overview](/channels) for guidance, or the [complete provider reference](/channels/providers) for the catalog-wide view.

Rootly's alert source must map `alert_title`, `alert_description`, `external_id` and `state` (`triggered` or `resolved`).

## Related

- [All alert providers](/channels/providers) and [how channels work](/channels)
- [Configuration reference](/general-configuration) and [Troubleshoot missing or delayed alerts](/operations/troubleshooting)
