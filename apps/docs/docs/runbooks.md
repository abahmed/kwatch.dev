---
sidebar_position: 9
title: "Runbooks: a link to your own runbook on every cause"
sidebar_label: Runbooks
description: Map a failure reason to your own runbook URL and kwatch adds it to the next steps of every matching incident.
keywords: [kwatch runbooks, runbook link, policy.runbooks, Kubernetes alerts runbook]
---

# 📘 Runbooks <span className="kw-pro">Pro</span>

Each cause can link to your own runbook. Map a reason to a URL and kwatch adds
the link to the next steps of every incident with that reason.

```yaml
runbooks:
  OOMKilled: https://wiki.example.com/runbooks/oom
  CrashLoopBackOff: https://wiki.example.com/runbooks/crashloop
```

Each value is an absolute `http` or `https` URL. Startup and `kwatch lint`
reject anything else.

## Where to set it

With the [installer](/kwatch-sh), choose **Edit settings** and add `runbooks`
to your configuration. With Helm, put it under `config` in your values.

Runbooks are part of Pro, which is free during early access. Community ignores
the key and lists it at startup.
