---
title: kwatch standby replicas and failover on Kubernetes
sidebar_label: Replication and failover
description: Run kwatch with standby replicas that keep a live copy of its state and take over when its Pod or node fails, and how one replica recovers without them.
sidebar_position: 2
---

# Replication and failover

One pod watches your cluster, decides and sends. By default it is the only one, and Kubernetes restarts it when it fails. With <span className="kw-pro">Pro</span> you can add standby replicas that take over in its place.

## Standby replicas <span className="kw-pro">Pro</span> {#standby-replicas}

A standby is one more kwatch pod with its own volume. It keeps a live copy of the state: open incidents, message threads, baselines and alerts still to be sent. When the first pod is gone, the standby takes over and goes on from the same point: at once on a planned stop, and in under a minute when a node dies.

### Turn it on

On a new install with Pro and two or more ready nodes, the [installer](/kwatch-sh) adds one standby by itself. To add or remove one later, run it again and choose **License / Pro**, then **Set up Pro features**, or set it in the Helm chart:

```sh
helm upgrade kwatch kwatch/kwatch -n kwatch --reuse-values --set standby.replicas=1
```

One standby is enough for most clusters. It needs a second node to be useful.

| Helm value | What it does |
| --- | --- |
| `standby.replicas` | Number of standbys (default: 0) |
| `standby.port` | Port the kwatch pods copy the state over, with mutual TLS (default: 8063) |
| `standby.handoverSeconds` | How long a stopping pod may stay until another one has its state (default: 90) |

### What to know

- **One pod decides.** A standby copies what the primary wrote and never decides or sends while it leads, so there is one decision for each problem.
- **Light on the API server.** A standby watches nothing. It reads one Lease about every 5 seconds.
- **Cost.** Each standby is one more pod and one more volume of `persistence.size`.
- **Dashboard and Alertmanager receiver.** They answer on every pod; a standby passes the request on to the primary.
- **Check it.** The metric `kwatch_standbys_synced` counts the standbys that have the whole state. When none has it for a while, kwatch tells your alert channel.
- **Upgrades.** `helm upgrade` as usual: the old pods keep watching until a new one has the state.
- **Turn it off.** Set `standby.replicas` to 0 while `kwatch_standbys_synced` is above 0, so the first pod's volume is up to date.
- **NetworkPolicy.** The chart opens port 8063 between kwatch's own pods. With a policy of your own, allow the same.

The rest of this page describes kwatch with one replica.

## One replica

By default kwatch runs **one replica** with the `Recreate` strategy. Its state lives in a file on a PersistentVolumeClaim mounted at `/var/lib/kwatch`. A Kubernetes Lease is used only as a **lock**: it stops two processes from writing the volume at once. If the Pod or its node fails, Kubernetes restarts the Pod and kwatch resumes from the volume.

Some names still say "leader" (`KWATCH_LEADER_ELECTION_NAME`, the `<id>-leader` Lease, the `kwatch_leadership_*` metrics). They are kept so existing installs and dashboards keep working, and they all refer to this state lock.

## Why a lock with one replica

Two kwatch processes can overlap for a short time: a node cut off from the network keeps its old Pod running while Kubernetes starts a new one elsewhere, and a Pod stuck in `Terminating` or a manual restart can overlap the next one. The process that loses the Lease stops sending and stops writing, so alerts are not sent twice and the state file has one writer. Only the Lease holder claims the state file, with an epoch counter kept in the file itself, so a superseded process cannot overwrite newer state.

## Replica behavior

One process holds the lock; Kubernetes restarts the pod if it fails. Leave the Deployment at one replica: scaling it up adds pods that only wait for the lock. To add failover, use [standby replicas](#standby-replicas).

## Node failure: the real monitoring gap

A crashed or unreachable node is the slowest case, because Kubernetes decides when the Pod may start elsewhere. Without a standby, plan for up to about 7 to 8 minutes without monitoring after a hard node failure: about 70 to 80 seconds for node detection and eviction (the chart shortens the default toleration to 30 seconds), then up to about 6 minutes more for a `ReadWriteOnce` volume to detach. Your own heartbeat URL (Pro) is the only signal during that window.

If you know the node is really down (powered off, not just partitioned), you can shorten the gap by tainting it out of service:

```sh
kubectl taint nodes <node> node.kubernetes.io/out-of-service=nodeshutdown:NoExecute
```

Remove the taint after the node is repaired or deleted. Never apply it to a node that might still be running. See the [source operations guide](https://github.com/abahmed/kwatch/blob/main/docs/production-operations.md#node-failure-the-real-monitoring-gap) for details.

## Volume requirements

The state volume must be `ReadWriteOnce` block storage (for example EBS, Persistent Disk, Azure Disk, or a local volume). Do not use NFS, EFS, CephFS, Azure Files or any `ReadWriteMany` class: file locks are not reliable over network file systems and the state file can be corrupted.

## When the lock is lost

The process that loses the Lease stops sending and stops writing: readiness drops, queued alerts are dead-lettered (their outbox records stay for the next session), and the process exits so Kubernetes can restart it. The next session restores open incidents from the state file, so they are not announced again, and records changes made while kwatch was down. Kubernetes Events that expired in the gap cannot be reconstructed.

Delivery is at least once, not exactly once. A send interrupted mid-request may repeat after a restart.

During a rolling update, `/availabilityz` lets a Pod waiting for the lock count as available so the update can progress; `/readyz` remains the monitoring contract.

## Community and in-memory state

Persistence on disk is part of kwatch Pro. Without a license kwatch keeps state in memory: after a restart it quietly takes a fresh baseline, so existing failures are not re-sent and only new ones, or ones that get worse, alert. See [Persistence and recovery](/operations/persistence-recovery).
