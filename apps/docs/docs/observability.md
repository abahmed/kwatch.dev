---
sidebar_position: 4
title: "Metrics and logs: show memory, CPU and logs on an incident"
sidebar_label: Metrics and logs
description: kwatch finds Prometheus, Thanos, VictoriaMetrics and Loki in your cluster, reads them read-only, and shows memory and CPU history and logs of gone pods on the incident.
keywords: [kwatch Prometheus, kwatch Loki, kwatch Thanos, VictoriaMetrics, observability, incident evidence]
---

# 📈 Metrics and logs <span className="kw-pro">Pro</span>

kwatch can read the metrics and logs your cluster already keeps, so an incident
shows memory and CPU history and the logs of pods that are gone. It is part of
Pro, which is free during early access. Every read is read-only and bounded.

On Pro this is on by default. kwatch finds Prometheus, Thanos, VictoriaMetrics
and Loki Services on its own and reads from them. Reads are read-only and
bounded, and they stay inside your cluster. To turn it off, choose **Turn metrics and logs off** in the installer's
**Set up Pro features** menu, or set `observability.disabled: true` in the Helm values.

## Found on its own

With no setting, kwatch looks for the usual Services in your cluster:

- Prometheus, including `prometheus-operated`
- Thanos Query
- VictoriaMetrics (single and cluster)
- Mimir
- Loki and the Loki gateway

It reads a backend only when it answers without credentials. A backend that asks
for credentials is listed as `needs_config` in the `/health` coverage, and one
that does not answer as the API is `not_readable`. Both show under tools in
[Kubernetes coverage](/kubernetes-coverage).

## Set it up with the installer

Run the [installer](/kwatch-sh), open **License / Pro**, then **✨ Set up Pro
features**, then **Metrics and logs**. It shows what kwatch found, then offers
**Use what kwatch found**, **Set the metrics and logs addresses** or **Turn
metrics and logs off**. For an address you can add the path before the API, a
tenant and a bearer token. The installer keeps tokens in the Secret
`<release>-observability`, mounted as files.

### Without questions

For scripts, run the installer with the `setup-observability` action. License
must be Pro.

```sh
KWATCH_OBS=custom \
KWATCH_OBS_METRICS_URL=http://prometheus.monitoring.svc:9090 \
KWATCH_OBS_LOGS_URL=http://loki.monitoring.svc:3100 \
bash <(curl -fsSL https://kwatch.dev/kwatch.sh) setup-observability
```

| Variable | What it sets |
|---|---|
| `KWATCH_OBS` | `auto` (default, find them), `custom` or `off` |
| `KWATCH_OBS_METRICS_URL`, `KWATCH_OBS_LOGS_URL` | Backend addresses; `custom` needs at least one |
| `KWATCH_OBS_METRICS_PATH_PREFIX`, `KWATCH_OBS_LOGS_PATH_PREFIX` | Path before the API, starting with `/` |
| `KWATCH_OBS_METRICS_TENANT`, `KWATCH_OBS_LOGS_TENANT` | Tenant sent as `X-Scope-OrgID` |
| `KWATCH_OBS_METRICS_TOKEN`, `KWATCH_OBS_LOGS_TOKEN` | Bearer tokens, kept in the Secret `<release>-observability` |

## Set it yourself (Helm and config)

Use the settings when the backend is outside the cluster, has another address, or
needs a token.

```yaml
observability:
  metrics:
    url: http://prometheus.monitoring.svc:9090
    tokenFile: /var/run/secrets/kwatch/metrics-token
  logs:
    url: http://loki-gateway.logging.svc
    tenant: team-a
```

| Setting | What it does |
|---|---|
| `observability.metrics.url` | Base URL of a Prometheus-compatible API. Empty looks in the cluster. |
| `observability.logs.url` | Base URL of a Loki API. Empty looks in the cluster. |
| `.pathPrefix` | Path before the API, such as `/prometheus` for Mimir. Starts with `/`. |
| `.tenant` | Sent as the `X-Scope-OrgID` header (Mimir, Cortex, Loki). |
| `.tokenFile` | Path of a mounted file with a bearer token. It is read on every request, so a rotated token is picked up. |
| `observability.logs.labels.namespace`, `.pod`, `.container` | Stream label names, when kwatch cannot find them. Set namespace and pod together. |
| `observability.disabled` | Turn off detection and every read. |

A URL must be http or https and must not hold credentials; use `tokenFile`. kwatch
never follows a redirect, so a credential goes only to the host you set.

## Turn it off

Set `observability.disabled: true` (Helm values or config). kwatch then stops
looking for backends and makes no read.

```yaml
observability:
  disabled: true
```

## Helm values

The chart renders `observability` into kwatch's settings. Put a token in a Secret
and name it with `existingSecret`; the chart mounts it as a file.

```yaml
observability:
  metrics:
    url: http://prometheus.monitoring.svc:9090
    existingSecret: metrics-token   # key: token
  logs:
    url: http://loki.monitoring.svc:3100
    labels: {namespace: namespace, pod: pod, container: container}
```

Each backend takes `url`, `pathPrefix`, `tenant`, `existingSecret` and
`secretKey` (default `token`).

## What an incident shows

When a backend is readable, the incident adds memory and CPU history for the
workload and the logs of pods that are already gone, with credentials redacted from
every line and the report capped in size. Without a backend the incident is the same as before, and no
alert is held back.

For the Pro features that use this evidence, see
[Community vs Pro](/editions). Settings are listed in the
[configuration reference](/configuration-reference).
