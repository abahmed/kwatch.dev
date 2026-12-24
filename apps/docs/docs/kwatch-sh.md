---
sidebar_position: 2
title: "kwatch.sh installer reference: options and what it verifies"
sidebar_label: kwatch.sh manager reference
description: Install, configure, upgrade, verify, and uninstall kwatch with the interactive kwatch.sh manager.
keywords: [kwatch.sh, Kubernetes installation, kwatch manager, Kubernetes Secrets]
---

# 🧭 The `kwatch.sh` manager

`kwatch.sh` is the easiest way to install and manage kwatch. It is a small
Bash script that uses your existing `kubectl` access; it does not install a
second package manager.

## 🚀 Start here

Requirements:

- `kubectl` connected to a Kubernetes cluster
- `curl`
- permission to install namespace-scoped resources and cluster-scoped CRD/RBAC
  resources

```bash
bash <(curl -fsSL https://kwatch.dev/kwatch.sh)
```

To inspect it before running it:

```bash
curl -fsSL https://kwatch.dev/kwatch.sh -o kwatch.sh
less kwatch.sh
bash kwatch.sh
```

The script is plain Bash and is published in
[kwatch.sh](https://kwatch.dev/kwatch.sh). To check it and what it verifies,
see [Verify the installer](verify-installer.md).

The manager checks the cluster, lets you configure zero, one, or several alert
providers, stores credentials in a Kubernetes Secret, installs the CRD and
hardened workload, and
waits for the deployment to become ready. It also verifies restricted Pod
Security labels, non-root/read-only execution, dropped capabilities,
`RuntimeDefault` seccomp, and the `0400` Secret volume mode before reporting
success. It applies the namespace's restricted Pod Security labels itself, so
the normal install does not require a separate `kubectl apply` or label step.
Choosing no provider is valid for a monitor-only installation; providers can be
added later by running the manager again and choosing **Edit notification
providers**.

This is the supported installation path. It downloads and applies the matching
release resources itself; do not apply `deploy.yaml` or `config.yaml` manually,
because that bypasses the guided Secret handling and security verification.

## 🎯 Choose a cluster safely

If your kubeconfig has more than one context, the manager shows the contexts
and asks you to choose one. It passes that context explicitly to `kubectl`; it
does not change your current context.

For a non-interactive inspection of the script itself, use `--help` or
`--version`:

```bash
bash kwatch.sh --help
bash kwatch.sh --version
```

`--version` reports the guided-catalog format version, not the installed Kwatch
application version. The application version is shown by the manager's status
screen after it connects to a cluster.

## 📋 Interactive actions

The manager is intentionally run without lifecycle arguments:

```bash
bash <(curl -fsSL https://kwatch.dev/kwatch.sh)
```

After selecting a cluster, it detects the running kwatch Deployment and shows
only actions that match the detected state:

- No running Deployment: install or exit.
- A running version below `v1.0.0`: uninstall legacy kwatch and fresh-install
  or exit.
- A healthy running version `v1.0.0` or newer: upgrade, edit notification
  providers, edit settings, edit Deployment resources and placement, view
  capabilities, manage the license (**License / Pro**), view logs, restore a
  previous configuration, view status, or uninstall.
- An unhealthy or unidentified Deployment: repair by upgrading, view status,
  or uninstall.

Configuration resources without a running Deployment do not count as an
installation. They are preserved and the manager explains that a fresh
installation is available.

## 🔑 License / Pro

Community needs no key. For [Pro](/editions) open **License / Pro**:

- **Show license status** prints the license state.
- **Add or replace key** stores your key in a Kubernetes Secret and wires it
  to kwatch as `KWATCH_LICENSE_KEY`. A fresh install also offers this step.
- **Move license to this cluster** takes the license over from the cluster
  that holds it; it counts toward the 3 moves per 30 days.
- **Remove key** releases the license so another cluster can use it, and can
  delete the license Secrets.

The key is kept across upgrades and travels with configuration backups. See
[License](/license) for how to get a key.

## 📈 Node stats

kwatch reads disk, volume, memory and CPU use from the kubelet on each node, and
only from a kubelet whose certificate the cluster signed. Clusters made with
kubeadm or kind usually start with self-signed ones. After an install, and from
**Check node stats** in the menu, the manager names those nodes and shows the
steps. It never changes a node itself.

On each node:

1. Add `serverTLSBootstrap: true` to `/var/lib/kubelet/config.yaml`.
2. Restart the kubelet: `sudo systemctl restart kubelet`. Running Pods keep
   running.

Then open **Check node stats** again. It checks each certificate request: that
the node sent it, in its own name, for a server certificate only, and only for
its own addresses. After you say yes, it approves the ones that pass. Do this
soon after the restart: until the request is approved, `kubectl logs` and
`kubectl exec` don't work on that node.

With kubeadm, add the same line to the `kubelet-config` ConfigMap in
`kube-system`, so new nodes and upgrades keep it. Kubernetes sends a new request
when a node joins and before a certificate ends, usually once a year; approve it
from the same menu entry.

On nodes your cloud manages, turn on kubelet serving certificate rotation in the
node pool instead.

## 🔐 What the manager protects

- Credentials go into a Secret, not a ConfigMap.
- The generated `config.yaml` contains only `${file:/config/...}` references;
  a plain credential is rejected by the kwatch process.
- The manager validates names, versions, and required permissions.
- Config is backed up before an upgrade.
- A failed rollout restores the previous config and attempts a rollback.
- Optional TLS monitoring is enabled only after you approve its Secret access.
- Uninstall preserves the CRD, configuration resource, settings records,
  backups, the state volume and its keys, and namespace. It removes the dashboard and the configuration
  Secret, which holds your alert channels.
- An install made with Helm is removed with Helm. If `helm` isn't available, or
  another tool such as Argo CD deployed the chart, the installer says so and
  removes nothing.

## Full cleanup

Uninstall keeps some things on purpose. To remove them as well, run these after
the uninstall (replace `<namespace>` with yours; the default is `kwatch`):

```bash
# configuration resource and backup Secrets made by the installer
kubectl -n <namespace> delete kwatchconfig --all
kubectl -n <namespace> delete secret -l app.kubernetes.io/managed-by=kwatch.sh
# state volume (incident history)
kubectl -n <namespace> delete pvc kwatch-data
# the namespace, then the CRD
kubectl delete namespace <namespace>
kubectl delete crd kwatchconfigs.kwatch.abahmed.dev
```

If you installed with Helm, `helm uninstall` leaves the CRD, the license
instance Secret (`kwatch-license-instance`) and the PVC. Delete them the same
way.

## 🔎 What the installer verifies

The installer downloads release files over HTTPS, so TLS protects the
connection. It uses `curl -f`, so an HTTP error stops the run instead of
applying an error page. It accepts only release tags that match a strict
pattern (`vX.Y.Z` or `vX.Y.Z-rc.N`), and it fetches the manifests, such as
`deploy/deploy.yaml` and the CRD, from the GitHub tag of that release.

From `v1.0.0-rc.20` on, every release publishes a `SHA256SUMS` file with the
checksums of six files: `deploy/deploy.yaml`, `deploy/deploy-no-secrets.yaml`,
`deploy/crd.yaml` and the three catalogs (`deploy/config-catalog.tsv`,
`deploy/feature-catalog.tsv` and `deploy/provider-catalog.tsv`). Before it
applies a file, the installer downloads `SHA256SUMS` for the selected tag and
compares it with the file it fetched (using `sha256sum` or `shasum -a 256`).
A mismatch, a missing entry, or a failed download of `SHA256SUMS` stops the
install with a message, and nothing is applied.

The signature check depends on `cosign`:

- **`cosign` installed and the signature bundle (`SHA256SUMS.sigstore.json`)
  published.** The installer verifies the signature against the release
  workflow's identity. If it does not verify, the installer always stops.
- **`cosign` installed and no bundle, on `v1.0.0-rc.20` or newer.** The
  installer stops, interactive or not. Set `KWATCH_ALLOW_UNVERIFIED=1` to
  continue on the SHA-256 check alone; it prints a warning.
- **`cosign` not installed.** The installer prints a notice and checks the
  SHA-256 only. It does not stop.

You can run the same check by hand:

```bash
cosign verify-blob --bundle SHA256SUMS.sigstore.json \
  --certificate-oidc-issuer=https://token.actions.githubusercontent.com \
  --certificate-identity-regexp='^https://github.com/abahmed/kwatch/.github/workflows/publish.yml@' \
  SHA256SUMS
```

Releases older than `v1.0.0-rc.20`, including `v0.10.5`, have no `SHA256SUMS`.
For those the installer warns that the files cannot be verified and asks you
to confirm in an interactive terminal (the default is No). Without a terminal
it stops unless you set `KWATCH_ALLOW_UNVERIFIED=1`. The catalogs are optional:
without `SHA256SUMS` the installer skips them. The `deploy.yaml` image is pinned by tag, not by digest. To check the
image yourself, run `cosign verify ghcr.io/abahmed/kwatch:<tag>`; see
[Release integrity](/release-integrity) for the checksums, SBOMs and
provenance.

Installs made by the installer use `deploy.yaml`, or `deploy-no-secrets.yaml`
when you answer No to the Secrets question. Both carry the same
`least-privilege` list as the Helm chart (the second without Secrets) and a
NetworkPolicy; see
[RBAC and deployment security](/operations/rbac-and-security). The
[Permissions](/operations/rbac-and-security#permissions) section lists exactly
what kwatch can read and write, and how to turn off Secret access.

## 🧪 Version-aware settings

The manager loads the configuration, feature, and guided-provider catalogs for
the installed release. It caches each catalog in the cluster and only reuses a
cache entry when it is tagged for that exact release. There are no embedded
catalog fallbacks in `kwatch.sh`; if the matching artifact and cache are both
unavailable, catalog-dependent actions stop with an explicit error. The provider catalog covers
every supported notification provider, defines each documented prompt, and
marks whether its value must be stored as a Secret file. The guided flow asks
for the selected provider's authentication first, then required destinations,
then optional presentation settings. You may intentionally choose no provider
and add more than one provider in the same run.

When the latest Stable release does not publish the catalogs required by the
manager, it offers a catalog-ready Release Candidate and asks before using it.
The manager confirms target-release selection, legacy replacement, namespace
security changes, and any Deployment recreation before making those changes.

When an older kwatch Deployment is found, the manager reuses its mounted
configuration Secret when one is present before writing changes. During an
update it preserves the old immutable selector; if Kubernetes still rejects
the workload, it
recreates only that Deployment and keeps the configuration resource and Secret.
For ConfigMap-based legacy installs, **Uninstall legacy kwatch and
fresh-install** validates the target catalogs, creates a timestamped backup
Secret, displays its name, and then waits for explicit confirmation before
removing the old namespaced resources and performing a fresh installation. No
automatic settings migration is attempted. Editing providers lists the current
providers and preserves providers you did not edit unless you explicitly
confirm removal.

Telemetry is a normal `telemetry.enabled` setting under **Edit settings**. It
is not asked during installation or provider configuration; fresh installs use
the catalog default and upgrades preserve the existing value.

Provider and settings prompts support `back`. It discards the current partial
edit and returns to the previous menu without saving a partial configuration.

## Environment variables

The manager remains interactive, but these variables make a controlled run
repeatable:

| Variable | Purpose |
| --- | --- |
| `KWATCH_CONTEXT` | Select a kubeconfig context without opening the picker. |
| `KWATCH_NAMESPACE` | Installation namespace; defaults to `kwatch`. |
| `KWATCH_RELEASE` | Managed release name; defaults to `kwatch`. |
| `KWATCH_LICENSE_KEY` | Pro license key (`KW1-...`). Install and upgrade store it and apply it without prompting. |
| `KWATCH_STORAGE` | `pvc` (default) or `emptydir`. Where kwatch keeps state; an `emptyDir` is lost when the pod moves. |
| `KWATCH_STORAGE_CLASS`, `KWATCH_STORAGE_SIZE` | StorageClass and size (default `2Gi`) of the state volume. |
| `KWATCH_PLAIN_UI=true` | Disable colour, cursor control, and spinners. |
| `KWATCH_ALLOW_NAMESPACE_LABELS=true` | Permit labels on an existing shared namespace after review. |
| `KWATCH_SKIP_ADMISSION_PREFLIGHT=true` | Skip the injector dry-run only when the cluster requires it. |
| `KWATCH_SHOW_DIFF=true` | Show the Kubernetes diff during upgrades. |
| `KWATCH_ROLLOUT_TIMEOUT` | Deployment rollout timeout; defaults to `5m`. |
| `KWATCH_BACKUP_KEEP` | Number of configuration backups to retain; defaults to `5`. |

Run the manager without an action and choose the operation from the
state-aware menu. Three actions run without questions, for scripts. They need
kwatch already installed and a Pro license:

| Action | What it does | Variables |
|---|---|---|
| `share-dashboard` | Shares the dashboard (setting `KWATCH_DASHBOARD_EXPOSE` does the same) | `KWATCH_DASHBOARD_*`, see `--help` |
| `setup-sso` | Sets up dashboard sign-in | `KWATCH_SSO_*`, see [Dashboard sign-in](/dashboard-sso#without-questions) |
| `setup-observability` | Sets up metrics and logs | `KWATCH_OBS_*`, see [Metrics and logs](/observability#without-questions) |

`--help` and `--version` also work. Any other argument is refused. A non-interactive
session must provide `KWATCH_CONTEXT` when more than one kubeconfig context is
available.

The release workflow generates these catalogs from Go definitions. When a new
setting or guided provider is added, update its source definition and regenerate
the release artifacts.

## 🆘 Troubleshooting

```bash
kubectl get pods -n kwatch
kubectl logs -n kwatch deployment/kwatch
```

Run the manager again and choose **View status**. The
[installation guide](/installation) explains the supported managed
lifecycle and health checks.
