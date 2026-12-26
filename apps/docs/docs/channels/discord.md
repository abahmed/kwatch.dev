---
sidebar_position: 3
title: Send Kubernetes alerts to Discord with kwatch
sidebar_label: Discord
description: Receive clear Kubernetes incident alerts in Discord — configure webhook integration and channel routing for kwatch
keywords: [kwatch, discord, kubernetes incident alerts, pod monitoring, k8s notifications, devops]
pagination_next: null
pagination_prev: null
---

# 💬 Discord

Use the [interactive kwatch manager](/installation) to configure Discord
alerts. It stores credentials in Kubernetes Secrets and verifies the
installation. The configuration fragments below explain provider settings;
they are not separate installation steps.

| Parameter | Description | Required |
|:----------|:------------|:---------|
| `alert.discord.webhook` | 🔗 Discord webhook URL | Yes |

## Configuration example

```yaml
alert:
  discord:
    webhook: "${file:/config/discord-webhook}"
```

## One message per incident <span className="kw-pro">Pro</span> {#one-message}

Updates and the resolve edit the incident's message, silently. An incident that
becomes urgent, or fails again after its resolve, is a new message.

## Routing <span className="kw-pro">Pro</span>

```yaml
alert:
  discord:
    webhook: "${file:/config/discord-webhook}"
    routes:
      - namespaces: ["production"]
        severities: ["high", "critical"]
      - reasons: ["OOMKilled"]
```

## Retry

```yaml
alert:
  discord:
    webhook: "${file:/config/discord-webhook}"
    retry:
      maxAttempts: 5
      delay: 5s
```

## Fallback

```yaml
alert:
  discord:
    webhook: "${file:/config/discord-webhook}"
    fallback: <another_provider>
```

## Compact mode

```yaml
alert:
  discord:
    webhook: "${file:/config/discord-webhook}"
    compact: true
```

## Screenshot

<p align="center">
    <img src="./../../img/discord.png" max-height="700px" alt="Discord notification screenshot" />
</p>

## Related

- [Discord provider settings](/channels/provider-guides/discord) for every field
- [All alert providers](/channels/providers) and [troubleshoot missing alerts](/operations/troubleshooting)
