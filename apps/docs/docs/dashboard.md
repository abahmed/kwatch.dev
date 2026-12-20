---
sidebar_position: 1
title: "kwatch dashboard: see your issues in a browser"
sidebar_label: Dashboard
description: Turn on the kwatch dashboard from the installer, see active and resolved issues in your browser, share it with your team, and manage its password.
keywords: [kwatch dashboard, release line, Kubernetes dashboard, incident dashboard, kwatch Pro, kwatch.sh, share dashboard]
---

# 🖥️ Dashboard <span className="kw-pro">Pro</span>

:::info Pro
The dashboard is part of kwatch Pro, which is free during early access. It needs kwatch v1.2 or newer. See [Community vs Pro](/editions).
:::

The dashboard is a read-only web page that shows what kwatch sees: the issues
that need you now, the full story of each one, what recovered, and whether
kwatch itself is healthy. It changes nothing in your cluster, so it is a good
page to open when someone asks "is anything wrong?"

## What you can see

- **Active issues.** Everything that needs attention, most urgent first. Filter
  by namespace, by how urgent it is, or by searching for a name. When nothing
  is wrong, the page says all clear.
- **Issue detail.** Click an issue to see the likely cause in plain words, the
  suggested fix with commands you can copy, a timeline of what happened, and the
  log lines kwatch captured.
- **Resolved.** Issues that recovered in the last 7 days, so you can check that
  a fix held.
- **Noisy workloads.** The Overview points out a workload that keeps
  producing alerts, so you can fix or silence it.
- **kwatch status.** The version, when kwatch last checked your cluster, which
  namespaces it watches, and whether each alert channel is delivering.

## Turn it on

Run the installer and choose **Dashboard** from the menu:

```bash
bash <(curl -fsSL https://kwatch.dev/kwatch.sh)
```

The Dashboard entry shows its state next to it: off, on and local only, or
shared. Choose **Turn on, local only** and the installer:

1. Turns the dashboard on and restarts kwatch.
2. Prints a link and a password. Save the password in your password manager.
3. Opens the dashboard in your browser.

Local only means nothing leaves your computer. The dashboard opens at a
`localhost` address while the installer window stays open. Press Ctrl-C to
close the connection; the dashboard stays on, and **Open the dashboard** in the
menu connects you again.

:::tip Persistent storage
Turning the dashboard on restarts kwatch. If kwatch keeps its data in a
temporary volume, it forgets the issues it was tracking and finds them again on
its next check. The installer tells you before it restarts in that case.
:::

If you see "part of Pro" when you open the menu, add your key first from
**License / Pro**. If you see "doesn't have the dashboard yet", upgrade kwatch
from the main menu; the dashboard needs v1.2 or newer.

## Pages

- **Overview**: a status line (how many issues are happening now, by level), the issues to look at first, and what changed behind active issues. It also carries two summaries:
  - **Releases.** The bad releases of the window set by `releases.windowHours` (24 hours by default): how many went wrong, each linked to the issue it opened, with the command to undo it, `kubectl rollout undo <kind>/<name> -n <namespace>`. Argo CD and Flux releases get a Git revert instead.
  - **This week.** How many issues alerted, how many resolved, and the median time to resolve.
- **Issues**: every issue in one filterable list with search, quick views and saved views. An issue page shows its cause, proof, impact, who was alerted and a timeline.
- **Activity**: what changed recently, newest first.
- **kwatch**: whether kwatch itself is working, what it watches and where its alerts go.

Problems that were already failing for more than `oldProblemDays` (default 30)
when kwatch first saw them are only counted, in one quiet line on Overview. A
cluster with `app.environment: non-production` shows "Non-production" and never
pages.

## Views

The Issues list is one list. With the default sort, active issues sit under the
headings Urgent, Needs attention and Low. Each row shows the title and one plain
line of why. Narrow the list with search and filters, or with a quick view:

- **Ongoing**: open for over a day and unchanged since.
- **Cleanup**: leftovers that are not urgent, such as objects a removed
  controller left behind or unused Services.
- **Not acknowledged**: Urgent and Needs attention issues nobody has
  acknowledged.

A saved view keeps filters, search, order and columns. The page shows at most
three quick views, those with issues first and each with its count, and at most
three saved views: the default, then the ones used most recently. The
**Views** menu lists every quick view and saved view, with "Save current view…"
and "Edit views".

## Browser notifications

**Browser alerts** are on by default for Urgent and Needs attention issues. A
browser that already allows notifications for the dashboard gets them at once;
otherwise one prompt asks, since a browser allows them only after a click.
"No thanks", or turning them off in Settings, is kept. kwatch sends
each change at the level you pick through the browser's push service (Web Push,
encrypted for that browser), so they arrive with every dashboard tab closed.
They cover confirmed issues only. **Send a test notification** checks the path.
Signing out, turning them off or a new password stops them.

## Share it with your team

Choose **Share with my team**. The installer looks at your cluster and shows only
the ways that will work there. It creates nothing until you confirm, and it
never shares anything if you just press Enter, because the menu starts on
**Local only**. Every shared way gives your team an https address, and kwatch refuses to sign anyone
in over plain http (the outside-proxy way is explained below).

You need to control the address you pick (for example `kwatch.example.com`) at
your DNS provider. The installer prints the exact DNS record to add. Some
setups let you also limit access to certain IP addresses; the password is still
needed.

When setup finishes, the installer checks the address from your computer and
prints "Ready at https://…" only when it answers.

### Local only

Opens in your browser while the installer window stays open. Pick this to try
the dashboard, or when only you need it.

### Ingress

An Ingress is your cluster's front door for web traffic. Pick this when other
apps in the cluster already have a normal https address. The installer finds
your ingress controller (nginx, Traefik, HAProxy, Contour, Kong, AWS ALB, GKE,
Azure Application Gateway and others), and can get a certificate for you from
cert-manager (a tool in your cluster that gets certificates for you), use a
certificate Secret you already have, or make a self-signed one for a test (works
at once, but browsers warn until you trust it). It also supports Tailscale and ngrok ingress, which give the
dashboard an address without a DNS step.

### Gateway API or Istio

Pick this when your cluster uses Gateways (the newer kind of front door) or Istio
rather than Ingress. The
installer adds an HTTPRoute (Gateway API) or a VirtualService (Istio) to a
Gateway you choose. It never edits the Gateway itself. With an HTTPRoute, your
alerts include the dashboard link built from the route's hostname and path.

### OpenShift Route

Pick this on OpenShift. The default address is the kind OpenShift gives every app,
and it already has a certificate.

### Load balancer

Pick this when you have no ingress and your cloud (or MetalLB or kube-vip on your own hardware) can
give kwatch its own address. kwatch handles https itself, using the certificate
you choose. You can make it reachable from the internet or only from inside
your network.

### NodePort

Opens one port on each machine in the cluster, and kwatch handles https itself.
Pick this for a small cluster without a load balancer. Point your address at
several machines so the link survives one going away.

### Cloudflare Tunnel or another outside proxy

Pick this only if you already run something outside the cluster that adds https
for you. kwatch receives plain http from your proxy and trusts it to say the
visit was over https, so the installer asks you to type `yes` after explaining
this. Use it only when the proxy is the only way in from outside.

### Service only

kwatch creates its internal address and shows it. Pick this if you will set up
access yourself. The next page, [Dashboard setup](/dashboard-setup), shows how.

## Show or reset the password

- **Show my access link and password** prints the link, and the password after
  you press Enter. For a shared dashboard it also tells you whether the
  certificate is ready.
- **Reset password** makes a new password and signs everyone out. Use it if the
  password was shared too widely or you lost it.

Anyone with the link and the password can read your issues, so share them only
with the people who should see them. A sign-in lasts 12 hours, and restarting
kwatch (an upgrade, for example) signs everyone out. After 10 wrong passwords
in a minute from one address, sign-in waits until the next minute.

## Change how it is shared

Choose **Change how it's shared** to see the current setup and move to another
way. The installer sets up the new way, checks it, and only then
removes the old one. If both would use the same address, it removes the old one
first and tells you the link stops for a short while. It only ever removes what it created; your own Ingresses,
Gateways and Secrets are left alone. **Switch to local only** takes the shared
link down and keeps your password.

## Turn it off

Choose **Turn off**. The link stops working and the password is deleted. Your
issues and alerts are not affected. If you shared the dashboard, the installer
also removes what it created for sharing. DNS records, cloud certificates and
Secrets you supplied are not touched, so remove the DNS record when you like.

## Next steps

- [Dashboard setup](/dashboard-setup) for Helm (a package manager for Kubernetes), GitOps (keeping your settings in Git) and your own Ingress.
- [Dashboard API](/dashboard-api) to read the same data from a script.
- [Is kwatch working?](/operations/is-kwatch-working) for other ways to check on kwatch.
