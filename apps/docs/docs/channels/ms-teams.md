---
sidebar_position: 4
title: Send Kubernetes alerts to Microsoft Teams with kwatch
sidebar_label: Microsoft Teams
description: Get clear Kubernetes incident alerts in Microsoft Teams — send kwatch alerts to a channel with a Teams Workflows webhook
keywords: [kwatch, microsoft teams, kubernetes incident alerts, k8s notifications, devops]
pagination_next: null
pagination_prev: null
---

# 💼 Microsoft Teams

Use the [interactive kwatch manager](/installation) to configure
Microsoft Teams alerts. It stores credentials in Kubernetes Secrets and
verifies the installation. The configuration fragments below explain provider
settings; they are not separate installation steps.

## Get the webhook address

1. In Teams, open **Workflows** and create a workflow from the template that
   sends webhook alerts to a channel.
2. Pick the team and the channel, save, and copy the webhook address.
3. Give it to the installer, or set it as `alert.teams.webhook`. Anyone who has
   the address can post to the channel, so keep it in a Secret.

:::note Moving from an Office 365 connector
Microsoft [retired the older connectors](https://learn.microsoft.com/en-us/microsoftteams/platform/webhooks-and-connectors/how-to/add-incoming-webhook)
(`*.webhook.office.com` addresses) in May 2026. Create a workflow as above and
replace the address.
:::

## Settings

| Parameter | Description | Required |
|:----------|:------------|:---------|
| `alert.teams.webhook` | 🔗 Webhook URL | Yes |
| `alert.teams.title` | ✏️ Custom title | No |

## Configuration example

```yaml
alert:
  teams:
    webhook: "${file:/config/teams-webhook}"
    title: "optional customized title"
```

## Routing <span className="kw-pro">Pro</span>

```yaml
alert:
  teams:
    webhook: "${file:/config/teams-webhook}"
    routes:
      - namespaces: ["production"]
        severities: ["high", "critical"]
      - reasons: ["OOMKilled"]
```

## Retry

```yaml
alert:
  teams:
    webhook: "${file:/config/teams-webhook}"
    retry:
      maxAttempts: 5
      delay: 5s
```

## Fallback

```yaml
alert:
  teams:
    webhook: "${file:/config/teams-webhook}"
    fallback: <another_provider>
```

## Compact mode

```yaml
alert:
  teams:
    webhook: "${file:/config/teams-webhook}"
    compact: true
```

## Screenshot

<p align="center">
    <img src="./../../img/teams.png" max-height="700px" alt="Microsoft Teams notification screenshot" />
</p>
