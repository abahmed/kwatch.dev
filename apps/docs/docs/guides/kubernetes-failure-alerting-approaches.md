---
sidebar_position: 1
title: "Four ways to alert on Kubernetes failures"
sidebar_label: "Four ways to alert"
description: Raw event forwarders, metric alert rules, AI assistants and evidence-based root cause. What each approach is good at, the question it answers, and how to combine them.
keywords: [kubernetes alerting, root cause, kubernetes events, metric alerts, failure alerts, kwatch]
howto: {"name": "Choose how to alert on Kubernetes failures", "step": [{"@type": "HowToStep", "name": "Decide what the alert must answer", "text": "What broke, why, who changed it and what to do."}, {"@type": "HowToStep", "name": "Match the approach", "text": "Use metric rules for known failure modes and SLOs, and evidence-based root cause for the cause behind a failure."}, {"@type": "HowToStep", "name": "Install kwatch", "text": "Run the kwatch.sh installer to get one message with the cause and the next step."}]}
faq: [["What should a Kubernetes failure alert answer?", "What broke, why, who changed it and what to do next."], ["Can I combine alerting approaches?", "Yes. Keep metric rules for your SLOs and let kwatch explain the cause behind the page."]]
---

# 🧭 Four ways to alert on Kubernetes failures

A good failure alert answers four things: **what broke**, **why**, **who changed it**, and **what to do**. Each approach below answers some of them well. If a term is new, the [glossary](glossary.md) explains it.

## 📨 1. Raw event forwarders

They send Kubernetes events to a channel as they happen.

- **Good for:** raw visibility, and setup in minutes.
- **Question answered:** "What did Kubernetes just say?"

## 📈 2. Metric alert rules

Thresholds on CPU, memory, restarts and error rates.

- **Good for:** known failure modes and service level objectives.
- **Question answered:** "Did a number cross a line?"

## 💬 3. AI assistants

You ask a model about your cluster.

- **Good for:** exploring and explaining on demand.
- **Question answered:** "Help me understand this."

## 🔍 4. Evidence-based root cause

This approach follows events, changes and dependencies from the symptom to the cause, and shows the proof. kwatch works this way: it runs inside your cluster, traces a failure upstream and sends one message.

- **Good for:** one clear message per failure, with the cause and the next step.
- **Question answered:** "What started it, and what do I do?"

A kwatch alert for a container that keeps restarting reads like this:

```text
checkout-api keeps restarting because it runs out of memory.
Its memory limit is lower than what it uses at startup.
Proof: the limit was changed by the deploy pipeline 4 minutes ago; every restart ends OOMKilled.
Next step: kubectl set resources deployment/checkout-api -n prod --limits=memory=512Mi
```

The evidence trail is the proof line: the change, the time and the repeated result. See [how accuracy is measured](accuracy.mdx).

## 📊 Comparison

| Approach | What you get | Setup effort | What you still do by hand | Best fit |
| --- | --- | --- | --- | --- |
| Raw event forwarders | Every event, as it happens | Minutes | Read the events and find the cause | Teams that want full visibility |
| Metric alert rules | Alerts when a number crosses a line | Rules per service | Choose thresholds and trace the cause | Known failure modes and SLOs |
| AI assistants | Answers on demand | Connect to your cluster | Ask, then check and act | Exploring and learning |
| Evidence-based root cause | One message with the cause, the proof and the next step | One installer run | Run the suggested command | Finding what started a failure |

## 🤝 Combining them

They work well together. Keep metric rules for your SLOs, and let kwatch explain the cause behind the page.

## 🚀 How to try kwatch

kwatch is source available under ELv2 and installs with the kwatch.sh installer:

```bash
bash <(curl -fsSL https://kwatch.dev/kwatch.sh)
```

Read [what the installer does](kwatch-sh.md), see [the accuracy figures](accuracy.mdx), or follow the [installation guide](installation.md). Prefer Helm? The installation guide has a short pointer.
