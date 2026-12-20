---
title: Notification providers for kwatch
sidebar_label: Providers
description: The alert providers kwatch can send to, and how to add one with the kwatch.sh installer.
keywords: [kwatch providers, alert providers, Kubernetes alerts, notifications]
---

# 🔌 Notification providers

kwatch sends each incident to the place your team already looks: chat, paging, tickets, email or a webhook. Community sends to one provider. <span className="badge badge--primary">PRO</span> sends to every provider you add.

## Add a provider

1. Run the installer: `curl -fsSL https://kwatch.sh | bash`.
2. Choose **Edit notification providers**.
3. Pick a provider and answer the prompts. The installer stores webhook URLs, tokens and keys in a Kubernetes Secret.
4. Choose **Send test alert** to check delivery.

The installer works out the right fields for each provider, so you never edit credentials by hand. If alerts do not arrive and your cluster restricts outbound traffic, see [Network policy and egress](/network-policy).

## Choose a provider

Each guide covers what the provider needs and what a message looks like. The [full provider reference](/channels/providers) lists every field.

- [Alerta alerts](/channels/provider-guides/alerta)
- [ClickUp alerts](/channels/provider-guides/clickup)
- [Datadog alerts](/channels/provider-guides/datadog)
- [Dingtalk alerts](/channels/provider-guides/dingtalk)
- [Discord alerts](/channels/provider-guides/discord)
- [Email alerts](/channels/provider-guides/email)
- [Feishu alerts](/channels/provider-guides/feishu)
- [Flock alerts](/channels/provider-guides/flock)
- [Gitea alerts](/channels/provider-guides/gitea)
- [GitHub alerts](/channels/provider-guides/github)
- [GitLab alerts](/channels/provider-guides/gitlab)
- [GoAlert alerts](/channels/provider-guides/goalert)
- [Google Chat alerts](/channels/provider-guides/googlechat)
- [Gotify alerts](/channels/provider-guides/gotify)
- [Home Assistant alerts](/channels/provider-guides/homeassistant)
- [IFTTT alerts](/channels/provider-guides/ifttt)
- [iLert alerts](/channels/provider-guides/ilert)
- [Incident.io alerts](/channels/provider-guides/incidentio)
- [Jira alerts](/channels/provider-guides/jira)
- [LINE alerts](/channels/provider-guides/line)
- [Mailgun alerts](/channels/provider-guides/mailgun)
- [Matrix alerts](/channels/provider-guides/matrix)
- [Mattermost alerts](/channels/provider-guides/mattermost)
- [MessageBird alerts](/channels/provider-guides/messagebird)
- [n8n alerts](/channels/provider-guides/n8n)
- [New Relic alerts](/channels/provider-guides/newrelic)
- [ntfy alerts](/channels/provider-guides/ntfy)
- [Opsgenie alerts](/channels/provider-guides/opsgenie)
- [PagerDuty alerts](/channels/provider-guides/pagerduty)
- [Plivo alerts](/channels/provider-guides/plivo)
- [Pushbullet alerts](/channels/provider-guides/pushbullet)
- [Pushover alerts](/channels/provider-guides/pushover)
- [Resend alerts](/channels/provider-guides/resend)
- [Rocket.Chat alerts](/channels/provider-guides/rocketchat)
- [SendGrid alerts](/channels/provider-guides/sendgrid)
- [SensiGo alerts](/channels/provider-guides/sensugo)
- [SES alerts](/channels/provider-guides/ses)
- [Signal alerts](/channels/provider-guides/signal)
- [SIGNL4 alerts](/channels/provider-guides/signl4)
- [Slack alerts](/channels/provider-guides/slack)
- [SNS alerts](/channels/provider-guides/sns)
- [Splunk alerts](/channels/provider-guides/splunk)
- [Splunk On-Call alerts](/channels/provider-guides/splunkoncall)
- [Squadcast alerts](/channels/provider-guides/squadcast)
- [Teams alerts](/channels/provider-guides/teams)
- [Teams Workflow alerts](/channels/provider-guides/teamsworkflow)
- [Telegram alerts](/channels/provider-guides/telegram)
- [Threema alerts](/channels/provider-guides/threema)
- [Twilio alerts](/channels/provider-guides/twilio)
- [Vonage alerts](/channels/provider-guides/vonage)
- [Webex alerts](/channels/provider-guides/webex)
- [Generic Webhook alerts](/channels/provider-guides/webhook)
- [WeCom alerts](/channels/provider-guides/wecom)
- [Zapier alerts](/channels/provider-guides/zapier)
- [Zenduty alerts](/channels/provider-guides/zenduty)
- [Zulip alerts](/channels/provider-guides/zulip)
