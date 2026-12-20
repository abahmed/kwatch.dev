---
title: kwatch RBAC permissions and Kubernetes security review
sidebar_label: RBAC and deployment security
description: Review Kwatch permissions, diagnostics, and pod security before production rollout.
sidebar_position: 4
---

# RBAC and deployment security

kwatch never needs write access to monitored workloads. Its ClusterRole is read-only for observed resources. The chart value `rbac.mode` selects `least-privilege` (the chart default: an explicit `list`/`watch` set for the kinds kwatch understands; custom resources and kinds added later show as `permission_denied` in `/health` coverage) or `full` (`list` and `watch` on every resource). To watch custom resources and kinds added later, opt in with `--set rbac.mode=full`. The installer's `deploy.yaml` carries the same `least-privilege` list, and `deploy-no-secrets.yaml` is the same list without Secrets. Use the [General configuration](/general-configuration#-kubernetes-permissions-and-graceful-degradation) permission section as the starting point rather than granting a cluster-admin role.

## Permissions

The installer applies the least-privilege default. This is what it grants.

| What | Permission |
|---|---|
| Read the cluster | `list` and `watch` on a named set of kinds: workloads, nodes, events, Services and Ingresses, storage, admission and certificate kinds, and the tool CRDs (the chart value `rbac.tools: false` drops the tool CRD reads, and those tools show as `not_readable` in `coverage.tools`). With `rbac.mode=full`, `list` and `watch` on every resource, never `get` on a wildcard and never `nodes/proxy`. |
| Read single objects | `get` only on namespaces, nodes, `nodes/stats`, `nodes/metrics` and `pods/log`. |
| Check its own access | `create` on `selfsubjectaccessreviews`, so kwatch can show what it cannot see. |
| Leader election | `create` on Leases in its own namespace, and `get` and `update` on its own Lease. |
| Its own Secrets | `get` and `update` (no `create`) on three named Secrets in its namespace: `kwatch-state-key`, `kwatch-digest-key` and `kwatch-license-instance` (the last only when a license is configured). |

kwatch never writes to your workloads.

### Secrets

By default kwatch reads Secrets cluster-wide (`list` and `watch`;
`watch.secrets: true`). Values are hashed in memory and never stored or sent.
This feeds the checks for missing Secret references and expired or expiring certificates.

To turn it off, answer No to the installer's Secrets question (or set the Helm
value `watch.secrets: false`). Every Secret permission is removed cluster-wide;
the three named Secrets above stay. kwatch then reports that it cannot verify
missing Secret references or an expired certificate, and Secret shows as
`disabled_by_config` in the `/health` coverage.

### The KwatchConfig CRD

The `KwatchConfig` CRD (`kwatchconfigs.kwatch.abahmed.dev`) is kept when you
uninstall (`helm.sh/resource-policy: keep` in the chart), so your configuration
objects survive a reinstall.

### Check it yourself

```bash
kubectl auth can-i --list --as=system:serviceaccount:<namespace>:kwatch
```

## Review checklist

- Confirm the namespaced Role for the state lock Lease is limited to kwatch's own Lease name (`get`/`update`); `create` on Leases in kwatch's namespace cannot be limited by name.
- `get` is granted only where a single object is read: namespaces, nodes, `nodes/stats`, `nodes/metrics` and `pods/log`. `nodes/proxy` and `pods/exec` are never granted.
- **Secrets.** By default kwatch's ServiceAccount can read Secrets in the cluster; kwatch replaces every value with a keyed digest before caching it, and keeps the key in the Secret `kwatch-digest-key` (`get` and `update` on that name only). Answer No to the installer's Secrets question (it applies `deploy-no-secrets.yaml`), or set the Helm value `watch.secrets: false`, to remove every cluster-wide Secret permission. `watch.configmaps: false` does the same for ConfigMaps. Checks that need Secrets (missing references, certificate expiry) then report that they cannot verify. `rbac.mode: least-privilege` alone does not remove it.
- The license instance key is the one Secret exception: `get` and `update` on the single Secret `kwatch-license-instance` in kwatch's namespace, in both modes and even with `watch.secrets: false`.
- Run `kubectl auth can-i` for the permissions you rely on in the target cluster.
- Run as non-root with a read-only root filesystem, dropped capabilities and seccomp enabled (the shipped manifests do).
- Use image digests and verify release signatures, checksums, SBOM and provenance (see [Release integrity](/release-integrity)).

## Endpoint exposure

kwatch serves only `/healthz`, `/readyz`, `/availabilityz`, `/health` and `/metrics` (Pro), plus the opt-in `/status` (`healthCheck.statusEndpoint`, Pro). There are no diagnostic, profiling or test-alert endpoints. `/metrics` can require a bearer token (`healthCheck.metricsToken`); the other paths have no authentication, so keep the health port inside the cluster. `/status` shows object names; read it with `kubectl port-forward`. Responses use safe reason codes; credentials, tokens, payloads and raw Kubernetes objects are excluded.

## Network controls

The chart and the installer's manifest include a NetworkPolicy, on by default (opt out with `networkPolicy.enabled: false`). With it on, the health port is reachable only from the release namespace, the node ranges in `networkPolicy.kubeletCIDRs` and the peers in `networkPolicy.healthIngressFrom`. Egress allows DNS, the API server, the kubelet port (10250), pods in any namespace on any port (`networkPolicy.allowClusterEgress`, default `true`, so in-cluster alert receivers and probe targets work out of the box) and HTTPS (443) elsewhere. Anything else kwatch dials outside the cluster, such as probe targets, `app.proxyURL` or providers on a non-443 port, must be opened with `networkPolicy.extraEgressPorts` or `networkPolicy.extraEgress`. For a strict policy set `networkPolicy.allowClusterEgress: false` and list the in-cluster peers in `networkPolicy.extraEgress`.

See also [Security and data](/security-and-data).
