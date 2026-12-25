---
sidebar_position: 3
title: "kwatch configuration reference: namespaces, silences, RBAC"
sidebar_label: General Configuration
description: Configure kwatch monitors, alert routing, silences, grouping, and Secret-backed credentials for Kubernetes incident response.
keywords: [kwatch configuration, Kubernetes monitoring configuration, Kubernetes alerts, silences, alert routing, CRD, monitors, secrets]
pagination_next: null
pagination_prev: null
---

# ⚙️ General configuration

This is the complete settings reference. Most people only need to choose an
alert channel; the defaults already cover the common Kubernetes failures.

## 🗺️ Find a setting quickly

| You want to... | Start with... |
| --- | --- |
| Choose a notification destination | [Channels](/channels) |
| Watch fewer namespaces | [`namespaces`](#-general) |
| Ignore an intentional failure | [Silences](#-silences--advanced-suppression) |
| Group related incidents | [Correlation](#-correlation--incident-lifecycle) |
| Add a runbook link | [Custom templates and runbooks](#-custom-message-templates) |
| Sign in to the dashboard with your provider | [Dashboard sign-in](/dashboard-sso) |
| Show metrics and logs on incidents | [Metrics and logs](/observability) |
| Keep credentials safe | [Secret-backed credentials](#-secret-backed-credentials-are-required) |
| See every accepted key | [Complete configuration reference](/configuration-reference) |

### ✅ A safe change checklist

1. Change one setting.
2. Run `kwatch lint`.
3. Apply the config through `kwatch.sh` and wait for the Pod to become ready.
4. Use `kwatch lint --check` or `kwatch test-alert` after changing a provider.

Every default below is the value used by the binary unless the installation
method says otherwise. TLS, heartbeat, and active probes are opt-in. Metrics
API evidence is inspected automatically when the optional API is present.

The `kwatch.sh` installer stores configuration and credentials in Kubernetes
Secrets and applies changes to the managed workload. It can also enable a
`KwatchConfig` resource as a versioned configuration overlay.

kwatch comes in two editions, Community and Pro. Settings and sections marked
<span className="kw-pro">Pro</span> only take effect with a Pro license; Pro is free during
early access. See [Community vs Pro](/editions). The chart's default `rbac.mode: least-privilege` and
the other install defaults are described in [Production readiness](/operations/production-readiness).

Sensitive strings must use an exact `${file:/absolute/path}` reference to read
a file mounted from a Kubernetes Secret at startup.

> **The good news: you probably don't need this page.** Every option below has a safe
> default and works out of the box. Use this reference when you want to *change* something —
> fewer alerts, a different channel, a custom message — or when a term in an alert confuses
> you. After editing your `config.yaml`, run `kwatch lint` (add `--check` to also verify
> credentials for providers that support checks).
>
> A key kwatch does not recognise — a typo or an option removed in this release — does
> not stop startup. kwatch logs one warning per such key, naming the line in your file
> and the full path of the key (for example `line 4: app.clusterNmae`), so check the
> startup log after an upgrade. `kwatch lint --strict` rejects them instead.
> `activeProbeMonitor.recoveryThreshold` was removed (a probe resolves on its first
> success) and is now reported this way.
> Provider options are checked the same way against the provider catalog: an
> unknown `alert.<provider>` key logs a warning with its path and, for an
> obvious typo, a suggestion (`alert.slack.webhok ...; did you mean
> "webhook"?`). `kwatch lint` also warns, without failing, when no alert
> provider is configured.
>
> LINE Notify was removed: LINE shut the service down on 2025-03-31. An
> `alert.line` section is ignored, and kwatch logs a warning at startup.

---

## 🔧 General

Decide **what** to watch and **how often**. These are the knobs most people change first —
narrowing the watch list and turning off the noisy reasons.

| Parameter | What it does |
|:---|---|
| `resyncSeconds` | How often informers re-list everything (default: 300). It is a safety net for lost watch events, not the detection path; `0` turns it off, and any other value must be at least 30 so a typo cannot re-list every object every second |
| `namespaces` | 🔽 Deliver only incidents in these namespaces — or use `!kube-system` to deliver *everything except* it |
| `namespaceSelector` | 🏷️ Pick namespaces by K8s label selector (use *instead of* `namespaces`, not with it) |
| `reasons` | 🔽 Deliver only these reasons — or exclude some with `!` (e.g. `reasons: ["!Started"]`) |
| `runbooks` <span className="kw-pro">Pro</span> | 📚 Map a reason to a URL; it is added to the next steps of every matching incident |
| `severityByReason` / `severityByOwnerKind` <span className="kw-pro">Pro</span> | 🎯 Change how loudly an incident is delivered (see [Severity](#-severity)). Keys match case-insensitively |
| `maintenance.enabled` <span className="kw-pro">Pro</span> | ✅ Honor maintenance annotations (default: true) |
| `maintenance.annotation` | Annotation used to mark deliberate maintenance (default: `kwatch.dev/maintenance`) |
| `maintenance.untilAnnotation` | Optional RFC3339 expiry annotation (default: `kwatch.dev/maintenance-until`) |
| `ignore*` fields | 🔕 Deprecated filters (`ignoreContainerNames`, `ignorePodNames`, `ignoreContainerMessages`, `ignoreNodeReasons`, `ignoreNodeMessages`) — each becomes one silence rule; use `silences` below |

kwatch always watches every supported resource. `namespaces`, `namespaceSelector`,
`reasons` and `silences` only filter what is **delivered**: an incident is
delivered while at least one finding it explains is in scope and not silenced.
With Pro, state lives on a small disk (a PVC), not in ConfigMaps; the Community edition keeps state in memory.

#### 🔽 Filter by namespace

```yaml
# Watch only these namespaces
namespaces:
  - default
  - production

# Or exclude some (can't mix both).
# Quote every "!" entry: a bare !name is a YAML tag, not a string.
namespaces:
  - "!kube-system"
  - "!monitoring"
```

#### 🔽 Filter by reason

```yaml
# Only these reasons are delivered
reasons:
  - CrashLoopBackOff
  - ImagePullBackOff

# Or exclude some
reasons:
  - "!Started"
  - "!Killing"
```

#### 🔧 Maintenance mode <span className="kw-pro">Pro</span> {#-maintenance-mode}

Annotate an object (or a namespace) when a deliberate change should not notify:

```yaml
maintenance:
  enabled: true
  annotation: kwatch.dev/maintenance
  untilAnnotation: kwatch.dev/maintenance-until
```

Use `kwatch.dev/maintenance: "true"` (`true`, `1`, `yes` or `on`, case
insensitive; any other value such as `false`, `0`, `no` or `off` does not hold),
or set the until annotation to an RFC3339 time such as `2026-08-31T23:00:00Z`.
When both are set, the until time bounds the hold: after it passes the object
is no longer held. An incident is not delivered when all of its
findings are on annotated objects, or on objects in annotated namespaces. An
incident that also has a finding on an unannotated object is still delivered.
Invalid expiry values are ignored rather than suppressing incidents.

#### 🙋 Acknowledging an incident <span className="kw-pro">Pro</span> {#-acknowledging-an-incident}

Tell the thread you are on it, from the terminal:

```sh
kubectl annotate deploy/api kwatch.dev/ack="looking into it"
```

Put `kwatch.dev/ack` on the incident's root object or on any object that
fails in it. kwatch posts one update in the incident's thread,
`Acknowledged on deployment/api: "looking into it"`, and stops reminding
(including the page reminder) while the annotation is there. News still
goes out, and so does the resolve. Remove the annotation
(`kubectl annotate deploy/api kwatch.dev/ack-`) and kwatch posts
`Acknowledgement removed` and resumes its reminders.

- An incident that comes back within the repage window is the same
  incident and stays acknowledged. A new incident is not pre-acknowledged,
  but if the annotation is still on the object its announcement says so.
- The note is quoted as one line, without credentials, up to 200 bytes.
  kwatch does not say who set it: Kubernetes records the tool that wrote
  an object, not the person.
- kwatch only reads objects; the annotation needs no extra permission.

## 📱 App settings

Small but useful global options — mostly about **what alerts say** and how kwatch
talks to the outside world.

| Parameter | What it does |
|:---|---|
| `app.proxyURL` | 🔗 Proxy for outgoing HTTP requests. An invalid URL fails startup. A URL with credentials (`http://user:pass@host`) must be an absolute `${file:/path}` reference |
| `app.clusterName` | 🏷️ Name shown in alerts so you know which cluster |
| `app.disableStartupMessage` | Silence the "kwatch is alive" welcome message |
| `app.logFormatter` | Log format: `text` (default) or `json`. `json` writes one JSON object per log line (`ts`, `level`, `msg`, `caller`); `KWATCH_LOG_FORMAT=json` wins. In `text` format, info and warnings go to stdout and only errors to stderr. Any other value fails startup |
| `app.insecureSkipTLSVerify` | 🔓 Skip TLS verification on outbound HTTP (default: false) |
| `app.caBundlePath` | 📜 Path to a PEM CA bundle for outbound HTTP. A missing or invalid bundle fails startup |
| `app.hideProHints` | Remove every Pro hint from Community messages: the one Pro line on the first alert of an issue, the root-cause note and the Pro-check count in the startup message (default: false; the "Most likely cause" sentence stays). The installer keeps its count. The counts are computed in the cluster and never sent |
| `investigation.logs` <span className="kw-pro">Pro</span> | Read container logs as redacted, bounded evidence (default: true). `false` reads none and the dashboard shows the log section as turned off |
| `investigation.sampleLogs` <span className="kw-pro">Pro</span> | Sample a bounded slice of the logs of Running and Ready pods for a burst of errors, redacted (default: true) |
| `app.environment` | What the cluster is for: `production` (default) or `non-production`. A non-production cluster caps every incident at Needs attention, so nothing in it pages |
| `oldProblemDays` | Days after which a problem kwatch found already there at start is old: a low one opens no issue and is only counted, one that needs attention is lowered to Low (default: 30; `0` turns it off) |
| `app.communityProvider` | The alert provider the Community edition keeps when more than one is configured (Community sends to one provider; Pro sends to all). Empty keeps a pager provider first, then chat and the rest, then email, with the name breaking a tie. A name that is not a configured provider is warned about and falls back the same way. The startup log and `kwatch lint` show which provider is kept, for example `Community sends to: slack (inactive: pagerduty)` |

The startup message and the upgrade notice are each a single plain sentence
with one status emoji and no links, for example `🟡 kwatch v1.2.0 started.` and
`🟡 kwatch v1.4.0 is available; this cluster runs v1.3.0.`. A restart after an
internal failure, after a gap in monitoring, or after a state reset uses 🟠 and says which period
went unwatched. When there are problems that were already there at startup,
one startup summary lists them, page-tier problems included; the paging
tools and issue trackers below receive each page-tier announcement on its
own instead, since they never receive summaries. Problems that start at the
same moment are announced the same way: two or more announcements made in
one pass go as one roll-up that names them, each problem then gets its own
message when it changes or resolves, and the roll-up closes once all of
them have. Summaries and plain
notices are information,
not incidents: PagerDuty, Opsgenie, Squadcast, GoAlert, Zenduty, incident.io,
iLert and SIGNL4 (paging) and GitHub, GitLab, Gitea, Jira and ClickUp (issue
trackers) do not receive them, because nothing would ever close the alert or
issue they would open. Splunk On-Call, Alerta, Sensu Go, Datadog, New Relic,
SNS and Splunk HEC receive them as informational.

## 🔌 Kubelet and watched resources

| Parameter | What it does |
|:---|---|
| `kubelet.insecureSkipVerify` | 🔓 Skip kubelet serving certificate verification for direct node stats reads (default: false). Set it only when kubelet serving certificates are self-signed rather than signed by the cluster CA. **Risk:** kwatch sends its ServiceAccount token to every kubelet it reads, so with verification off a compromised or impersonated node could capture that token. kwatch logs a warning at startup when this is on. Mounted configuration only; a KwatchConfig cannot set it |
| `watch.secrets` | 🔐 Watch Secrets (values are replaced by keyed digests before caching; default: true). `false` stops the Secret watch, lists Secret as `disabled_by_config` in `/health` coverage and makes checks that need Secrets report that they cannot verify. The Helm value `watch.secrets` also removes Secret RBAC |

kwatch reads node stats directly from each kubelet over HTTPS (node
`InternalIP`, kubelet port, default 10250), so the kwatch Pod must reach
every node on that port. It needs `get` on `nodes/stats` and `nodes/metrics`;
`nodes/proxy` is not used or granted. When a kubelet cannot be read and the
cluster runs metrics-server, container CPU and memory come from there instead. If you use a NetworkPolicy, allow egress
to TCP 10250 on the nodes (the chart's default policy does this through
`networkPolicy.kubeletPort` and `networkPolicy.kubeletCIDRs`).

## 🔎 What kwatch reads by itself {#what-kwatch-reads}

These need no setting and nothing to install. Each is used when it is there
and silent when it is not; a read that is refused or blocked drops only the
findings that need it.

| Source | What kwatch learns from it |
|:---|---|
| kube-proxy's health page on every node (TCP 10256) | A node whose kube-proxy stopped or no longer updates its rules, where later Service changes are lost |
| Metrics of the cluster DNS pods (TCP 9153) | Slow answers, `SERVFAIL` rates, and a resolver DNS forwards to that is slow or fails its health check |
| Metrics of ingress and gateway pods (ingress-nginx, Traefik, Istio and Envoy Gateway) | How many requests to a Service fail and how long they take. Failed requests become an alert only when no pod is behind the Service, or when they began right after the gateway's configuration was edited |
| Metrics of databases, caches and queues: the exporters of MySQL, PostgreSQL, Redis, MongoDB and Kafka, and RabbitMQ's own page | Why a store turns its callers away: it is read-only, or its connections or memory are used up, a save or replica link failed, or publishers are held back. It raises no alert by itself; it is used only when a caller fails with that same refusal |
| Routes in the ConfigMap of a gateway run as a plain workload (nginx, HAProxy, Caddy, Spring Cloud Gateway) | Which Services the gateway sends traffic to, so a routed workload at zero replicas is reported as one behind an Ingress is. Only the Service names are kept |
| Policies of Istio, Linkerd and Cilium | Whether a written rule denies a call that fails. Only a rule that denies that exact call is named; anything kwatch cannot decide is left out |
| KEDA triggers, and queue names in plain environment values and flags | Which queue a workload reads, so its backlog can be looked up in the metrics backend below |

When a call to a Service fails, kwatch also tests the path to it once from its
own Pod: the name, the Service's address, and up to four of its Ready pods.
Each test is one DNS lookup or one TCP connection that sends nothing. It is
skipped when a NetworkPolicy restricts one of those pods, or when the Service
has the `kwatch.dev/skip-probe: "true"` annotation.

With a NetworkPolicy of your own, allow egress to TCP 10256 on the nodes (the
chart's policy does this through `networkPolicy.kubeProxyHealthPort`) and to
the metrics ports of your gateway and exporter pods.

### Slow services

kwatch notices a Service that became slow when its gateway, or the application
itself, publishes standard request-duration histograms. An application is read
when its pods carry the `prometheus.io/scrape: "true"` annotation. It alerts
when most requests stay slow for several readings in a row, they were fast
before, and kwatch can read the cause directly. A slow Service without a known
cause is shown on the dashboard only.

## 💓 Health checks

Endpoints kwatch serves so you can see it's alive and grab Prometheus metrics (Pro). These
(plus the opt-in `/status`) are the only HTTP endpoints; there are no profiling or test-alert endpoints.

| Parameter | What it does |
|:---|---|
| `healthCheck.enabled` | ✅ Health endpoints (default: true) |
| `healthCheck.port` | Port to serve health on (default: 8060) |
| `healthCheck.metricsToken` | Bearer token `/metrics` requires on the health port. Use a `${file:/path}` reference. Empty leaves `/metrics` open; `/healthz` and `/readyz` stay open. `KWATCH_METRICS_TOKEN` overrides it. The chart reads it from `metrics.tokenSecret` |
| `healthCheck.statusEndpoint` | Serve the read-only `/status` view (default: false; `/status` is 404 otherwise). Needs `healthCheck.enabled`. Not available in `KwatchConfig` |

**Endpoints:**
- `GET /healthz` — ✅ Liveness
- `GET /readyz` — ✅ Readiness. Ready when the state lock holder has restored
  its on-disk state, configured required sources, and synchronized
  required informer caches. Optional API absence remains degraded and does not
  fail readiness. An unrecoverable required startup or cache failure causes the
  active process to stop so Kubernetes can restart or replace it.
- `GET /availabilityz` — ✅ Deployment availability. A state lock holder,
  or a Pod still waiting for the state lock, can pass the rolling-update probe.
- `GET /health` — JSON containing overall status, state lock status, component
  states, and bounded degradation reasons.
- `GET /status` — only with `healthCheck.statusEndpoint: true` (404 otherwise). 🔎 What is wrong right now, read-only: open incidents,
  control plane, upgrade readiness, zone health and what
  kwatch cannot see. <span className="kw-pro">Pro</span> Add `?format=json` for JSON. In Community both formats answer `402` (text says the page is part of Pro; JSON is `{"error":"pro_required"}`). It uses no new
  RBAC and writes nothing. It shows object names (workloads, nodes, PDBs,
  webhooks) to anyone who can reach the health port, so keep that port
  inside the cluster and read it through
  `kubectl port-forward deploy/kwatch 8060:8060`. The chart's optional
  NetworkPolicy (on by default) limits the port to the release namespace,
  `networkPolicy.kubeletCIDRs` and `networkPolicy.healthIngressFrom`. It never shows
  Secret values.
- `GET /metrics` — 📊 <span className="kw-pro">Pro</span> Prometheus-format metrics. In Community it answers `404` and kwatch logs once that it is part of Pro. It does not require Prometheus to be
  installed. Every series has a production writer; labels are a fixed, bounded set.

| Metric | Type | Labels | Meaning |
|:---|:---|:---|:---|
| `kwatch_incidents_total` | counter | `action` = `announce`, `update`, `resolve` | Incident lifecycle decisions |
| `kwatch_incidents_open` | gauge | none | Incidents not yet resolved |
| `kwatch_investigations_total` | counter | `result` = `done`, `skipped`, `late`, `timeout` | Announcement investigations (log excerpts and similar evidence) by outcome |
| `kwatch_unexplained_total` | counter | `kind` = `event`, `incident` | Failures kwatch could not explain: Warning events whose reason it has no entry for, and incidents whose cause is not clear; the reasons are in /status |
| `kwatch_edition_rebuilds_total` | counter | `result` = `success`, `retry`, `failed` | In-process rebuilds after a license edition change: success once the new generation serves, retry per transient step retry, failed when a rebuild gave up and the process exits |
| `kwatch_panics_recovered_total` | counter | `stage` = `detector`, `incident`, `compose`, `announce` | Panics contained on the decision path; the affected entity or area is skipped for that pass and monitoring continues |
| `kwatch_delivery_notifications_total` | counter | none | Notification attempts |
| `kwatch_delivery_dropped_total` | counter | none | Notifications no provider accepted: dead-lettered, failed with no fallback left, dropped by a full queue, or dropped before delivery started |
| `kwatch_delivery_retries_total` | counter | none | Delivery retry attempts |
| `kwatch_delivery_terminal_errors_total` | counter | none | Deliveries that failed with no fallback left |
| `kwatch_delivery_dead_letters_total` | counter | none | Dead-lettered deliveries |
| `kwatch_delivery_resolves_lost_total` | counter | none | Resolves given up on (dead-lettered, expired or dropped by a full queue); the alert they would have closed may stay open |
| `kwatch_delivery_queue_saturated_total` | counter | none | Delivery queue saturation events |
| `kwatch_delivery_pending_dropped_total` | counter | none | Notifications dropped before delivery started (pending queue full, or shutdown before start) |
| `kwatch_delivery_budget_folded_total` | counter | none | Notifications folded into the overflow digest by the hourly budget |
| `kwatch_delivery_digest_skipped_total` | counter | none | Overflow digests not sent because the provider skips plain messages |
| `kwatch_delivery_queue_depth` | gauge | `provider` = configured provider name | Jobs waiting in that provider's delivery queue |
| `kwatch_delivery_outbox_depth` | gauge | none | Persisted delivery jobs not yet delivered or given up |
| `kwatch_delivery_deferred_total` | counter | none | Jobs left in the outbox at shutdown for the next session |
| `kwatch_tracker_untracked_total` | counter | none | Issue creates whose response did not name the new issue, so the issue cannot be closed on resolve |
| `kwatch_pipeline_decision_lag_seconds` | histogram | none | Time from an observation batch being submitted until its decisions are applied |
| `kwatch_delivery_outbox_dropped_total` | counter | none | Persisted delivery jobs dropped by the outbox size or age bound |
| `kwatch_delivery_outbox_write_failures_total` | counter | none | Failed writes of the persisted delivery outbox |
| `kwatch_audit_dropped_total` | counter | none | Audit entries dropped because the audit queue was full |
| `kwatch_license_state` | gauge | `state` = `community`, `invalid`, `pending`, `active`, `grace`, `expired`, `revoked`, `conflict` | 1 for the current licensing state, 0 for the others (leader only) |
| `kwatch_license_expiry_timestamp_seconds` | gauge | none | License expiry as a Unix timestamp; 0 without a license |
| `kwatch_license_renewals_total` | counter | `result` = `success`, `rejected`, `error` | License activation and renewal attempts |
| `kwatch_heartbeat_failures_total` | counter | none | Heartbeat pings that failed or were rejected |
| `kwatch_kubelet_stats_failures_total` | counter | none | Kubelet stats summary reads that failed, one per node per round |
| `kwatch_storage_resets_total` | counter | `reason` = `schema_mismatch`, `unreadable` | State files set aside (or deleted) and recreated at open |
| `kwatch_storage_corrupt_records_total` | counter | none | Stored values skipped because they did not decode |
| `kwatch_storage_expired_total` | counter | none | Stored entries deleted by retention |
| `kwatch_storage_evicted_total` | counter | none | Stored entries deleted to meet the size cap |
| `kwatch_storage_rewrites_total` | counter | none | Times the state file was rewritten while running to shrink it |
| `kwatch_storage_file_bytes`, `kwatch_storage_free_bytes` | gauge | none | State file size and its free pages, after the last compactor pass |
| `kwatch_storage_write_failures_total` | counter | none | Pipeline storage batches with at least one failed write |
| `kwatch_informer_handler_panics_total` | counter | none | Recovered informer handler panics |
| `kwatch_optional_api_unavailable_total` | counter | none | Optional APIs missing at watcher setup |
| `kwatch_watcher_syncs_total`, `kwatch_watcher_sync_failures_total` | counter | none | Dynamic watcher cache syncs and failures |
| `kwatch_component_degradations_total` | counter | none | Optional component degradations |
| `kwatch_component_stalls_total`, `kwatch_component_unexpected_stops_total` | counter | none | Required component stalls and unexpected stops |
| `kwatch_shutdown_timeouts_total` | counter | none | Component shutdown timeouts |
| `kwatch_source_unavailable_total` | counter | none | Required monitor sources unavailable |
| `kwatch_leadership_acquisitions_total`, `kwatch_leadership_losses_total`, `kwatch_leader_takeovers_total` | counter | none | State lock transitions |
| `kwatch_telemetry_attempts_total`, `kwatch_telemetry_successes_total`, `kwatch_telemetry_retries_total` | counter | none | Usage stats |
| `kwatch_telemetry_failures_total` | counter | `reason` = `state_read`, `invalid_identity`, `network`, `http_status`, `state_write` | Usage stats failures |
| `kwatch_rendered_details_omitted_total` | counter | none | Provider detail sections omitted by bounds |
| `kwatch_leadership_rejoins_total` | counter | `result` = `success`, `failed` | In-process rejoins of leader election after the Lease was lost: success once the new generation serves, failed when the rejoin gave up and the process exits |
| `kwatch_redacted_values_total` | counter | none | Sensitive values redacted before rendering |
| `kwatch_redacted_entropy_total` | counter | none | Values redacted because they look random (`redact.entropy`) |

The process also exposes the standard Go runtime and process collectors.

Informer caches trim Kubernetes `managedFields` metadata at ingestion time to
reduce memory on apply-heavy clusters: only the entry of the most recent
writer is kept (plus the most recent spec writer when that is a different
entry), without its field sets. kwatch uses it to name who made a change
(for example `argocd-controller` or `kubectl-client-side-apply`) and to link
an object to the manager that owns its spec. Labels, annotations, spec,
status, resource versions, and deletion metadata remain intact.

> **Know when alerts are being lost.** A notification that no provider accepted is
> counted in `kwatch_delivery_dropped_total`. Alert on the counter: it is the difference
> between "no incidents" and "no deliveries". Queued deliveries are also kept in a
> persisted outbox (at most 2048 jobs, none older than 24 hours); the two
> `kwatch_delivery_outbox_*` counters show when it drops a job or cannot write.

### 📬 Delivery behaviour

- **Retries.** A transient failure (network error, timeout, 5xx, rate
  limit) is retried with the provider's backoff for up to 24 hours through
  the persisted outbox, then dropped and counted. A permanent rejection is
  not retried.
- **Provider health.** Each provider reports a `provider-<name>` component
  on `/health` with `provider_unavailable`, `provider_rejected` or
  `provider_rate_limited`. The `kubelet-stats` and `config-overlay`
  components report their own reasons (see below).
- **Hourly budget.** Each provider announces at most
  `alert.<provider>.hourlyBudget` new conversations per hour (integer >= 0,
  default 60, `0` means unlimited). Announcements over the budget, and the
  later updates and resolve of a folded conversation, are summarized in one
  overflow digest instead of one message each. Updates and resolves of
  announced conversations are never counted. There is no global default;
  set it per provider.
- **Routing.** <span className="kw-pro">Pro</span> A provider's `routes` (namespaces, severities, reasons, owners;
  reasons compare ignoring case) decide which incidents it is sent. A
  conversation then stays with the providers that received its
  announcement: every later update and the resolve go to exactly those
  providers, even though a resolve names no reasons. After a restart,
  when delivery has forgotten who was told, a resolve is judged on the
  parts of its route it carries. Startup summaries, roll-ups, namespace
  outage messages, restored-incident summaries and digests match a
  provider's route when the route would match at least one problem they
  name. The closing messages of those carry no problems and follow the
  summary they close. Plain notices go to every provider.
- **Routing by owner.** <span className="kw-pro">Pro</span> Label or annotate a workload, or its namespace,
  with `kwatch.dev/owner: payments`, and give a provider a route for it:

  ```yaml
  alert:
    slack:
      webhook: https://hooks.slack.com/services/T000/B000/payments
      routes:
        - owners: ["payments"]
    pagerduty:
      routingKey: "..."
      routes:
        - owners: ["platform"]
        - severities: ["critical"]   # no owner asked: the default route
  ```

  An incident's owner is the value on its root (the label first, then the
  annotation), else on what owns the root, up the owner chain (so a failing
  Pod takes its Deployment's), else on the root's namespace. An incident
  with no owner goes only to routes that do not list `owners`, the default
  routes. A route that lists `owners` still needs every other field it sets
  (namespaces, severities, reasons) to match. A provider with no routes
  still gets everything. Owners compare ignoring case. A conversation stays
  with the providers that heard its announcement, even if the owner is
  edited later. Digests, roll-ups and summaries match when one problem
  they name matches.
- **Pages are never folded.** Page-tier messages (route severity
  `critical`) and the resolves of paged incidents are exempt from the
  hourly budget, because a pager skips the overflow digest and a folded
  page would reach nobody.
- **Fallbacks.** A fallback is not used for what only the primary can do:
  a pager or issue tracker keeps being retried for the opening and
  resolve of an alert, and a paging provider is never the fallback for a
  plain notice or summary, which it would silently skip.
- **Rate limits and waits.** A `Retry-After` on a 429 or 503 is honoured.
  A 429 without one backs off exponentially (5 s doubling to 5 min, with
  jitter) instead of retrying every few seconds.
- **Evidence policy.** Text a pod wrote (quoted errors, log lines)
  is shown with credentials removed; there is no switch to show them.
  Private addresses (`10.x`, `172.16-31.x`, `192.168.x`, `fc00::/7`,
  `fe80::`) are shown too: a pod or service IP is no secret and helps
  debugging. When kwatch knows what an IPv4 address belongs to, it adds
  the owner after it, as in `dial tcp 10.0.3.4:5432 (db/postgres):
  connection refused`: the Service (ClusterIP), Pod (pod IP) or Node
  (InternalIP). Credentials are always redacted. Resolves and pages go
  ahead of routine messages
  in a provider's queue.
- **Digest wording.** The digest says how many notifications were folded,
  counted per reason (the most common reasons first, the rest as
  "+N other kinds"), so a channel never receives a bare update for an
  incident it was not told about. Providers that skip plain messages skip
  the digest (`kwatch_delivery_digest_skipped_total`).
- **Opened and resolved.** An incident that opens and resolves before its
  announcement is sent is delivered as one combined "opened and resolved"
  message instead of two.
- **Broken provider config fails startup.** A provider that is configured
  but cannot be constructed makes kwatch refuse to start (and
  `kwatch lint` fail) instead of running with alerts going nowhere.
- **Roots.** Failures of an external endpoint several workloads depend on,
  and errors shared by several workloads, are reported as their own root
  cause, with the affected workloads folded into one incident.
- **Paging keys.** Paging providers (and Alerta) use a stable
  deduplication key made of the root and the mode (`kwatch-<cluster>-`
  followed by root and mode), so the same problem maps to the same alert
  after a state store reset and is resolved rather than duplicated.

### 🩺 Health reasons

`/health` reports each component with a state and a reason from a fixed
vocabulary; raw errors stay in the logs. A reason that is not in this list is
reported as `component_failed`.

| Reason | Meaning |
|:---|---|
| `component_failed` | A component failed for a reason that has no more specific code |
| `component_stalled` | A required component stopped reporting progress |
| `component_stopped` | A component stopped unexpectedly |
| `timeout`, `canceled` | A component call hit its deadline, or was canceled |
| `cache_sync_pending`, `cache_sync_timeout`, `cache_sync_failed` | An informer cache is still syncing, did not sync in time, or failed to sync |
| `source_not_configured` | A source was not configured before it was needed |
| `permission_denied` | A required permission is missing |
| `optional_permission_denied` | An optional permission is missing; readiness is not affected |
| `api_unavailable` | A required API is not available |
| `optional_api_unavailable` | An optional API (for example Gateway API or the `KwatchConfig` CRD) is not installed |
| `watcher_failed` | A dynamic watcher failed |
| `persistence_restore_failed` | Saved state could not be read back, for example the delivery outbox |
| `storage_reset` | The state file had another schema version or was unreadable and was set aside as `state.db.corrupt` and recreated |
| `storage_over_cap` | Data that is never evicted keeps the state store over its size cap |
| `provider_unavailable` | The `provider-<name>` component could not reach its provider (transient failures; the job stays queued) |
| `provider_rejected` | The `provider-<name>` component's provider refused a message permanently, for example a revoked token |
| `provider_rate_limited` | The `provider-<name>` component's provider is rate limiting kwatch |
| `heartbeat_failed` | A heartbeat ping failed or was rejected |
| `kubelet_unreachable`, `kubelet_partially_unreachable` | The `kubelet-stats` component could reach no node's kubelet, or only some of them, in the last stats round; only usage attributes are affected |
| `config_overlay_invalid` | The `KwatchConfig` overlay is invalid; kwatch runs on the mounted configuration (`config-overlay` component), or the watcher rejected an edit without restarting (`crd-watcher` component) |
| `leadership_lost`, `shutdown` | Why the state lock was lost or the process ended |

The vocabulary also allows `source_configuration_failed`, `discovery_failed`,
`persistence_write_failed`, `provider_shutdown_timeout` and `rate_limited`.

The `coverage` object in `/health` lists resource kinds that are not watched,
each with one of `permission_denied`, `api_unavailable`, `sync_timeout`,
`budget_exceeded`, `object_cap_reached` or `disabled_by_config` (for
example Secrets with `watch.secrets: false`). Its `reasons` field counts
kinds per reason, so the counts stay complete when the kind list is cut at
50.

## 🔐 Kubernetes permissions and graceful degradation

kwatch never needs write access to monitored workloads. The chart value
`rbac.mode` selects how the read-only ClusterRole is built:

| Mode | What it grants |
|:---|---|
| `full` (opt in with `--set rbac.mode=full`) | `list` and `watch` on every resource in every API group, so any built-in kind and any CRD, including ones installed later, can be watched |
| `rbac.tools` (chart default `true`) | Adds the read grants for the tool CRDs (Argo CD, Flux, cert-manager and the rest). With `false` they are dropped and those tools show as `not_readable` under `coverage.tools` |
| `least-privilege` (chart default, and the list in the installer's `deploy.yaml`; `deploy-no-secrets.yaml` is the same without Secrets) | An explicit `list`/`watch` set for the kinds kwatch understands. Kinds outside it are reported as `permission_denied` in `/health` coverage, detectors that need them stay silent, and custom resources are not covered |

In both modes:

- `get` is granted only where kwatch reads a single object: `namespaces`,
  `nodes`, `nodes/stats`, `nodes/metrics` and `pods/log`. There is no wildcard
  `get`, which would also match subresources such as `pods/exec`.
- `get` on the non-resource URLs `/readyz` and `/metrics` lets kwatch read the
  API server's health and request counters.
- `get` on `leases` in `kube-system` is granted by a namespaced Role, so
  kwatch can see whether the scheduler and controller-manager are alive.
- `list` and `watch` on `kwatchconfigs` (only when the CRD overlay is
  enabled) is a namespaced Role in kwatch's own namespace, rendered in
  both `least-privilege` and `full` modes (in `full` mode it repeats what
  the wildcard already allows, which is harmless).
- `get` on `pods` is granted only in kwatch's own namespace, to explain why
  the previous kwatch Pod restarted.
- `get` and `update` on Leases are limited by name to kwatch's own state lock
  Lease; `create` is granted on Leases in kwatch's namespace because RBAC
  cannot limit it by name.
- `create` on `selfsubjectaccessreviews` lets kwatch audit its own
  permissions.
- Secrets are covered by the grant but their values are hashed in the
  informer transform: each value is replaced by a keyed digest before the object is cached, and the key is kept in the Secret `kwatch-digest-key`.

**Secrets: the trade-off.** Watching Secrets is on by default, so by
default kwatch's ServiceAccount can read every Secret in the cluster. The
chart prints a warning after install and kwatch logs one INFO line at
startup while Secrets are watched. `rbac.mode: least-privilege` (the chart default) alone does
not remove the access; only `watch.secrets: false` (or No to the installer's Secrets question) does. It lets kwatch
notice that a Pod references a missing Secret, that a changed Secret
(by value hash, never by value) may explain a restart, and that a
certificate Secret has expired. The cost is RBAC: the default Secret
grant lets the kwatch ServiceAccount `list` and `watch` Secrets in every
namespace, so anyone who can run code as that account, or who can read its
token, can read Secret values through the API. kwatch itself keeps only
keyed digests, but the permission exists. Helm release Secrets (type
`helm.sh/release.v1`) are large and often hold rendered values; a field
selector `type!=helm.sh/release.v1` keeps them out of the watch where the
Secret informer supports it. To opt out entirely, set `watch.secrets: false`
(see below) or export `KWATCH_WATCH_SECRETS=false`; the chart then also
removes every Secret permission.

Set `watch.secrets: false` (chart value and configuration field) to run
without any Secret permission. kwatch then starts no Secret watch, lists
`secrets` as `disabled_by_config` in the `/health` coverage without degrading
health, and checks that need Secrets (missing Secret references, certificate
expiry) report that they cannot verify. Because RBAC cannot remove one
resource from a wildcard, the chart uses the explicit least-privilege list in
that case, even in `full` mode.

Optional sources are reported as `optional_api_unavailable` or
`optional_permission_denied` when an API is not served or a permission is
missing; kwatch continues with the remaining
sources. Prometheus, a service mesh, and a
cloud-provider API are not required for core Kubernetes object monitoring.
See [Production operations](/operations/rbac-and-security)
for the full list.

The interactive `kwatch.sh` manager downloads the matching
`deploy/feature-catalog.tsv` from the installed release and caches it in a
separate ConfigMap. Run `kwatch.sh features` (or choose **Show capabilities**)
to see the available IDs, dependencies, and plain-language descriptions;
the catalog is informational and does not change runtime behavior.

Guided notification setup uses `deploy/provider-catalog.tsv`. It covers every
supported provider and documented provider field, and marks every credential
field as Secret-backed. It can also describe provider-specific choice groups,
conditional fields, and at-least-one destination groups (for example, one
authentication method requiring a channel). The installer interprets those
relationships generically, so adding a new provider does not require
provider-specific shell logic. Provider credentials never appear in the
general configuration catalog.

Missing optional endpoints and permissions are visible on `/health` as
degraded components or in its `coverage` object, without becoming fabricated
incidents.

## 🌱 Environment variables

kwatch reads these variables. The installer and the chart set the ones
they need; set the others yourself when you run the binary another way.
Booleans accept `true`/`false`, `1`/`0`, `on`/`off` and `yes`/`no` in any
letter case; an empty value counts as unset, and any other text fails startup
(except `SKIP_UPGRADE_CHECK`, where it is logged and ignored).

| Variable | What it does |
|:---|---|
| `CONFIG_FILE` | Path of the mounted `config.yaml`. Unset runs on the built-in defaults; set to a missing file stops startup |
| `KWATCH_WATCH_SECRETS` | `false` stops the Secret watch (see Kubernetes permissions); `true` leaves the file's setting alone |
| `KWATCH_CRD_ENABLED` | Overrides `crd.enabled` in both directions; the chart sets it from `config.crd.enabled` |
| `KWATCH_WATCH_CONFIGMAPS` | `false` stops the ConfigMap watch and removes ConfigMap access; `true` leaves the file's setting alone. The chart sets it from `watch.configmaps` |
| `KWATCH_METRICS_TOKEN` | Bearer token `/metrics` requires. Wins over `healthCheck.metricsToken` |
| `KWATCH_REDACT_ENTROPY` | Turns entropy redaction on or off. Wins over `redact.entropy` |
| `KWATCH_TELEMETRY` | `false` turns anonymous usage stats off |
| `KWATCH_LICENSE_KEY` | The kwatch Pro license key. Wins over `license.key`; the chart fills it from a Secret |
| `SKIP_UPGRADE_CHECK` | A true value turns the update check off, like `upgrader.disableUpdateCheck` |
| `CI` | Any value except empty, `false`, `0`, `no` or `off` marks a CI environment: telemetry is never sent |
| `KWATCH_DATA_DIR` | Directory of the state file (default `/var/lib/kwatch`) |
| `KWATCH_VOLUME_LIMIT` | Size limit of the data volume as a Kubernetes quantity such as `2Gi`; the chart sets it for `emptyDir`. An unreadable value fails startup |
| `KWATCH_MEMORY_LIMIT` | Container memory limit in bytes (the chart sets it from the limit); kwatch sets the Go soft limit to 90% of it. Not a positive number fails startup. An explicit `GOMEMLIMIT` wins |
| `KWATCH_INSTALLATION_ID` | Names this installation; the state lock Lease is `<id>-leader` |
| `KWATCH_LEADER_ELECTION_NAME` | Exact name of the state lock Lease. With `POD_NAME` set, this or `KWATCH_INSTALLATION_ID` is required, so two installations never share a Lease |
| `POD_NAME` | The Pod's name, used as the state lock identity (falls back to the host name) and to explain the previous Pod's restart |
| `POD_NAMESPACE` | The namespace kwatch runs in: its Lease, `KwatchConfig` and own-namespace reads (falls back to `kwatch`) |
| `POD_UID`, `NODE_NAME` | Recorded in the runtime session, to tell a node disruption or rollout from a crash |

## 🔑 License

Setup is through the installer's **License / Pro** menu (run `bash <(curl -fsSL https://kwatch.dev/kwatch.sh)` and choose **Add or replace key**). One license covers one cluster. See [Community vs Pro](/editions) and [License](/license).

Without a key kwatch runs the Community edition and makes no license call.
With a key, the leader replica activates it against `https://api.kwatch.dev`
(HTTPS egress, through `app.proxyURL` and `app.caBundlePath` like other
outbound calls) before it builds its components, then renews it daily. The
lease is cached in the state file, so a restart or a short outage keeps Pro.
Leases last 3 days and an expired lease gets a 4 day grace period, so a
cluster that cannot reach the license server keeps Pro for at most 7 days.
The local clock is tracked and persisted, so setting it back never extends a
lease, and a key extended on the server keeps working past its own expiry.

| Parameter | What it does |
|:---|---|
| `license.key` | The license key. Use `${KWATCH_LICENSE_KEY}`; the `KWATCH_LICENSE_KEY` variable wins over the file. The key is never logged, only the masked license ID |

kwatch keeps its instance key in the Secret `kwatch-license-instance` in its
own namespace (the chart grants `get` and `update` on that one Secret, in both RBAC modes). `/status` shows a
License section, notices go to your alert providers once per change (license
ending at 14 and 3 days, grace, Pro disabled with the reason, Pro enabled),
and the installer's **License / Pro** menu shows the state. Removing the key
there (and uninstalling) releases the cluster binding so the key can move to
another cluster; the running leader notices through the `deactivated-at` field of that Secret and
falls back to Community.

## 🔄 Upgrader

At startup kwatch quietly asks "is there a newer version?" and mentions it. Turn it off if
you manage updates yourself (e.g. you pin images).

| Parameter | What it does |
|:---|---|
| `upgrader.disableUpdateCheck` | 🔕 Don't check for new kwatch versions |
| `upgrader.notifyProviders` | Names of configured alert providers that receive the update notice. Empty sends it to every provider. An unknown name fails validation |

## 📡 Anonymous usage stats

Telemetry is **on by default** in official builds. kwatch sends a small
pseudonymous heartbeat so the project can estimate adoption.

**What is sent.** One HTTPS `POST` with a JSON body of exactly two fields:

```json
{"cluster_uuid": "<installation ID>", "kwatch_version": "<version>"}
```

The installation ID is a one-way, salted SHA-256 hash of the cluster's
`kube-system` namespace UID, so the UID itself never leaves the cluster. It is
stable across reinstalls and cannot be linked to a license. It is kept in
kwatch's state file. The field is named `cluster_uuid` for wire
compatibility. No cluster name, namespace, resource name, node count,
configuration, provider setting, log line or incident is sent. As with any
HTTPS request, the receiving service sees the connection's source address and
the `User-Agent` `kwatch-telemetry/1`.

**Where and how often.** To `https://api.kwatch.dev/telemetry/heartbeat`,
from the active replica, using kwatch's configured outbound HTTP client
(`app.proxyURL`, `app.caBundlePath`). The first heartbeat is sent shortly after
startup, then at most once every 7 days (the last successful send is stored in
the state file). A failed attempt is retried after 1, 5, 15, 30 and then 60
minutes. Each attempt times out after 3 seconds, and a failure never affects
monitoring.

| Parameter | What it does |
|:---|---|
| `telemetry.enabled` | ✅ Send anonymous usage stats (default: `true`) |

**How to disable it.** Set `telemetry.enabled: false` in the configuration, or
set the environment variable `KWATCH_TELEMETRY` to `false`, `0`, `off` or `no`.
An unrecognized value (a typo such as `flase`) fails startup with a clear
error instead of being ignored.
Development builds, recognized CI environments (`CI` is set) and installs
without a state store do not send telemetry. At startup kwatch logs one line
naming the endpoint and either that it is enabled or why it is skipped
(`disabled`, `disabled_env`, `dev_build`, `ci_environment`). Outcomes are
counted by `kwatch_telemetry_attempts_total`, `_successes_total`,
`_retries_total` and `kwatch_telemetry_failures_total{reason}`.

---

## 📊 Monitors

kwatch always watches every supported resource; there are no per-resource monitor
switches. Two optional checks have their own settings: active probes and the
heartbeat.

### 🌐 Active Probes <span className="kw-pro">Pro</span> {#-active-probes}

Besides your own probes, kwatch reads the API server's `/metrics` and the
cluster DNS pods' metrics port (9153). Both are optional: without access to
them only those findings are dropped.

Active probes are opt-in and target only endpoints explicitly listed by the
operator by default. Set `autoServices: true` to probe ClusterIP Services
from inside the kwatch Pod: one TCP connection per Service, to its first
advertised port. HTTP is not used, and at most 200 Services are probed per
round, so a large cluster cannot turn probing into a scan. A target must fail
`failureThreshold` consecutive checks before alerting; it resolves on the
first successful check.

Set `autoDependencies: true` to probe the dependencies outside the cluster
that pods are configured to call: kwatch reads host and port from environment
values that look like a URL or a `host:port` (user names, passwords and paths
never leave the value) and opens a TCP connection from its own Pod. A
dependency that refuses connections is then named as the cause of the pods
that call it, with the probe as proof.

<span className="kw-pro">Pro</span> With `dependencyTLS: true`, kwatch also starts a TLS handshake with a dependency on a TLS port, sending no application bytes. An expired certificate, a certificate for another name or a route that does not exist names the dependency as the cause. A connect slower than `dependencySlowMs` is noted. A slow connect, or a certificate kwatch does not trust, is blamed only when the callers' own errors say the same, worded "from kwatch".

Explicit `http`, `tcp`, and `dns` targets are the recommended low-noise mode.
`autoServices` is opt-in. It reads Services from kwatch's in-memory
inventory, so it adds no API requests.

| Parameter | What it does |
|:---|---|
| `activeProbeMonitor.enabled` | ✅ Run configured application probes (default: false) |
| `activeProbeMonitor.intervalSeconds` | ⏱️ Seconds between probe rounds (default: 30) |
| `activeProbeMonitor.timeoutSeconds` | ⏱️ Timeout for each probe (default: 5) |
| `activeProbeMonitor.failureThreshold` | 🔁 Consecutive failures before alerting (default: 3) |
| `activeProbeMonitor.autoServices` | 🔗 Probe each ClusterIP Service's first TCP port automatically, at most 200 per round (default: false) |
| `activeProbeMonitor.excludeNamespaces` | 🚫 Namespaces `autoServices` and `autoDependencies` skip entirely |
| `activeProbeMonitor.autoDependencies` | 🔌 Probe the endpoints outside the cluster that pod environments name, over TCP (default: false) |
| `activeProbeMonitor.dependencyTLS` <span className="kw-pro">Pro</span> | 🔐 Also handshake TLS, with no application bytes, with dependencies on a TLS port (default: false) |
| `activeProbeMonitor.dependencySlowMs` <span className="kw-pro">Pro</span> | 🐢 Connect time in milliseconds past which a dependency counts as slow; `0` turns it off (default: 1000) |
| `activeProbeMonitor.http` | 🌐 Explicit HTTP targets with optional status and latency limits |
| `activeProbeMonitor.tcp` | 🔌 Explicit TCP targets |
| `activeProbeMonitor.dns` | 🔎 Explicit DNS targets |

> ⚠️ **`autoServices` and NetworkPolicy.** Auto-probing opens a real TCP
> connection to every Service port in scope, from kwatch's own pod. In a
> namespace with default-deny ingress that does not admit kwatch, every
> Service there is reported as `ActiveProbeFailure` while being perfectly
> healthy. Two escape hatches: list the namespace in
> `activeProbeMonitor.excludeNamespaces`, or annotate the individual Service
> with `kwatch.dev/skip-probe: "true"`. Explicitly configured `http`, `tcp` and
> `dns` targets are never filtered by either — you asked for those by name.

> ⚠️ **Outbound NetworkPolicy.** Probes, `autoServices`, `autoDependencies`,
> `app.proxyURL` and providers on a port other than 443 all make kwatch dial
> addresses outside the cluster that the Helm chart's default egress policy
> does not open (pods in the cluster are open on any port by default,
> `networkPolicy.allowClusterEgress`). With the default
> `networkPolicy.enabled=true` the external ones fail until you open them
> (`networkPolicy.extraEgressPorts`, `networkPolicy.extraEgress`, or
> `networkPolicy.allowProbeEgressAll`); see the chart README. The default
> policy does open the cluster DNS metrics port (9153) in `kube-system`.

```yaml
activeProbeMonitor:
  enabled: true
  intervalSeconds: 30
  timeoutSeconds: 5
  failureThreshold: 3
  autoServices: false
  http:
    - name: public-api
      url: https://api.example.com/ready
      expectedStatus: 200
      latencyWarningMs: 500
      latencyCriticalMs: 2000
  tcp:
    - name: postgres
      address: postgres.database.svc:5432
  dns:
    - name: cluster-dns
      host: kubernetes.default.svc
```

### 💓 Heartbeat Monitor (dead man's switch) <span className="kw-pro">Pro</span>

| Parameter | What it does |
|:---|---|
| `heartbeatMonitor.enabled` | Send pings to a health-check URL (default: false) |
| `heartbeatMonitor.interval` | ⏱️ Seconds between pings (default: 300) |
| `heartbeatMonitor.url` | 🔗 Secret-backed `${file:/absolute/path}` heartbeat URL |

If kwatch stops or crashes, the external monitor stops getting pings and pages you. 🔔

### 🎯 Severity <span className="kw-pro">Pro</span> {#-severity}

Every incident carries a severity, shown as the colour of its headline, and you control it.
Severity decides how loudly it is delivered. The values `severityByReason` and
`severityByOwnerKind` accept are `critical`, `high`, `medium`, `warning` and
`normal`, compared case-insensitively; any other value fails startup.

| Severity | Delivery | Headline |
|:--|:--|:--|
| `critical` | Pages | 🔴 |
| `high` | Notifies | 🟠 |
| `medium` / `warning` | Notifies | 🟠 |
| `normal` | Goes to the digest: one 🟡 message every 30 minutes lists the low-priority problems that opened or resolved | 🟡 |

Without an override, kwatch derives the tier itself: an incident with a critical finding
pages only when users feel it, that is when it also matches a page rule: a Service
that users reach (Ingress, Gateway route, LoadBalancer or NodePort) lost its backends,
the last replica of a user-facing workload is down, or a cluster-critical component
(a lost node, the API server, cluster DNS) is down; otherwise it notifies.
An incident made only of informational or digest-only findings goes to the
digest: it is not announced on its own, one digest message every 30 minutes
lists what opened and what resolved, and it is announced at once if it gets
worse. Paging tools and issue trackers never receive digests.

Every message starts with exactly one status emoji and no other: 🔴 page,
🟠 notify, 🟡 low, ✅ resolved. Red is reserved for incidents that page.

| Parameter | What it does |
|:---|---|
| `severityByOwnerKind` | Set severity per resource type, e.g. `StatefulSet: "high"` |
| `severityByReason` | Set severity per reason, checked first, before owner kind, e.g. `OOMKilled: "high"` |

Keys match case-insensitively (`DaemonSet`, `daemonset` and `DAEMONSET` are the same
key). Defaults come from the built-in rules for each reason. An override replaces the
built-in tier of an incident; when several of an incident's findings match, the loudest
tier wins.

### 🧵 Correlation and incident lifecycle {#-correlation--incident-lifecycle}

There are no correlation settings to tune. kwatch follows each failure to
what it depends on, groups failures that share a cause into one incident, and
updates or closes that incident only when something new is true. See
[Correlation and alerting](/architecture/correlation-and-alerting) for
how it works, and [Silences](#-silences--advanced-suppression) to hold a known
failure.

### 🔐 Dashboard sign-in <span className="kw-pro">Pro</span>

`dashboard.auth` sets single sign-on with OpenID Connect or a proxy, who may
sign in (`allow`) and how long sessions last. See [Dashboard sign-in](/dashboard-sso).

### 📈 Metrics and logs <span className="kw-pro">Pro</span>

`observability` points kwatch at your Prometheus-compatible and Loki APIs, or
leaves it to find them. See [Metrics and logs](/observability).

### 💾 Volume usage {#-pvc-monitor}

<span className="kw-pro">Pro</span> kwatch reports claims, volumes and
attachments that fail, and volumes that are nearly full, as part of its
storage detection. These checks have no thresholds or switches of their own.
See [Kubernetes coverage](/kubernetes-coverage).

### 🔇 Silences — stop the noise {#-silences--advanced-suppression}

In plain words: if a rule matches a finding, that finding is ignored. Build rules from anything on the finding: namespace, reason, pod
name pattern, container name, container message, Event message, or node.

```yaml
silences:
  - namespaces: ["kube-system", "monitoring"]
  - reasons: ["BackOff"]
  - podNamePatterns: ["my-fancy-pod-.*"]
```

Each rule can also filter by `containerNames`, `containerMessages`,
`eventMessages`, `nodeReasons`, and `nodeMessages` (message substrings). A
rule matches a finding only when every field it sets matches. An incident is
delivered while at least one finding it explains is in scope and not silenced,
so silencing a symptom never hides a root cause that affects other workloads.
Message matchers search the finding summary and its evidence, which includes
the Event message for Event-backed findings. The deprecated top-level `ignore*`
fields map onto these rules. A rule must set at least one field: an empty rule
(`- {}`) would silence everything, so kwatch rejects it at startup.

For example, suppress a noisy transient cache-sync error while keeping other
`CreateContainerConfigError` incidents visible:

```yaml
silences:
  - eventMessages:
      - "failed to sync configmap cache"
```

The match is a case-sensitive substring of an attached Event message. It
silences the finding backed by that Event.

### 📝 Custom message templates <span className="kw-pro">Pro</span> {#-custom-message-templates}

In plain words: if the default alert text isn't yours, write your own. `templates` maps a
reason to a Go `text/template` used by plain-text providers. The template receives
`.Message` and `.Text`; rich providers ignore it.

```yaml
templates:
  CrashLoopBackOff: "{{ .Text }} (see the runbook)"
```

A provider can override the global `templates` for itself with
`alert.<provider>.templates`, a map of the same shape. A template that does
not parse is a configuration error: startup and `kwatch lint` both report it.

### 📚 Runbooks <span className="kw-pro">Pro</span> {#-runbooks}

`runbooks` maps a reason to a URL that is added to the next steps of every incident with that reason.
Each value must be an absolute `http` or `https` URL; startup and `kwatch lint` reject anything else.

```yaml
runbooks:
  OOMKilled: https://wiki.example.com/runbooks/oom
```

### 🔐 Secret-backed credentials are required

The base config is often a ConfigMap. ConfigMaps are readable by anyone with `get` access to
the namespace and are not encrypted at rest by default, so a provider credential written there
is a credential anyone in the namespace can take.

Put `config.yaml` and each credential in the same Kubernetes Secret. For
example, `config.yaml` contains only the reference:

```yaml
alert:
  slack:
    webhook: "${file:/config/slack-webhook}"
```

Create the Secret without putting the credential on a command line or in a
manifest:

```bash
kubectl -n kwatch create secret generic kwatch-config \
  --from-file=config.yaml \
  --from-file=slack-webhook
```

Mount that Secret at `/config` and set `CONFIG_FILE=/config/config.yaml`.
When `CONFIG_FILE` is set but the file does not exist (for example the Secret
has no `config.yaml` key), kwatch refuses to start and logs the path, instead
of running with defaults and no providers. Without `CONFIG_FILE` kwatch uses
the built-in defaults.
`${VAR}` remains available for non-sensitive settings only. Sensitive settings
accept absolute `${file:/path}` references exclusively.

`${VAR}` is expanded in every string value, including silence patterns and
message substrings, and an unset variable stops startup. To keep a literal
`${NAME}` (for example in a `containerMessages` substring), write `$${NAME}`.

If a token has ever been committed to a ConfigMap, rotate it — it should be treated as
disclosed, not merely moved.

### Chart values for storage, license and shutdown

These Helm values complete the chart overview; the installer sets sensible defaults.

| Value | Default | What it does |
|:---|:---|:---|
| `persistence.existingClaim` | empty | Reuse your own PVC |
| `persistence.pinToStorageDriverNodes` | `true` | Keep kwatch on nodes where the StorageClass's driver is registered (looked up at install and upgrade; offline renders cannot look it up) |
| `persistence.storageDriverTopologyKey` | empty | The driver's topology label, for offline renders |
| `persistence.flightRecorderText` | `true` | Keep scrubbed text in the flight recording that `kwatch replay-export` writes; `false` drops all free text |
| `license.existingSecret` | empty | Existing Secret with the key `license-key` (preferred over `license.key`) |
| `license.instanceSecret` | `false` | Render the license instance Secret and Role when the key reaches kwatch another way |
| `terminationGracePeriodSeconds` | `60` | Time allowed for workers to stop cleanly |
| `config.oldProblemDays`, `config.app.environment` | `30`, empty | The same settings as above, under `config:` |

The dashboard chart values are on [Dashboard setup](/dashboard-setup). When the
chart serves the dashboard over TLS, use `dashboard.tls.secretName`; do not set
`dashboard.tlsCertFile`.

### 🛡️ Kubernetes operational hardening

The shipped manifests and chart run kwatch as a non-root user with a read-only
root filesystem, disabled privilege escalation, all Linux capabilities dropped,
and the `RuntimeDefault` seccomp profile. The namespace manifest also requests
the Kubernetes `restricted` Pod Security profile. With Pro, state is written to a PVC mounted at `/var/lib/kwatch`; kwatch runs as a single
replica and its Lease is only a lock. The ClusterRole remains read-only.

Keep the Secret protected with least-privilege RBAC, enable encryption at rest
for Secrets in the API server/etcd, and rotate provider credentials if access
is suspected. Rotating an external Secret should be followed by a deployment
rollout restart so the mounted files are refreshed.

The last two controls are cluster-operator responsibilities, not application
settings. For a self-managed control plane, configure an
`EncryptionConfiguration` with a newly generated key on the API server, enable
the API server's encryption-provider flag, restart the API server safely, and
verify that Secret reads still work. For a managed Kubernetes service, use its
provider-specific "encryption at rest" setting. Never commit the encryption
config or key to this repository. After installing kwatch, verify the namespace
labels and workload posture with your cluster's policy tooling, then rotate
provider credentials after any suspected exposure.

### 📝 Audit log <span className="kw-pro">Pro</span> {#-audit-log}

In plain words: for every incident decision (announced, updated, resolved, skipped),
kwatch writes one structured JSON line — feed it to your log pipeline if you want a
searchable history of everything it decided. `kwatch-scorecard` reads this log.

| Parameter | What it does |
|:---|---|
| `auditLog.enabled` | Write one structured JSON entry per incident decision (default: true) |
| `auditLog.output` | Destination: `stdout` (default) or a file path |

kwatch reports what is happening, not what could happen. A workload with no
readiness probe or memory limit, an image tag that can change or a single
replica is never listed in the digest or `/status`, and is never an incident
on its own; when a failure of that workload shows what it cost, the failure's
message says so. The digest does name, once each, workloads whose pods run but
never become ready while others serve.

kwatch also remembers what people have already heard:

- A problem you were told about at least twice over a day (the same failure)
  goes to the digest when it recurs. Page-tier problems are still paged.
- A failure that recurs on a regular rhythm (three or more times in a day at
  steady intervals) is recognised, stated once ("fails every ~40 minutes")
  and then goes to the digest.
- An incident that stays open gets one "still open" update per week.
- A resolve message names what the incident was blamed on.
- Pods starting on a node younger than ten minutes get five extra minutes
  before they, or their workload, are reported.

Every decision is recorded when it is made, including the ones people hear
through another message: `delivery` is `digest`, `roll-up` or `startup
summary` when the decision was held for that message, `paging` when only
paging tools and issue trackers receive it, and absent for a message of its
own.

Audit entries also carry these fields when they apply:

| Field | What it holds |
|:---|---|
| `routedReasons` | The reasons the message was routed with |
| `into` | On a resolved incident: the incident it moved into (superseded by it, handed over to it or merged into it) |
| `open` | On the daily open-incidents line: the IDs of open incidents, sorted and bounded |
| `openCount` | How many incidents are open, on the same line |

The daily open-incidents line lets you rebuild what was open from the log alone.

The audit log is not kept in the state file, so it has no retention period of
its own. On `stdout`, retention is whatever your log collector keeps. A file
output is bounded at 10 MiB: kwatch then renames it to `<path>.1`, replacing
the previous backup, so at most about 20 MiB of audit history stays on disk.
Ship the file to a collector if you need longer history.

### 📋 CRD — configuration overlay with automatic restart

In plain words: instead of editing the base config and restarting, you can store
non-sensitive configuration in a small custom resource. Provider settings
and heartbeat URLs are forbidden in `KwatchConfig`; they
remain in the mounted Secret. The overlay is applied at startup. When the `KwatchConfig` changes,
the watcher restarts kwatch so the complete configuration is rebuilt consistently. It is off in
the generic binary defaults when no CRD is installed. The Helm chart installs the CRD and enables
it by default; the interactive installer does the same. Manual deployments must install the CRD
before enabling it.

The chart passes `config.crd.enabled` to the container as `KWATCH_CRD_ENABLED`
(`true` or `false`), which overrides `crd.enabled` in the mounted file, so the
setting also holds when you bring your own Secret with `configSecretName`.

**Environment booleans.** `KWATCH_WATCH_SECRETS`, `KWATCH_CRD_ENABLED` and
`KWATCH_TELEMETRY` accept `true`/`false`, `1`/`0`, `on`/`off` and `yes`/`no`
in any letter case; an empty value counts as unset. Any other text fails
startup with an error naming the variable, so a typo can never silently leave
Secret watching on. `KWATCH_WATCH_SECRETS` can only turn watching off: `true`
leaves `config.yaml`'s setting alone.

The CRD schema rejects values kwatch would reject: `resyncSeconds` must be
`0` or at least `30`, `app.logFormatter` must be `text` or `json`, and
`heartbeatMonitor.interval` cannot be negative. `healthCheck` is not part of the
schema and a `KwatchConfig` cannot set it: the probes and the chart depend on
the health server, so it is configured in the mounted configuration only. The
CRD is cluster-wide and shared by every release; see the chart README for
`crd.install` when you run more than one release.

An invalid overlay never crash-loops kwatch. The watcher checks an edited
`KwatchConfig` against the mounted configuration before it restarts: an
invalid edit is rejected, logged with reason `config_overlay_invalid`, and
kwatch keeps running on its current configuration until the next edit. If the
overlay is already invalid at startup, kwatch logs the error, runs on the
mounted configuration alone, and `/health` shows the degraded
`config-overlay` component with reason `config_overlay_invalid`; readiness is
not affected. An overlay cannot turn Secret watching back on when
`KWATCH_WATCH_SECRETS=false`.

| Parameter | What it does |
|:---|---|
| `crd.enabled` | Watch `KwatchConfig` CRs and restart kwatch when the overlay changes (default: false for the binary; true in Helm and the interactive installer) |

```yaml
apiVersion: kwatch.abahmed.dev/v1beta1
kind: KwatchConfig
metadata:
  name: kwatch-config
  namespace: kwatch
spec:
  resyncSeconds: 600
  silences:
    - namespaces: ["kube-system"]
```

`v1beta1` is the current API version. Objects written as `v1alpha1` keep working and are served as `v1beta1`, but `v1alpha1` is deprecated; change `apiVersion` to `kwatch.abahmed.dev/v1beta1` when convenient.


---

## 🚦 Alert providers

kwatch delivers to 50+ alert integrations on Pro, configured under `alert:`. Community runs one:
it sends to one provider (choose it with `app.communityProvider`); Pro sends to all configured
providers and adds routing<span className="kw-pro">Pro</span> by scope. Retry and fallback are available per provider:

```yaml
alert:
  slack:
    webhook: "${file:/config/slack-webhook}"
    routes:            # Pro
      - namespaces: ["production"]
        severities: ["high", "critical"]
    retry:
      maxAttempts: 5
      delay: 5s
    fallback: pagerduty

  pagerduty:
    integrationKey: "${file:/config/pagerduty-integration-key}"
```

The [complete provider reference](/channels/providers) lists every integration and field,
and the [complete configuration reference](/configuration-reference) lists every accepted
configuration key, type, default and status. A route matches on namespaces, severities, reasons
and owners; with no routes a provider receives everything. Only failures that can succeed on a
retry (timeout, 5xx, rate limit) are retried; a permanent 4xx is given up on at once and goes to
the dead-letter list.
