---
layout: ../layouts/Legal.astro
page: privacy
title: Privacy policy
description: What data kwatch collects for accounts and Pro licenses, how telemetry works, how long data is kept and how to delete it.
updated: Dec 5, 2026
lead: kwatch runs in your cluster. The free Community edition needs no account and never contacts us about licensing.
---

This policy covers the kwatch website (`kwatch.dev`), the account portal and
the license service at `api.kwatch.dev`. kwatch is operated by Abdelrahman
Ahmed ("we"). Contact: [hello@kwatch.dev](mailto:hello@kwatch.dev).

kwatch runs in your own cluster. The free Community edition needs no account,
and without a license key it never contacts the license service. The one
exception is the anonymous telemetry ping described below.

## What we collect

| Data | When | Why |
| --- | --- | --- |
| Email address | You sign up or sign in | To create your account, send sign-in links and send license notices (for example, a license about to expire) |
| Session cookie (`__Host-kw_session`) | You sign in | To keep you signed in. It is strictly necessary; we store only a hash of it |
| Sign-in binding cookie (`__Host-kw_signin`) | You ask for a sign-in link | To make sure the link is opened in the same browser. It is strictly necessary and short-lived |
| License usage: license ID, hashed cluster ID, cluster proof hash, instance public key, kwatch version, node count, last renewal time | A licensed kwatch activates, or checks its license once a day | To bind one license to one cluster, prevent key sharing and show the cluster on your account page |
| License event log: activations, moves, renewals that failed, emails sent | License changes | To enforce transfer and free-license limits and investigate abuse |
| Free-license records: a one-way hash of your email and, for work email domains, the domain name (for example `acme.com`) | You get a free Pro license | To limit free Pro licenses to 5 clusters per company domain with a work email, 2 per account with a personal email |
| Page views and install-button counts on `kwatch.dev`, `docs.kwatch.dev` and `blog.kwatch.dev` | You open a page or copy the install command | To see which pages are read. Cloudflare Web Analytics is cookieless and sets no identifier. Button counts are a bare event name and a 1, with no IP address or user agent |
| IP address | Any request to `api.kwatch.dev` | Abuse prevention only. Kept as a one-way scramble, deleted within 9 days, never stored with your account or licenses. |

We never receive workload names, logs, secrets, alerts or any other content
from your cluster. The cluster ID is a one-way hash of the `kube-system`
namespace UID, and the raw UID never leaves your cluster.

### IP addresses

We use your IP address only to prevent abuse. To limit request rates, the API
keeps a scrambled, one-way version of it, never the address itself. These
records are deleted within 9 days, and most within 2. They are never stored
with your account or licenses.

### Anonymous counts

kwatch.dev counts three things, as totals only: clicks on the install buttons, clicks on Copy, and downloads of `kwatch.sh`. kwatch does not store IP addresses or cookies with the counts, and no identifiers are attached, so they can't be tied to you or your cluster. We use them to see which parts of the page help people install kwatch. There are no advertising cookies.

kwatch.dev also uses Cloudflare Web Analytics, which counts page views without cookies and without storing IP addresses.

## Pro checks stay in your cluster

In Community, kwatch counts what its Pro checks find (by category, such as readiness probes) and shows the count in the startup message. The counts are computed in your cluster and are never sent to us. `app.hideProHints: true` turns off the alert line and startup count.

## Telemetry

Telemetry is on by default. kwatch sends anonymous usage stats at most
once every 7 days: an ID derived from your cluster (a one-way hash that
can't be traced back to the cluster or linked to your license) and the kwatch
version, so we can see which versions are in use. It is separate from licensing, works in the
Community edition too, and contains no personal data. Turn it off with
`telemetry.enabled: false` or `KWATCH_TELEMETRY=false`.

## How long we keep data

| Data | Kept |
| --- | --- |
| Account, licenses and activation records | Until you delete your account |
| Sign-in links | 15 minutes, single use |
| Sessions | 30 days, or until you sign out |
| License event log | 180 days, keyed by license ID only |
| Telemetry ping (anonymous ID, kwatch version, last seen) | One row per anonymous ID, overwritten on each ping. There is no automatic deletion yet, so it is kept until removed on request |
| Free-license records (email hash, company domain) | Kept after account deletion so deleting an account cannot reset the free-license limit |

## How we use data and legal bases

We use data only to provide the account and license service, send the emails
described above, prevent fraud and abuse, and keep the service secure. For
people in the EU, UK and similar jurisdictions, our legal bases are performing
our contract with you (accounts and licenses) and our legitimate interests in
preventing abuse and securing the service (rate limiting, free-license limits, event
log).

We do not sell your data and do not share it for advertising.

## Processors

| Processor | Role |
| --- | --- |
| Cloudflare | DNS, the API at `api.kwatch.dev`, its database, and the Turnstile bot check on the sign-up form |
| Resend | Delivers sign-in and license emails |
| Cloudflare Pages | Hosts the website |

These providers may process data outside your country, including in the
United States, under their own data protection terms.

## Your rights

You can access, correct, export or delete your data. To delete your account,
sign in and use **Delete account** on the [account page](https://app.kwatch.dev/account). This
removes your account, sessions, licenses and activation records. For other
requests, email [hello@kwatch.dev](mailto:hello@kwatch.dev). If you are in
the EU or UK, you may also complain to your data protection authority.

## Children

kwatch is a tool for operating Kubernetes clusters and is not directed at
children under 16.

## Changes

We will post changes on this page and update the date above. Material changes
will be announced on this site.
