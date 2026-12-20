---
title: kwatch network policy and egress
sidebar_label: Network policy
description: What the kwatch.sh installer does about NetworkPolicy, the outbound traffic kwatch needs, and how to fix blocked alerts.
keywords: [kwatch NetworkPolicy, egress, CNI, Kubernetes network policy, alerts blocked]
---

# 🛡️ Network policy and egress

kwatch ships with a NetworkPolicy that lets it reach what it needs and nothing more. The installer decides whether to create it, so most clusters need no action.

## What the installer does

The installer checks which network plugin (CNI) your cluster runs.

| Your cluster | What the installer does |
|---|---|
| Enforces NetworkPolicy (Calico, Cilium, Antrea, Weave, kube-router, Azure NPM, GKE Dataplane V2) | Asks whether to let kwatch reach the API server and your alert destinations. Choose **Yes, allow these** and the policy is created. |
| Does not enforce it (kindnet, Flannel) | Leaves kwatch's policy off. Nothing would be blocked anyway. |
| Cannot tell | Leaves the policy off. Turn it on under **Settings** if you need it. |

An existing install keeps what it has: the installer never adds the policy to an install that opted out, and never removes it.

## What kwatch needs outbound

The default policy allows:

- **DNS** on port 53, and the cluster DNS metrics port (9153) to the kube-dns pods.
- **The Kubernetes API server**, on ports 443 and 6443, at any address because it differs per cluster.
- **Kubelets** on port 10250, for node stats.
- **HTTPS (443)** to your alert providers, to `api.github.com` for the update check, and to `api.kwatch.dev` for <span className="badge badge--primary">PRO</span> license checks.
- **Traffic inside the cluster**, on any port, so in-cluster receivers and probe targets work.

Inbound, only pods in kwatch's own namespace can reach the health port, plus any scrapers you list.

## When alerts are blocked

| Message | Meaning | Fix |
|---|---|---|
| `No rules added. Allow kwatch's egress to the API server and your alert destinations` | You chose to write the rules yourself, so kwatch's outbound traffic is blocked until you allow it. | Allow the traffic above, or run the installer again and choose **Yes, allow these**. |
| `kwatch could not verify the license recently; Pro keeps working for now` | kwatch cannot reach `api.kwatch.dev` on 443. Pro keeps working for a grace period. | Allow HTTPS egress to `api.kwatch.dev`. |
| A provider never delivers | The provider uses a port other than 443, for example SMTP on 587 for email. | Open that port with `networkPolicy.extraEgressPorts`, or add a full rule with `networkPolicy.extraEgress`. |
| Active probes report every external target down | The target or your proxy is outside the cluster on a port the policy does not open. | Open the port with `extraEgressPorts`, or set `networkPolicy.allowProbeEgressAll: true`. |

Extra rules go in the chart values, which the installer passes to Helm installs. To turn the policy off, set `networkPolicy.enabled: false`. Set `networkPolicy.allowDefaults: false` only when your own rules cover the API server, kubelets and probes, or kwatch cannot start.

Still stuck? See [Troubleshoot missing or delayed alerts](/operations/troubleshooting).
