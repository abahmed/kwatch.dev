---
sidebar_position: 3
title: "Dashboard sign-in: single sign-on with OIDC, a proxy or ALB"
sidebar_label: Dashboard sign-in (SSO)
description: Let your team sign in to the kwatch dashboard with the account they already have. OpenID Connect, Cloudflare Access, Google IAP, AWS ALB, oauth2-proxy, allow rules and session lifetime.
keywords: [kwatch dashboard SSO, kwatch OIDC, dashboard.auth, Entra ID, Okta, Keycloak, Cloudflare Access, Google IAP, AWS ALB, oauth2-proxy]
---

# 🔐 Dashboard sign-in <span className="kw-pro">Pro</span>

People sign in to the [dashboard](/dashboard) with the account they already
have. kwatch shows who is signed in and names them in its log. Single sign-on
is part of Pro, which is free during early access, and it is off until you
set it up. Until then the shared password and the API token work as before.

Use one of the first two ways. The third works beside either:

- **OpenID Connect (OIDC).** kwatch signs people in with Google, Microsoft
  Entra ID, Okta, Keycloak, Auth0, GitLab, Dex or any provider that speaks
  OpenID Connect.
- **GitHub.** kwatch signs people in with a GitHub App you create, and lets in
  your organization or some of its teams. Needs kwatch v1.6.0-rc.3 or later.
- **A proxy in front of kwatch.** Cloudflare Access, Google IAP, an AWS
  Application Load Balancer (ALB), oauth2-proxy or Pomerium signs people in and
  tells kwatch who they are.

## Set it up with the installer

Turn on the [dashboard](/dashboard-setup) first, with an https address.
Then run the [installer](/kwatch-sh):

```sh
bash <(curl -fsSL https://kwatch.dev/kwatch.sh)
```

1. Open **License / Pro**, then **✨ Set up Pro features**, then **Single sign-on**.
   The same entry is in the **Dashboard** menu. Pro must be active; add your key
   under **License / Pro** first (see [License](/license)).
2. Choose how your team signs in: **With Google, Microsoft, Okta or
   another provider (OpenID Connect)**, **With GitHub**, **Through a proxy in
   front of kwatch**, or remove single sign-on.
3. Answer the prompts. For OpenID Connect the installer shows the redirect
   address to register with your provider. It stores the client secret in the
   Secret `<release>-oidc` and gives it to kwatch as
   `KWATCH_DASHBOARD_OIDC_CLIENT_SECRET`, so it never sits in the config file.
4. Say who may sign in (domain, emails or groups), whether to keep the shared
   password, and how long sessions last. The installer shows a review, then
   applies it.

The rest of this page lists the same settings for Helm and GitOps, where you set
`dashboard.auth` yourself.

### Without questions

For scripts, run the installer with the `setup-sso` action and set the answers
as variables. The dashboard must be on and the license must be Pro. A problem is
reported as the cause, then the fix.

```sh
KWATCH_SSO=oidc \
KWATCH_SSO_ISSUER=https://idp.example.com \
KWATCH_SSO_CLIENT_ID=kwatch \
KWATCH_SSO_CLIENT_SECRET="$CLIENT_SECRET" \
KWATCH_SSO_ADDRESS=https://kwatch.example.com \
KWATCH_SSO_ALLOW_DOMAINS=example.com \
bash <(curl -fsSL https://kwatch.dev/kwatch.sh) setup-sso
```

| Variable | What it sets |
|---|---|
| `KWATCH_SSO` | `oidc`, `github`, `proxy` or `password` (`password` removes single sign-on) |
| `KWATCH_SSO_ISSUER`, `_CLIENT_ID`, `_CLIENT_SECRET`, `_NAME`, `_ADDRESS` | OpenID Connect: provider address, client, button label and the https address people open. GitHub needs `_CLIENT_ID`, `_CLIENT_SECRET` and `_ADDRESS` |
| `KWATCH_SSO_GROUPS_SCOPE` | Any value adds the `groups` scope |
| `KWATCH_SSO_PROXY` | `cloudflare`, `iap`, `alb` or `header` |
| `KWATCH_SSO_TEAM`, `_ARN`, `_REGION`, `_HEADER`, `_AUDIENCE` | Proxy details: Cloudflare team domain, ALB ARN and region, header name (header mode), audience |
| `KWATCH_SSO_ALLOW_DOMAINS`, `_EMAILS`, `_GROUPS` | Who may sign in; at least one |
| `KWATCH_SSO_PASSWORD` | `keep` (default) or `off` |
| `KWATCH_SSO_SESSION` | Session length from `15m` to `168h`, like `2h` |

## Who may see the dashboard

`dashboard.auth.allow` lists the rules. A person is let in when any entry
matches. With single sign-on on and no rule, kwatch does not start and says so.

```yaml
dashboard:
  auth:
    allow:
      domains: [example.com]      # anyone with an example.com address
      emails: [pat@partner.test]  # plus this person
      groups: [sre]               # plus members of this group
```

Emails and domains are compared in lower case, and a domain is exact
(`example.com` does not match `mail.example.com`). Groups are compared exactly
as the provider sends them. The rules are applied again on every request, so
removing an entry takes effect at once.

:::tip Prefer group or domain rules where the email is not verified
Microsoft Entra ID sends no `email_verified` claim, and its `email` claim is
optional. Authorize by group (use the group object ID) or by domain, and use the
address only to name the person.
:::

## OpenID Connect

```yaml
dashboard:
  trustedProxies: ["10.1.2.3"]     # the proxy or Ingress that ends TLS
  auth:
    allow:
      domains: [example.com]
    oidc:
      enabled: true
      name: Example                # the button: "Sign in with Example"
      issuer: https://idp.example.com
      clientID: kwatch
      clientSecret: ${file:/var/run/secrets/kwatch-dashboard/oidc-client-secret}
      redirectURL: https://kwatch.example.com/auth/oidc/callback
```

Register `redirectURL` with the provider. It must end in `/auth/oidc/callback`.
The client secret never goes in the config file: use a `${file:...}` reference
to a mounted Secret, or set `KWATCH_DASHBOARD_OIDC_CLIENT_SECRET`. A provider
that issues a public client with PKCE alone needs no secret.

kwatch uses the Authorization Code flow with PKCE, a `state` and a `nonce`. It
checks the ID token's signature, issuer, audience, expiry and nonce, and refuses
the sign-in if any of them is wrong. It keeps only the ID token's email, name
and groups, never a token of the provider.

`scopes` default to `openid`, `email` and `profile`. Add `groups` where the
provider needs it. `emailClaim`, `nameClaim` and `groupsClaim` rename the
claims kwatch reads. A provider that says the email is not verified is refused.

| Provider | Issuer | Notes |
|---|---|---|
| Google | `https://accounts.google.com` | No groups. Use `domains` or `emails`, and `hostedDomain` to require a Workspace account. |
| Microsoft Entra ID | `https://login.microsoftonline.com/<tenant-id>/v2.0` | Authorize by group object ID. |
| Okta | `https://example.okta.com` | Add a Groups claim to the ID token and the `groups` scope. |
| Keycloak | `https://keycloak.example.com/realms/<realm>` | Add a Group Membership mapper named `groups` to the client, with full group path off. Leave the `groups` scope out: Keycloak refuses a scope it does not know. |
| Dex | Your Dex address | Dex lists organisations and teams as groups. |

Auth0, GitLab and others work the same way with their issuer, client ID and
secret.

### Google

1. In the Google Cloud console, open **APIs & Services**, then **Credentials**,
   and create an **OAuth client ID** of type **Web application**.
2. Under **Authorized redirect URIs**, add
   `https://kwatch.example.com/auth/oidc/callback` with your own address.
3. Copy the client ID and the client secret into the installer.

Google sends no groups, so allow your company domain or specific people. When
you allow a domain alone, the installer also sets `hostedDomain`: only accounts
of your Google Workspace get in, not a personal account with such an address.

## GitHub

The installer prints a link that opens GitHub's new app page already filled in.
To do it by hand:

1. In your organization's settings, open **Developer settings**, then **GitHub
   Apps**, and create an app. Set its callback URL to
   `https://kwatch.example.com/auth/github/callback` with your own address, and
   turn its webhook off.
2. Give it two read-only permissions: **Members** (organization) and **Email
   addresses** (account). kwatch needs no access to your code.
3. Install the app on your organization.
4. Generate a client secret and put it in a Kubernetes Secret.

```yaml
dashboard:
  auth:
    allow:
      groups: [acme, acme/platform]   # an organization, or one of its teams
    github:
      enabled: true
      clientID: Iv23example
      redirectURL: https://kwatch.example.com/auth/github/callback
      existingSecret: kwatch-github   # Helm: its key is client-secret
```

For GitHub Enterprise, set `url` to your server's address. Membership is read
when someone signs in, so a person who leaves the organization keeps access until
their session ends. Shorten that with
[`sessionLifetime`](#session-lifetime).

## A proxy in front of kwatch

`dashboard.auth.proxy` believes a user only from the peers in
`dashboard.trustedProxies`, which must be set. A request from any other peer is
treated as having no user. Allow only the proxy to reach the dashboard port
(the chart's NetworkPolicy and `networkPolicyFrom`), and list only the proxy.

Configure the proxy to overwrite, not append, the identity and groups headers
on every request. kwatch refuses a request whose header has two values.

### Signed assertion (preferred)

Cloudflare Access, Google IAP and an AWS ALB add a signed token. kwatch checks
its signature, audience and expiry, so a request that slipped past the network
rule still cannot name a user.

```yaml
# Cloudflare Access
proxy: {enabled: true, mode: assertion, header: Cf-Access-Jwt-Assertion,
  jwksURL: https://<team>.cloudflareaccess.com/cdn-cgi/access/certs,
  issuer: https://<team>.cloudflareaccess.com, audience: <application AUD tag>}

# Google IAP
proxy: {enabled: true, mode: assertion, header: x-goog-iap-jwt-assertion,
  jwksURL: https://www.gstatic.com/iap/verify/public_key-jwk,
  issuer: https://cloud.google.com/iap,
  audience: /projects/<project-number>/global/backendServices/<id>}

# AWS Application Load Balancer
proxy: {enabled: true, mode: assertion, header: x-amzn-oidc-data,
  keyURL: "https://public-keys.auth.elb.<region>.amazonaws.com/{kid}",
  signer: <the load balancer ARN>,
  audience: <the OIDC client ID of the authenticate rule>}
```

`jwksURL` needs `audience`. `keyURL` needs `signer` and `audience`. On an ALB,
`audience` is the authenticate rule's client ID, which keeps rules that share a
load balancer apart.

### Plain header

oauth2-proxy, Pomerium and similar set a header with the email, and nothing
signs it. Use it only when the proxy is the only way to reach kwatch.

```yaml
dashboard:
  trustedProxies: ["10.1.2.3"]        # one address: /32 or /128
  auth:
    allow: {domains: [example.com]}
    proxy:
      enabled: true
      mode: header
      header: X-Auth-Request-Email
      groupsHeader: X-Auth-Request-Groups
      secretHeader: X-Kwatch-Proxy-Secret   # optional
      secret: ${file:/var/run/secrets/kwatch-dashboard/proxy-secret}
```

With Helm, keep the shared secret in your own Secret instead:
`dashboard.auth.proxy.existingSecret: my-proxy-secret` (key `proxy-secret`, or
set `.secretKey`). The chart mounts it and drops `proxy.secret`.

Header mode asks more of you:

- Every `trustedProxies` entry must be a single address (`/32` or `/128`).
- Add a shared secret header (`secretHeader` and `secret`). A request without
  the right value names nobody.
- Do not list a loopback address.

A proxy signs people out, not kwatch, so the sidebar shows the email and no
**Sign out**.

## Password sign-in

`dashboard.auth.password.enabled` is `true` by default, so the shared password
keeps working beside single sign-on. If your provider is down you can still get
in. Set it to `false` once single sign-on works. kwatch refuses that setting
unless OIDC or a proxy is on, so the dashboard always has a way in. The API
token is not affected.

## Session lifetime

A sign-in lasts 12 hours by default (`dashboard.sessionLifetime`). Set
`dashboard.auth.sessionLifetime` (for example `2h`) to end single sign-on
sessions sooner. Allowed values run from 15 minutes to 168 hours, and it can
only shorten the dashboard's own lifetime.

kwatch does not call the provider again after sign-in. A person disabled at the
provider keeps their session until it ends, so a short lifetime bounds that.
Removing the person from `dashboard.auth.allow` works at once.

## Helm values

| Value | What it does |
|---|---|
| `dashboard.auth.allow.emails`, `.domains`, `.groups` | Who may see the dashboard |
| `dashboard.auth.oidc.enabled`, `.name`, `.issuer`, `.clientID`, `.redirectURL` | OpenID Connect sign-in |
| `dashboard.auth.oidc.existingSecret`, `.secretKey` | Your Secret with the client secret (key defaults to `client-secret`); the chart mounts it |
| `dashboard.auth.proxy.enabled`, `.mode`, `.header` | Proxy sign-in, `assertion` or `header` |
| `dashboard.auth.proxy.jwksURL`, `.keyURL`, `.issuer`, `.audience`, `.signer` | Assertion checks |
| `dashboard.auth.proxy.groupsHeader`, `.secretHeader`, `.secret` | Header mode |
| `dashboard.auth.proxy.existingSecret`, `.secretKey` | Your Secret with the shared secret (key defaults to `proxy-secret`); the chart mounts it, and `proxy.secret` is dropped when it is set |
| `dashboard.auth.password.enabled` | Keep or turn off the shared password |
| `dashboard.auth.sessionLifetime` | Shorter lifetime for single sign-on sessions |
| `dashboard.existingSecret` | Your Secret with the shared `password` and `token` |

```yaml
dashboard:
  enabled: true
  trustedProxies: ["10.0.0.0/8"]
  auth:
    allow: {domains: [example.com]}
    oidc:
      enabled: true
      name: Example
      issuer: https://idp.example.com
      clientID: kwatch
      redirectURL: https://kwatch.example.com/auth/oidc/callback
      existingSecret: kwatch-oidc
    sessionLifetime: 2h
```

## If your license ends

Single sign-on is Pro, and so is the dashboard. If the license lapses, the
dashboard stays off, because Community has no dashboard, and kwatch logs:
`dashboard off: single sign-on needs Pro; renew the license or remove
dashboard.auth`. Detection and alerts keep working. Renew from the installer's
**License / Pro** menu and the dashboard comes back with your settings.

## Troubleshooting

| You see | Do this |
|---|---|
| kwatch does not start and mentions a rule | Add at least one `allow` entry. |
| "Sign in with ..." is missing | Check `oidc.enabled`, that the license is Pro, and that the dashboard is reached over https. |
| The provider says the redirect is wrong | Register `redirectURL` exactly, ending in `/auth/oidc/callback`. |
| Signed in but refused | The log names the person and the reason. Check the `allow` rules and, for groups, the `groups` scope and claim. |
| Entra people in many groups are refused | Entra sends no `groups` claim above 200 groups. Send only the groups assigned to the app, or use `domains` or `emails`. |
| Email is refused as not verified | The provider reports it unverified. Verify it there, or authorize by group. |
| Proxy sign-in names nobody | Check `trustedProxies` holds the proxy's address and the proxy overwrites the header. |
| The password page still shows | `dashboard.auth.password.enabled` is `true`. Set it to `false` when you no longer want it. |

Every sign-in, sign-out and refusal is logged with the email and the method
(`oidc`, `proxy` or `password`). A token, code or password is never logged.
