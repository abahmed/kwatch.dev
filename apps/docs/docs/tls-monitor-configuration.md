---
sidebar_position: 16
title: Kubernetes TLS certificate expiry alerts with kwatch
sidebar_label: TLS Monitor
description: how kwatch detects expired, expiring and invalid TLS certificates stored in Kubernetes Secrets, and the certExpiryDays setting
keywords: [kwatch, kubernetes, configuration, monitor, tls, certificate, ssl, expiry]
pagination_next: null
pagination_prev: null
---

# 🔒 TLS certificate monitor

:::info Pro
This feature is part of kwatch Pro, which is free during early access. See [Community vs Pro](/editions).
:::

TLS certificates protect HTTPS connections. This detector alerts when
a certificate stored in a Kubernetes Secret has expired, is about to expire with nothing to renew it, or is invalid.

Watches for TLS/SSL certificates in `kubernetes.io/tls` Secrets that have
expired, are about to expire, or are invalid. It needs Secret read access, which is on by default
(`watch.secrets: true`); with `watch.secrets: false` kwatch reports that it
cannot verify certificates.

## How detection works

1. kwatch reads the `kubernetes.io/tls` Secrets it watches
2. Parses the `tls.crt` field (PEM-encoded X.509 certificate)
3. Checks `NotAfter` against the current time and reports expired certificates, and the ones that end within `certExpiryDays` when nothing renews them

## Settings

One setting controls near-expiry reporting:

| Parameter | What it does |
|:---|:---|
| `certExpiryDays` <span className="kw-pro">Pro</span> | How many days before its end a certificate that nothing renews is reported (default: 14). `0` turns it off |

A certificate that is about to end is a low finding that rides in the daily
summary and states the end date and what renews it. kwatch reports it only
when nothing renews it: the certificate is not managed by cert-manager, or its
cert-manager Certificate is missing, not Ready or has been renewing for over an
hour, and a pod or Ingress uses it. Expired and invalid certificates alert as
before. The earlier `tlsMonitor.*` keys no longer exist. Use `silences` for a certificate you intentionally leave expired.

## Required RBAC

Certificate detection needs read access to `secrets`. The installer and the Helm chart grant it by default; `watch.secrets: false` removes it. See [Kubernetes permissions](/general-configuration#-kubernetes-permissions-and-graceful-degradation).

## Multiple certificates in one Secret

If a Secret contains multiple certificates (e.g. both RSA and ECDSA), kwatch
checks all of them and alerts on the earliest expiry date.

## Related

- [Kubernetes failure coverage](/kubernetes-coverage): every detector and its edition
- [General configuration](/general-configuration) and the [generated configuration reference](/reference/generated/configuration)
- [Community vs Pro](/editions)
- [Troubleshoot missing or delayed alerts](/operations/troubleshooting)
