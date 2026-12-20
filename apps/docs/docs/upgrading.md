---
sidebar_position: 3
title: Upgrade kwatch to v1.0.0 from v0.10.x
sidebar_label: Upgrading
description: Upgrade a running kwatch v0.10.x install to v1.0.0 with the kwatch.sh installer, and what changes on the first start.
keywords: [kwatch upgrade, kwatch v1.0.0, v0.10.5, kwatch.sh, kubectl apply, helm upgrade, migration]
---

# ⬆️ Upgrading to v1.0.0

Starting from `v0.10.x`? The short version is on [Upgrade from v0.10.x](/upgrade-from-0-10).

`v1.0.0` is a major release; the previous stable release is `v0.10.5`. This page
tells you what to expect when you move to it. The upgrade runs through the
[`kwatch.sh` installer](/kwatch-sh), like every other lifecycle action.

## Upgrading to v1.6

Run **Upgrade** in the [installer](/kwatch-sh). It re-applies the RBAC, which
adds the read access to the tool CRDs (Argo CD, Flux, cert-manager and the
rest), and it now checks permissions after the upgrade. Without that, a
least-privilege install shows those tools as `not_readable` under
`coverage.tools`. Nothing else needs a change. New and optional:

- **Metric history and logs** <span className="kw-pro">Pro</span>:
  `observability.*`. See [General configuration](/general-configuration).
- **Dashboard single sign-on** <span className="kw-pro">Pro</span>:
  `dashboard.auth.*`. See [Dashboard sign-in](/dashboard-sso).
- **Certificates that are about to end**: `certExpiryDays` (default 14,
  `0` turns it off). See [TLS certificates](/tls-monitor-configuration).
- **Dependency TLS and slow connects** <span className="kw-pro">Pro</span>:
  `activeProbeMonitor.dependencyTLS` and `dependencySlowMs`.
- **Resolve hold.** A notification that came back soon after its recovery now
  waits 1 hour of health, not 30 minutes, before "healthy again". A page still
  waits 30 minutes.

## Upgrading to v1.5

Run **Upgrade** in the [installer](/kwatch-sh) as usual. Nothing in an existing
install needs a change. New and optional:

- **A likely cause from the last error line.** When no other signal names a
  cause, kwatch reads the failing container's last error line and words the
  cause as likely. `rootcause.logLines: false` turns it off. See
  [Likely causes](/likely-causes).
- **Weekly summary.** One short message a week to one alert channel. Off
  until you set `weeklySummary.enabled`. See [Weekly summary](/weekly-summary).
- **Alertmanager receiver** <span className="kw-pro">Pro</span>. Alertmanager
  alerts attach to the incident of the workload they name. Off until you set
  `alertmanager.enabled`. See [Alertmanager](/alertmanager).
- **Rootly** joins the paging providers. See [Rootly](/channels/provider-guides/rootly).
- **Failed rollouts** are reported for DaemonSets too, with the cause and
  whether the previous version still serves.

## Upgrading to v1.4

Run **Upgrade** in the [installer](/kwatch-sh) as usual. These changes can
affect an existing install:

- **Outside the cluster, kwatch reaches port 443 only.** The NetworkPolicy
  allows DNS, the API server, the kubelets and HTTPS (443). Traffic to pods in
  the cluster works on any port (`networkPolicy.allowClusterEgress`, default
  `true`). A provider, probe target or proxy outside the cluster on another
  port needs `networkPolicy.extraEgressPorts` or `networkPolicy.extraEgress`.
  Opt out with `networkPolicy.enabled: false`. See
  [RBAC and deployment security](/operations/rbac-and-security).
- **The installer manifest no longer grants `*/*`.** `deploy.yaml` carries the
  same least-privilege list as the Helm chart. `deploy-no-secrets.yaml` is the
  same install with no Secret access at all; the installer picks it when you
  answer No to the Secrets question.
- **The digest key moves to the Secret `kwatch-digest-key`.** It no longer sits
  on the state volume, so a copy of the volume holds no key. kwatch moves an
  existing key on first start.
- **Redaction catches random-looking tokens and base64 log lines.** Tokens in
  unusual formats are redacted (`redact.entropy`, on by default; the
  `KWATCH_REDACT_ENTROPY` variable overrides it). Whole-line base64 log lines
  show `[redacted]`. Keep a harmless value readable with `redact.allow`, and
  add your own patterns with `redact.extraPatterns`. Init container arguments
  and connection strings in environment variables are redacted before they are
  cached. See [Security and data](/security-and-data).
- **`goMemoryMiB` in the `self-health` log is replaced by `goHeldMiB` and
  `goReservedMiB`.** Update any log query that reads `goMemoryMiB`. See
  [Production readiness](/operations/production-readiness).
- **Retention and size are configurable.** `state.retention.*` and
  `state.maxSizeMiB` replace the fixed values; the defaults are unchanged. See
  [State persistence](/operations/persistence-recovery).

Also new, all optional: `healthCheck.metricsToken` protects `/metrics`,
`state.encryption.enabled` encrypts the state file, `watch.configmaps: false`
removes ConfigMap access, and `upgrader.notifyProviders` picks who gets the
update notice. See [General configuration](/general-configuration).

## How the installer handles it

Run the installer and select your cluster:

```bash
bash <(curl -fsSL https://kwatch.dev/kwatch.sh)
```

- **A running `v0.10.x`.** The installer offers **Uninstall legacy kwatch and
  fresh-install**. It validates the target release, saves a timestamped backup
  Secret with your old configuration and manifests, shows its name, and
  continues only after you confirm. Re-enter your notification providers
  afterwards; credentials are stored in a Secret.
- **A running `v1.0.0` or newer.** Choose **Upgrade**. The configuration is backed
  up first, and a failed rollout is rolled back when possible.
- **Version.** The installer selects the newest Stable release by default.

See the [installer guide](/kwatch-manager) for every menu option.

## What changes on the first start

| Area | `v0.10.x` | `v1.0.0` |
| --- | --- | --- |
| State | In memory, lost on every restart | Kept on a 2Gi volume with <span className="kw-pro">Pro</span>; Community keeps it in memory |
| Replicas | Deployment default strategy | One replica with the `Recreate` strategy; no high availability in v1 |
| Credentials | Inline in the config | Only `${file:/absolute/path}` references to a mounted Secret; the installer does this for you |
| Endpoints | `/healthz`, `/health` | Adds `/readyz`, `/availabilityz`, `/metrics` (Pro; `404` in Community) and the opt-in `/status` |
| Memory | 128Mi limit | 512Mi limit |

Other things to know:

- There is no state to migrate. kwatch learns baselines from scratch and sends
  one startup summary instead of announcing every existing problem.
- Alert keys now read `kwatch-<cluster>-<incident key>`. An alert that `v0.10.x`
  opened in Opsgenie, PagerDuty or another keyed provider is not closed
  automatically; close it by hand once. Update any automation that matches
  the webhook `alertKey` or the `X-Kwatch-Alert-Key` email header.
- Several old keys no longer exist (`pvcMonitor.*`, `nodeMonitor.*`,
  `maxRecentLogLines`, `ignoreLogPatterns`, `ignoreFailedGracefulShutdown`).
  The `ignore*` lists still work but are deprecated; use
  [silences](/general-configuration#-silences--advanced-suppression).
- `alert.line` (LINE Notify) is ignored; the service was shut down.
- Telemetry is on by default and can be turned off with `telemetry.enabled: false`
  under **Edit settings**. The update check is controlled by
  `upgrader.disableUpdateCheck`. See [General configuration](/general-configuration#-anonymous-usage-stats).
- **Annotation prefix migration.** Since v1.1.0, kwatch reads annotations and
  labels under `kwatch.dev/` instead of `kwatch.io/`. Existing objects annotated
  with `kwatch.io/maintenance`, `kwatch.io/maintenance-until`, `kwatch.io/ack`,
  `kwatch.io/owner` or `kwatch.io/skip-probe` are no longer recognized. Re-annotate
  them with the `kwatch.dev/` prefix, or set the `maintenance.annotation` /
  `maintenance.untilAnnotation` config keys explicitly.
- Open the cluster port 10250 to the nodes if you run a NetworkPolicy: kwatch reads
  node stats directly from each kubelet.

## Permissions

The installer applies the read-only permissions kwatch needs. kwatch no longer
gets `nodes/proxy`, and `get` is granted only on namespaces, nodes, node stats
and metrics, and pod logs. Secrets are watched by default; set
`watch.secrets: false` to remove all Secret access. The license instance key
Secret needs only `get` and `update`. See
[RBAC and deployment security](/operations/rbac-and-security).

## If you applied manifests with kubectl

Use the installer; it is the recommended path. If you apply manifests yourself,
note that the Deployment selector changed: it now includes
`app.kubernetes.io/instance: kwatch`. Kubernetes does not allow a selector to
change on an existing Deployment, so delete the old Deployment first, then
apply the new manifests:

```bash
kubectl -n kwatch delete deployment kwatch
```

kwatch is down until the new manifests are applied.

## If you use Helm (advanced)

Helm is a short pointer here; the installer is the supported path. The chart
repository is `https://kwatch.dev/charts`, and the `v1.2.0` release ships
chart `1.2.0`. `helm upgrade` with your existing values from `v0.10.x` works.
The default `rbac.mode` is `least-privilege`; pass `--set rbac.mode=full` to
watch custom resources and kinds added later. The chart rejects unknown
values, so compare your values file with the chart's `values.yaml` before
upgrading. Chart values are listed in the
[chart README](https://github.com/abahmed/kwatch/blob/main/deploy/chart/README.md).

## Verify

1. `kubectl -n kwatch get pods,pvc`: the Pod is `Running` and, with Pro, the claim is `Bound`.
2. **View status** in the installer shows a healthy install and the license state.
3. The first startup summary arrives in your channel.

## Rolling back

When the installer replaces a `v0.10.x` install, it first saves a backup
Secret named `kwatch-legacy-backup-<timestamp>` (it shows the exact name) with
the old Deployment, ConfigMap and config. It keeps that Secret after the
uninstall, so you can read your old settings from it. The installer does not
restore a legacy install from it automatically.

To go back, run the installer again and install the earlier release, then
re-enter your notification providers using the backup as a reference.
`v0.10.x` does not read the new state file, so a rollback loses only what
`v1.0.0` learned. A Pro license ends cleanly: kwatch falls back to Community
and detection and alerting never stop.

## Moving from v1.1.0 to v1.2.0

Run the installer and choose **Upgrade**. Things to know:

- **`/status` is Pro.** In Community the page answers `402` and
  `healthCheck.statusEndpoint` is ignored. `/health` stays in every edition.
- **Community vs Pro.** `/metrics`, readiness probe failures, fix commands and
  recurrence lines are Pro. A Community message names the type of cause, never
  the object. Pro is free during early access.
- **New:** the [dashboard](/dashboard) (Pro, off by default), `oldProblemDays`
  (default 30), `app.environment`, `investigation.logs` and
  `investigation.sampleLogs`, scrubbed text in the flight recording, and
  `KWATCH_LOG_FORMAT`.
- **Removed reasons.** `ContainerCannotRun`, `Killed`, `DeploymentProgressingFalse`,
  `DeploymentAvailableFalse`, `StatefulSetConditionFailure`,
  `DaemonSetConditionFailure`, `ResourceHigh` and `ResourceCritical` are no
  longer raised. Rules that name them still load but match nothing;
  `kwatch lint --strict` fails on them.
- **ntfy** `priority` is unset by default (ntfy uses 3); it was 4.
- **Community provider choice.** With several providers, Community keeps a pager
  first, then chat, then email.
- **Logs.** In `text` format, info and warnings go to stdout and only errors to stderr.
