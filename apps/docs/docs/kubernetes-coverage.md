---
sidebar_position: 6
title: "Kubernetes failure detection: CrashLoopBackOff, OOMKilled, Pending"
sidebar_label: Kubernetes failure coverage
description: What kwatch can detect across Kubernetes workloads, storage, nodes, services, and cluster signals, and which detectors are Community or Pro.
keywords: [kwatch coverage, Kubernetes monitoring, Kubernetes failures, cluster health]
---

# 🎯 Kubernetes failure coverage

This page answers one question: **what can kwatch notice?** It is a technical
reference for operators who want to understand the signals behind an alert.
For a quick overview, see the [getting started guide](/).

kwatch combines informer state, status conditions, Kubernetes Events, logs,
kubelet stats, active probes and (with Pro) incident state kept on disk. It does
not require Prometheus, Grafana, or another external monitoring product. No
single Kubernetes object status proves that application traffic, DNS, or runtime
health is working, so the categories below use different signal sources.

kwatch always watches every supported resource; there are no per-resource
monitor switches. `namespaces`, `reasons` and `silences` filter what is
delivered, not what is watched.

## Community and Pro detectors

The Community edition covers pod and node failures and explains them with a
root-cause headline. Every other detector below is part of kwatch Pro, which is
free during early access. See [Community vs Pro](/editions).

| Area | Signals | Edition |
| --- | --- | --- |
| Pods | Pending and unschedulable pods, crash loops and restarts, OOM kills and repeated OOMs, image pull, config, create, sandbox and lifecycle-hook failures, liveness and startup probe failures, eviction evidence | Community |
| Pods | Sustained readiness failures and readiness probe failures | <span className="kw-pro">Pro</span> |
| Pods | Preemption, admission rejection, grace-period kills and scheduling gates | <span className="kw-pro">Pro</span> |
| Nodes | Not Ready, memory, disk, PID and network pressure, draining, lost heartbeat | Community |
| Nodes | Resource pressure read from kubelet stats | <span className="kw-pro">Pro</span> |
| Workloads | Stuck Deployment, StatefulSet and DaemonSet rollouts, DaemonSet availability, failed or suspended Jobs, failed or missed CronJobs, PodDisruptionBudgets that block disruption, HPA failures | <span className="kw-pro">Pro</span> |
| Storage | PVC Pending or Lost, PV Released or Failed, resize and attach errors, volumes nearly full | <span className="kw-pro">Pro</span> |
| Network | Services without ready endpoints, workloads whose logs show calls timing out or refused while every pod stays Ready, Ingress and Gateway backends, NetworkPolicy problems | <span className="kw-pro">Pro</span> |
| Admission | Webhook and admission policy failures, unreachable webhook backends | <span className="kw-pro">Pro</span> |
| Certificates | Expired, expiring and invalid TLS certificates | <span className="kw-pro">Pro</span> |
| Quota | Exhausted ResourceQuotas and LimitRange rejections | <span className="kw-pro">Pro</span> |
| Custom resources | Failure-shaped conditions on built-in and custom resources | <span className="kw-pro">Pro</span> |
| Control plane | API server, etcd, DNS, scheduler and controller-manager checks | <span className="kw-pro">Pro</span> |
| Probes | Configured HTTP, TCP and DNS checks | <span className="kw-pro">Pro</span> |
| Unusual events | Repeated Warning events no detector covers, quoting the event | <span className="kw-pro">Pro</span> |
| Security | RBAC self-audit that reports missing permissions | Community |

The authoritative list is the feature catalog shipped with each release; the
generated [feature reference](/reference/generated/features) shows every
capability ID.

## Object and lifecycle signals

- **Pods:** Pending and every `PodScheduled=False` reason, `DisruptionTarget`,
  Failed/Unknown phases, init containers, waiting and terminated container
  states, restart transitions, CrashLoopBackOff, image pull/config/create/
  sandbox/probe/lifecycle-hook failures, OOM and eviction evidence,
  ephemeral-storage and filesystem messages, and stuck pod deletion finalizers.
- **Deployments, ReplicaSets, StatefulSets, DaemonSets, Jobs and CronJobs:**
  rollout and availability conditions, replica failure, scheduling and taint
  symptoms, Job deadline, backoff and suspension, plus CronJob suspension,
  missed schedules and starting-deadline handling.
- **Nodes:** Ready, memory/disk/PID/network pressure, lease heartbeat
  staleness, node deletion finalizers, bootstrap grace periods, and
  request/allocatable overcommit.
- **Storage:** mounted volume usage, PVC Pending/Lost, resize and attach
  failures, PV Released/Failed, and stuck PVC/PV finalizers.
- **Services and admission backends:** EndpointSlice readiness, missing
  endpoints, port mismatches, LoadBalancer provisioning failures, and webhook
  services with no usable endpoints.
- **Cluster resources:** exhausted ResourceQuota, contradictory LimitRange
  constraints, stuck Namespace termination.
- **Resource-level Events:** recent failure-shaped Warning Events for
  scheduling, storage, autoscaling, admission, discovery and node health are
  correlated to their involved object.
- **Control plane and DNS:** `/readyz` availability and latency checks for the
  API server, and an in-cluster lookup of `kubernetes.default.svc` that tests
  the full service-discovery path from the kwatch Pod. Component absence is
  reported as unsupported rather than as a failure, because managed control
  planes are often hidden from tenant RBAC.
- **Kubelet stats:** kwatch reads node, container and volume usage directly from
  each node's kubelet on port 10250 (RBAC `nodes/stats` and `nodes/metrics`, not
  `nodes/proxy`). A node it cannot reach loses only usage attributes.
- **Active probes** <span className="kw-pro">Pro</span>**:** opt-in HTTP, TCP and
  DNS checks through `activeProbeMonitor`, with latency thresholds on HTTP
  targets. `autoServices` probes ClusterIP Services and `autoDependencies`
  probes endpoints outside the cluster that pod environments name. Both are off
  by default. A target must fail `failureThreshold` consecutive checks before
  alerting and resolves on its first success.

## Common pod errors kwatch reports

These are Community detectors. Each one becomes an incident with a root-cause
headline and next steps, delivered to your [alert channels](/channels).

### CrashLoopBackOff

kwatch watches container waiting and terminated states and restart
transitions, so a container that keeps crashing is reported as one incident
with the cause rather than one alert per restart.

### OOMKilled

OOM kills and repeated OOMs are detected, and eviction evidence is kept
with the incident.

### ImagePullBackOff and ErrImagePull

Image pull failures such as `ErrImagePull`, `ImagePullBackOff`,
`InvalidImageName` and an unavailable registry are reported as image pull
incidents.

If an expected alert does not arrive, see
[Troubleshoot missing or delayed alerts](/operations/troubleshooting). For the
full catalog, see the [feature reference](/feature-reference) and the
[configuration reference](/configuration-reference).

## Watch modes and dynamic status

Every resource the cluster serves that supports list and watch is discovered at
start and again when CRDs or APIServices change. A watch mode bounds memory per
kind: `full` (pods, nodes, workloads, services, storage, policy), `status`
(custom resources and other kinds with status), `metadata` (Leases,
ControllerRevisions, RBAC) and `hashed` (Secrets and ConfigMaps: keyed digests
instead of the values; ConfigMaps also keep host and endpoint values). Custom resources are watched for failure-shaped `Ready=False`,
`Available=False`, `Degraded=True` and `Progressing=False` conditions
(<span className="kw-pro">Pro</span>), with reasons and messages kept as
evidence.

APIs that are not served or not permitted are reported in `/health` with a
bounded reason (`permission_denied`, `api_unavailable`, `sync_timeout`,
`budget_exceeded`, `object_cap_reached` or `disabled_by_config`) and never
create a fabricated incident. Set `watch.secrets: false` to remove Secret
access; checks that need Secrets then report that they cannot verify. See
[General configuration](/general-configuration#-kubernetes-permissions-and-graceful-degradation).

## Root cause

Root-cause analysis follows owner chains, projected ConfigMaps and Secrets,
image pull Secrets, CSI drivers, Service selectors, EndpointSlices, node Leases,
Gateway and Ingress routes and local PV node affinity. The Community edition
states the most likely root cause in a headline. Full proof, shared-factor
suspects (a node that failing workloads share), who changed what, impact on
workloads and services, and redacted log excerpts are
<span className="kw-pro">Pro</span>.

## Noise and recovery controls

Every edition settles findings into one incident per cause, merges symptoms
under that cause, applies cooldowns and sends only material changes.
Flapping detection, the startup summary and reporting of changes made while
kwatch was down are <span className="kw-pro">Pro</span> and need state on disk;
the Community edition keeps state in memory and takes a fresh baseline after a
restart.

## Tools

kwatch reads these tools when they are installed, as evidence for its own incidents; they raise no alert of their own. `/health` lists the installed ones under `coverage.tools` as `read`, or `not_readable` when kwatch's role cannot list their kinds. The default role grants read-only list/watch on the kinds below; `rbac.tools=false` leaves them out. Gatekeeper constraints have a kind per template, which no fixed role can name: they are read with `rbac.mode=full`. A metrics or log backend kwatch found but may not read without credentials is listed as `needs_config` (see [Metrics and logs](/observability)).

| Tool | API group | What kwatch reads |
|:--|:--|:--|
| Argo CD | argoproj.io | the commits each application deployed |
| Argo Rollouts | argoproj.io | whether each rollout is failing |
| AWS Controllers for Kubernetes | services.k8s.aws | the secret or configmap each fieldexport makes |
| cert-manager | cert-manager.io | the secret each certificate makes |
| Chaos Mesh | chaos-mesh.org | the pods each chaos experiment acts on |
| CloudNativePG | postgresql.cnpg.io | whether each cluster is failing |
| Config Connector | iam.cnrm.cloud.google.com | the secret each iamserviceaccountkey makes |
| Contour | projectcontour.io | whether each httpproxy is failing |
| Crossplane | pkg.crossplane.io | the secret each object of any group that names one in spec.writeConnectionSecretToRef makes |
| Elastic Cloud on Kubernetes | elasticsearch.k8s.elastic.co | whether each elasticsearch is failing |
| Elastic Cloud on Kubernetes (Kibana) | kibana.k8s.elastic.co | whether each kibana is failing |
| External Secrets Operator | external-secrets.io | the secret each externalsecret makes |
| Flagger | flagger.app | whether each canary is failing |
| Flux (Kustomization) | kustomize.toolkit.fluxcd.io | the commits each kustomization deployed |
| Flux (sources) | source.toolkit.fluxcd.io | the repository each gitrepository names |
| Kyverno | kyverno.io | the policy its refusals name |
| Longhorn | longhorn.io | whether each volume is failing |
| MongoDB Community Operator | mongodbcommunity.mongodb.com | whether each mongodbcommunity is failing |
| OPA Gatekeeper | templates.gatekeeper.sh | the policy its refusals name |
| Percona Server for MongoDB Operator | psmdb.percona.com | whether each perconaservermongodb is failing |
| Percona XtraDB Cluster Operator | pxc.percona.com | whether each perconaxtradbcluster is failing |
| Postgres Operator | acid.zalan.do | whether each postgresql is failing |
| Rook Ceph | ceph.rook.io | whether each cephcluster is failing |
| Sealed Secrets | bitnami.com | the secret each sealedsecret makes |
| Secrets Store CSI driver | secrets-store.csi.x-k8s.io | the secretproviderclass each pod volume names |
| system-upgrade-controller | upgrade.cattle.io | the nodes each upgrade plan acts on |
| tofu-controller | infra.contrib.fluxcd.io | the secret each terraform makes |
| Traefik | traefik.io | the services each ingressroute routes to; the services each ingressroutetcp routes to; the services each ingressrouteudp routes to |
| Traefik (legacy API) | traefik.containo.us | the services each ingressroute routes to; the services each ingressroutetcp routes to; the services each ingressrouteudp routes to |
| Vault Secrets Operator | secrets.hashicorp.com | the secret each vaultstaticsecret makes; the secret each vaultdynamicsecret makes; the secret each vaultpkisecret makes |

Any other custom resource is read too when its CRD declares a printer column named Status, State, Phase, Health or Ready that points under `.status`: a value of Failed, Failure, Error, Errored, Degraded, Invalid, CrashLoopBackOff, Unhealthy, red or HEALTH_ERR counts as not ready, with the sibling Message or Reason column as the explanation. A kind that reports a Ready condition, or has an entry above, is read from that instead.

## Important boundary

Kubernetes API objects cannot expose every runtime failure. API latency, packet
loss, service-mesh health, cloud-provider volume state, VPA/KEDA/Cluster
Autoscaler internals and application SLOs need metrics, logs, traces or active
probes. kwatch uses the evidence available through pod and node summaries,
active probes and events; it does not claim that informer status alone covers
these signals. Individual admission denials are returned in the API response but
Kubernetes keeps no watchable object for them, so kwatch detects durable policy
misconfiguration and the resulting object and event symptoms.

See the Kubernetes documentation for [Pod lifecycle](https://kubernetes.io/docs/concepts/workloads/pods/pod-lifecycle/),
[Node status](https://kubernetes.io/docs/reference/node/node-status/),
[PersistentVolumes](https://kubernetes.io/docs/concepts/storage/persistent-volumes/),
[EndpointSlices](https://kubernetes.io/docs/concepts/services-networking/endpoint-slices/),
and [observability](https://kubernetes.io/docs/concepts/cluster-administration/observability/).
