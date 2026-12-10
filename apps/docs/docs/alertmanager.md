---
sidebar_position: 6
title: "Alertmanager: send Prometheus alerts to kwatch for the cause"
sidebar_label: Alertmanager
description: Point Alertmanager at kwatch and get the cause of each Prometheus alert in the channels you already use.
keywords: [kwatch Alertmanager, Prometheus alerts, webhook receiver, /api/alerts/alertmanager]
---

# 📣 Alertmanager <span className="kw-pro">Pro</span>

Keep Prometheus. kwatch explains why. Alertmanager keeps routing as it does
today; kwatch receives the same alert and sends the cause to the channels you
already set up. Alertmanager reaches kwatch over the cluster network, and kwatch
calls nothing outside.

Each alert joins the incident of the workload it names. Alertmanager is part of
Pro, which is free during early access.

## How it flows

1. Alertmanager sends the alert to kwatch.
2. kwatch attaches it as evidence to the workload's incident.
3. The cause goes to your channels. When the alert resolves, the
   [incident resolves](/incident-lifecycle#the-resolve-message) too.

## In short

In kwatch, turn the receiver on:

```yaml
alertmanager:
  enabled: true
  port: 8062
  token: ${file:/var/run/secrets/kwatch/alertmanager-token}
```

In Alertmanager, add the receiver (the full block with authorization is under
[Alertmanager config](#alertmanager-config)):

```yaml
receivers:
  - name: kwatch
    webhook_configs:
      - url: http://kwatch-alertmanager.kwatch.svc:8062/api/alerts/alertmanager
        send_resolved: true
```

## Before you start

- A Pro key, added through the [installer](/kwatch-sh) License / Pro menu.
- Alertmanager 0.15 or newer (webhook payload version 4).
- kwatch can read the namespaces your alerts come from.

## Create the token

```bash
kubectl create secret generic kwatch-alertmanager \
  --from-literal=token="$(openssl rand -hex 32)" -n kwatch
```

The token must be at least 24 characters.

## Turn it on

Re-run the [installer](/kwatch-sh) and edit settings, or set it in your
configuration:

```yaml
alertmanager:
  enabled: true
  port: 8062
  token: ${file:/var/run/secrets/kwatch/alertmanager-token}
```

With Helm, the chart mounts the Secret and creates a ClusterIP Service
`kwatch-alertmanager`:

```yaml
alertmanager:
  enabled: true
  existingSecret: kwatch-alertmanager
  secretKey: token
```

There is no Ingress or LoadBalancer: the receiver is reachable inside the
cluster only. To allow Alertmanager's namespace through a NetworkPolicy, set
`alertmanager.networkPolicy.from`.

## Alertmanager config

```yaml
receivers:
  - name: kwatch
    webhook_configs:
      - url: http://kwatch-alertmanager.kwatch.svc:8062/api/alerts/alertmanager
        send_resolved: true
        http_config:
          authorization:
            type: Bearer
            credentials_file: /etc/alertmanager/secrets/kwatch-token
route:
  routes:
    - receiver: kwatch
      continue: true
      matchers:
        - namespace=~".+"
```

`continue: true` keeps your existing receivers. Mount the token Secret into
Alertmanager (`secrets:` in the Alertmanager resource for the Prometheus
Operator, a volume otherwise). Keep `send_resolved: true` so kwatch hears when
an alert resolves.

## What happens to an alert

If the workload already has an incident, the alert joins it. If kwatch finds a
workload with a failure, it investigates and sends the cause. If the alert names
no workload kwatch can see, it is reported as unmatched on the dashboard.

```text
🟡 Prometheus alert HighErrorRate fired for checkout in shop. The cause is not clear yet. To see the object's state and events, run kubectl describe deployment checkout -n shop
```

## Which labels kwatch reads

Per field, the first non-empty label wins.

| Field | Labels |
|---|---|
| namespace | `namespace`, `exported_namespace`, `kubernetes_namespace` |
| pod | `pod`, `pod_name`, `exported_pod`, `kubernetes_pod_name` |
| container | `container`, `container_name`, `exported_container` |
| deployment, statefulset, daemonset, cronjob | the same name |
| job | `job_name` |
| node | `node`, `kubernetes_node`, `nodename` |
| service | `service`, `exported_service` |

`job` is a Prometheus scrape job, so only `job_name` selects a Kubernetes Job.
`instance` is never read as a pod or node. To use your own label names:

```yaml
alertmanager:
  labels:
    namespace: [k8s_ns]
    deployment: [app_name]
```

## Test it

```bash
kubectl -n kwatch port-forward svc/kwatch-alertmanager 8062:8062
TOKEN=$(kubectl -n kwatch get secret kwatch-alertmanager -o jsonpath='{.data.token}' | base64 -d)
curl -s -H "Authorization: Bearer $TOKEN" -H 'Content-Type: application/json' \
  -d '{"version":"4","status":"firing","alerts":[{"status":"firing","labels":{"alertname":"Test","namespace":"shop","deployment":"checkout"}}]}' \
  http://localhost:8062/api/alerts/alertmanager
```

A `200` answer reports how many alerts were accepted and matched.

## Troubleshooting

| Symptom | Cause | Fix |
|---|---|---|
| `401` | The token differs between the Secret and Alertmanager | Recreate both from one Secret |
| `404` | The receiver is off, or there is no Pro key | Check `alertmanager.enabled` and the License / Pro menu |
| Connection refused or timeout | Service or NetworkPolicy | `kubectl get svc kwatch-alertmanager -n kwatch`, then allow Alertmanager's namespace |
| `200` but no message | The alert named no workload, or the object is healthy | Open the dashboard Activity view for the reason |
| Unmatched, labels look right | Your label names differ | Set `alertmanager.labels` |
| `429` | Over `alertmanager.rateLimit.perMinute` (60) | Raise it, or group alerts with `group_by` |

See the [configuration reference](/reference/generated/configuration) for every
`alertmanager.*` key.
