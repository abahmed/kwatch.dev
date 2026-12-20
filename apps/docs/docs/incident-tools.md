---
sidebar_position: 7
title: "Pagers and tickets: PagerDuty, Opsgenie, incident.io, Jira, ServiceNow"
sidebar_label: Pagers and tickets
description: kwatch sends the cause, the evidence and the next steps to PagerDuty, Opsgenie, incident.io, Jira and ServiceNow, and closes the incident there when it resolves.
keywords: [kwatch PagerDuty, kwatch Opsgenie, kwatch incident.io, kwatch Jira, kwatch ServiceNow, incident auto-close]
---

# 🎫 Pagers and tickets <span className="kw-pro">Pro</span>

kwatch sends each incident to your pager or ticket tool with the cause, the
evidence and the next steps. When kwatch resolves the incident, the incident is
closed in the tool too, so nobody closes it by hand. Pagers and tickets are
part of Pro, which is free during early access.

| Tool | Opens | Closes | Set it up |
|---|---|---|---|
| PagerDuty | An event keyed by the incident | A resolve event with the same key | [PagerDuty](/channels/pagerduty), key `integrationKey` |
| Opsgenie | An alert keyed by the incident | The alert is closed, and the close is retried until it lands | [Opsgenie](/channels/opsgenie), key `apiKey` |
| incident.io | An alert keyed by the incident | The alert is marked resolved | [incident.io](/channels/provider-guides/incidentio), key `url` |
| Jira | An issue in your `projectKey` | A recovery comment, then the workflow transition named by `closeTransition` | [Jira](/channels/provider-guides/jira), keys `url`, `user`, `apiToken`, `projectKey` |
| ServiceNow | A record in `table` (default `incident`) | The state set by `resolveState` (default `6`, Resolved) with `closeCode` | [ServiceNow](/reference/generated/providers#servicenow), keys `instanceURL`, `user`, `password` |

Name your Jira close step with `closeTransition`.

To see when an incident resolves, read [Incident lifecycle](/incident-lifecycle).

For the tools kwatch reads as evidence, see [Kubernetes coverage](/kubernetes-coverage#tools).
