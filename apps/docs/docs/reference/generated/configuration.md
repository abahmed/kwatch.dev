---
title: Configuration reference
description: Generated configuration fields and defaults for kwatch.
sidebar_position: 1
generated: true
---

# Configuration reference

> This page is generated from the Kwatch configuration catalog. Edit the Go
> configuration source and catalog metadata instead of editing this page.

## Performance

| Field | Type | Default | Status | Description |
| --- | --- | --- | --- | --- |
| `resyncSeconds` | integer | `300` | active | Periodic safety resync interval in seconds; zero keeps event-driven mode, otherwise at least 30. |
| `oldProblemDays` | integer | `30` | active | Days after which a problem kwatch found already there is old: a low one opens no issue and is only counted, one that needs attention is lowered to Low; zero turns it off. |

## Scope

| Field | Type | Default | Status | Description |
| --- | --- | --- | --- | --- |
| `namespaces` | list | `all` | active | Comma-separated namespaces to watch; leave empty to watch every namespace. |
| `namespaceSelector` | string | `empty` | active | Pro only. Kubernetes label selector used to choose namespaces. |
| `reasons` | list | `all` | active | Pro only. Comma-separated event reasons to allow or exclude with a leading !. |
| `watch.secrets` | boolean | `true` | active | Watch Secrets (values hashed, never stored); false removes Secret RBAC and Secret-based checks report that they cannot verify. |
| `investigation.logs` | boolean | `true` | active | Read container logs for Pro evidence (redacted, bounded); false reads no log and shows the log section as turned off. |
| `investigation.sampleLogs` | boolean | `true` | active | Sample a bounded slice of the logs of Running and Ready pods for a burst of errors (redacted); false reads none. |
| `watch.configmaps` | boolean | `true` | active | Watch ConfigMaps (values hashed; host and endpoint values kept); false removes ConfigMap RBAC and ConfigMap-based checks report that they cannot verify. |
| `alertmanager.namespaces` | list | `null` | active | Namespaces the receiver accepts alerts for; empty means every namespace kwatch watches. |

## Alerts

| Field | Type | Default | Status | Description |
| --- | --- | --- | --- | --- |
| `severityByOwnerKind` | json | `&#123;&#125;` | active | Pro only. JSON map overriding severity by workload owner kind. |
| `severityByReason` | json | `&#123;&#125;` | active | Pro only. JSON map overriding severity by detected reason. |

## Monitors

| Field | Type | Default | Status | Description |
| --- | --- | --- | --- | --- |
| `heartbeatMonitor.enabled` | boolean | `false` | active | Pro only. Send a periodic external dead-man heartbeat. |
| `heartbeatMonitor.interval` | integer | `300` | active | Pro only. Seconds between heartbeat notifications. |
| `activeProbeMonitor.enabled` | boolean | `false` | active | Pro only. Run explicitly configured application probes. |
| `activeProbeMonitor.intervalSeconds` | integer | `30` | active | Pro only. Seconds between active probe rounds. |
| `activeProbeMonitor.timeoutSeconds` | integer | `5` | active | Pro only. Timeout for each active probe. |
| `activeProbeMonitor.failureThreshold` | integer | `3` | active | Pro only. Consecutive probe failures before alerting. |
| `activeProbeMonitor.autoServices` | boolean | `false` | active | Pro only. Probe discoverable Service ports automatically; opt in to avoid unexpected traffic. |
| `activeProbeMonitor.excludeNamespaces` | list | `[]` | active | Pro only. Namespaces automatic Service probing skips, for default-deny ingress that does not admit kwatch. |
| `activeProbeMonitor.http` | json | `[]` | active | Pro only. JSON array of HTTP probe targets with optional paths, headers, and latency limits. |
| `activeProbeMonitor.tcp` | json | `[]` | active | Pro only. JSON array of TCP probe targets. |
| `activeProbeMonitor.dns` | json | `[]` | active | Pro only. JSON array of DNS probe targets. |
| `activeProbeMonitor.autoDependencies` | boolean | `false` | active | Pro only. Probe the endpoints outside the cluster that pod environments name, over TCP; a refused dependency explains its callers. |

## Operations

| Field | Type | Default | Status | Description |
| --- | --- | --- | --- | --- |
| `upgrader.disableUpdateCheck` | boolean | `false` | active | Disable the update notification. |
| `telemetry.enabled` | boolean | `true` | active | Send anonymous usage stats (at most weekly). |
| `rootcause.logLines` | boolean | `true` | active | Name a likely cause from the last error line when no other signal names one. |
| `maintenance.enabled` | boolean | `true` | active | Pro only. Honor maintenance annotations while preserving cluster-level alerts. |
| `maintenance.annotation` | string | `kwatch.dev/maintenance` | active | Pro only. Annotation that marks deliberate maintenance on a resource. |
| `maintenance.untilAnnotation` | string | `kwatch.dev/maintenance-until` | active | Pro only. Optional annotation containing the maintenance expiry timestamp. |
| `app.clusterName` | string | `empty` | active | Cluster name shown in notifications. |
| `app.proxyURL` | string | `empty` | active | Optional proxy for outbound provider requests. |
| `app.disableStartupMessage` | boolean | `false` | active | Disable the startup notification. |
| `app.logFormatter` | string | `text` | active | Log output format: text or json. |
| `healthCheck.enabled` | boolean | `true` | active | Expose the built-in health endpoint. |
| `healthCheck.port` | integer | `8060` | active | Port for health and optional diagnostic endpoints. |
| `crd.enabled` | boolean | `false` | active | Watch KwatchConfig and supported CRD status conditions; restart kwatch when configuration changes; enabled by the interactive installer after installing the CRD. |
| `auditLog.enabled` | boolean | `true` | active | Pro only. Write structured incident lifecycle records to the configured audit sink. |
| `auditLog.output` | string | `stdout` | active | Pro only. Audit output: stdout or a supported output sink. |
| `templates` | json | `&#123;&#125;` | active | Pro only. JSON map of optional reason-specific message templates. |
| `runbooks` | json | `&#123;&#125;` | active | Pro only. JSON map of reason-to-runbook URLs. |
| `app.hideProHints` | boolean | `false` | active | Remove every Pro hint from Community messages: the one Pro line on the first alert of an issue ("Pro shows which one and how to fix it, free during early access: kwatch.dev/pro") and the Pro-checks notes; the "Most likely cause: …" sentence stays. |
| `license.key` | string | `empty` | active | kwatch Pro license key; reference it as $&#123;KWATCH_LICENSE_KEY&#125;. The KWATCH_LICENSE_KEY variable wins over this setting. Empty runs the Community edition. |
| `app.communityProvider` | string | `empty` | active | Alert provider the Community edition keeps when several are configured; empty keeps a pager first, then chat and the rest, then email, with the name breaking a tie. |
| `dashboard.enabled` | boolean | `false` | active | Serve the read-only incident dashboard API on a separate listener; Pro only, off by default. |
| `dashboard.port` | integer | `8061` | active | Port for the dashboard API listener; must not equal healthCheck.port. |
| `app.environment` | string | `empty` | active | What the cluster is for: production (default) or non-production; non-production caps every incident at Needs attention, so nothing in the cluster pages. |
| `app.disableSelfAlerts` | boolean | `false` | active | Stop kwatch from sending a message when one of its own parts is degraded. |
| `app.gitOpsLinks` | json | `&#123;&#125;` | active | Pro. JSON map of GitOps tool (argocd, flux or helm) to the web address of one application, with &#123;app&#125; where its name goes; messages and the dashboard then link a change to the application that deployed it. |
| `dashboard.signInHelp` | string | `empty` | active | Plain text the sign-in page shows above the link on getting the password (escaped, at most 500 characters). |
| `state.retention.incidents` | string | `empty` | active | How long a resolved incident is kept, as a duration between 1h and 2160h; empty keeps 168h. Needs a restart. |
| `state.retention.changes` | string | `empty` | active | How long change records are kept, between 24h and 720h; empty keeps 168h. Needs a restart. |
| `state.retention.evidence` | string | `empty` | active | How long log excerpts and termination messages are kept, between 1h and 2160h; empty keeps 720h. Needs a restart. |
| `state.retention.recording` | string | `empty` | active | How long the flight recording is kept, between 1h and 336h; empty keeps 48h. Needs a restart. |
| `state.maxSizeMiB` | integer | `0` | active | Size in MiB the state file is kept under, between 256 and 16384; 0 keeps 512. Keep it at or under a quarter of the volume. Needs a restart. |
| `upgrader.notifyProviders` | list | `null` | active | Configured alert provider names that receive the update notice; empty sends it to every provider. |
| `state.encryption.enabled` | boolean | `false` | active | Encrypt the state file at rest with AES-256-GCM. The key lives in the Secret kwatch-state-key in kwatch's namespace. Turning it on encrypts the existing file during the next compaction pass; turning it off writes it back plain. kwatch refuses to start if the key Secret cannot be used. Needs a restart. |
| `alertmanager.enabled` | boolean | `false` | active | Receive Alertmanager alerts on a separate listener and attach each to the incident of the workload it names; Pro only, off by default. |
| `alertmanager.port` | integer | `8062` | active | Port for the Alertmanager receiver; must not equal healthCheck.port or dashboard.port. |
| `alertmanager.labels` | json | `null` | active | Maps a field (namespace, pod, container, deployment, statefulset, daemonset, job, cronjob, node, service) to the label names it is read from, replacing that field's defaults. |
| `alertmanager.rateLimit.perMinute` | integer | `60` | active | Requests per minute the receiver accepts from one source address. |
| `weeklySummary.enabled` | boolean | `false` | active | Send one short weekly summary of what opened and resolved to one alert channel. Off unless you turn it on. |
| `weeklySummary.day` | string | `monday` | active | Day of the week the weekly summary is sent, in weeklySummary.timezone. |
| `weeklySummary.hour` | integer | `9` | active | Hour of the day the weekly summary is sent, 0 to 23, in weeklySummary.timezone. |
| `weeklySummary.timezone` | string | `UTC` | active | IANA zone for the weekly summary day and hour, for example Europe/Berlin; times inside the message stay UTC. |
| `weeklySummary.channel` | string | `empty` | active | Name of the one configured alert channel that gets the weekly summary; empty uses the first configured channel. |

## Security

| Field | Type | Default | Status | Description |
| --- | --- | --- | --- | --- |
| `app.insecureSkipTLSVerify` | boolean | `false` | active | Skip TLS verification for outbound providers; strongly discouraged. |
| `app.caBundlePath` | string | `empty` | active | Path to a mounted PEM bundle for outbound provider TLS. |
| `heartbeatMonitor.url` | string | `empty` | secret | Pro only. External dead-man heartbeat URL; stored only through a mounted Secret. |
| `kubelet.insecureSkipVerify` | boolean | `false` | active | Skip kubelet serving certificate verification for direct node stats reads; only for self-signed kubelet certificates. |
| `healthCheck.statusEndpoint` | boolean | `false` | active | Pro only. Serve the read-only /status view (object names, no authentication) on the health port; off by default. |
| `dashboard.tlsCertFile` | string | `empty` | active | Certificate file kwatch serves on the dashboard port itself (with tlsKeyFile); reloaded when it changes. |
| `dashboard.tlsKeyFile` | string | `empty` | active | Key file for dashboard.tlsCertFile. |
| `dashboard.trustedProxies` | list | `null` | active | CIDRs or addresses of the proxies that terminate TLS in front of the dashboard; X-Forwarded-For and X-Forwarded-Proto count only from them, and any entry makes the dashboard https only. |
| `dashboard.sessionLifetime` | string | `empty` | active | How long a dashboard sign-in lasts, as a duration between 15m and 168h (7 days); empty keeps 12h. |
| `healthCheck.metricsToken` | string | `empty` | active | Bearer token /metrics requires on the health port; use a $&#123;file:/path&#125; reference. Empty leaves /metrics open; /healthz and /readyz stay open. |
| `redact.entropy` | boolean | `true` | active | Redact tokens that look random, such as keys in formats no pattern knows; on in every edition. KWATCH_REDACT_ENTROPY overrides it. |
| `redact.allow` | list | `null` | active | Patterns (whole-token match) whose tokens the entropy rule keeps; never overrides a key or format rule. |
| `redact.extraPatterns` | list | `null` | active | Your own redaction patterns as name and pattern pairs (at most 20, 200 characters each); every match is redacted and group 1 stays visible. A bad pattern stops startup. |
| `alertmanager.token` | string | `empty` | active | Bearer token Alertmanager sends, at least 24 characters; required when the receiver is on. Use $&#123;file:/path&#125; to read it from a mounted Secret. |
| `alertmanager.tls.certFile` | string | `empty` | active | Certificate file kwatch serves on the receiver port itself (with keyFile). |
| `alertmanager.tls.keyFile` | string | `empty` | active | Key file for alertmanager.tls.certFile. |

## Noise reduction

| Field | Type | Default | Status | Description |
| --- | --- | --- | --- | --- |
| `silences` | json | `[]` | active | JSON array of scoped silence rules, including eventMessages substring matches for attached Kubernetes Events. |

## Compatibility

| Field | Type | Default | Status | Description |
| --- | --- | --- | --- | --- |
| `ignoreContainerNames` | list | `legacy` | deprecated | Legacy container suppression field. |
| `ignorePodNames` | list | `legacy` | deprecated | Legacy pod-name suppression field. |
| `ignoreContainerMessages` | list | `legacy` | deprecated | Legacy container-message suppression field. |
| `ignoreNodeReasons` | list | `legacy` | deprecated | Legacy node-reason suppression field. |
| `ignoreNodeMessages` | list | `legacy` | deprecated | Legacy node-message suppression field. |
| `clusterCheckins` | boolean | `empty` | deprecated | Removed: kwatch no longer sends cluster check-ins. Accepted and ignored with a deprecation notice; use heartbeatMonitor (Pro) to learn when kwatch stops. |
