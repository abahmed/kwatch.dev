---
sidebar_position: 13
title: "MCP: let your AI tools read kwatch incidents"
sidebar_label: MCP
description: kwatch Pro serves a read-only MCP endpoint on the dashboard listener, so Claude Code, Cursor and other clients can read incidents and status.
keywords: [kwatch MCP, Model Context Protocol, Claude Code, Cursor, list_incidents]
---

# 🤝 MCP <span className="kw-pro">Pro</span>

kwatch serves a read-only [Model Context Protocol](https://modelcontextprotocol.io)
endpoint, so tools such as Claude Code and Cursor can read your incidents.
It is part of Pro, which is free during early access.

- Streamable HTTP at `/mcp` on the dashboard listener, so turn the
  [dashboard](/dashboard-setup) on first.
- The same bearer token as the [Dashboard API](/dashboard-api#authenticate).
- Read-only. There is no tool that changes anything.

## Tools

| Tool | Returns |
|---|---|
| `list_incidents` | Incidents, newest first. Filter by `namespace`, `workload`, `state` (`active` or `resolved`), `since` and `limit` (up to 25) |
| `get_incident` | One incident: cause, evidence, changes, history and recurrence |
| `cluster_status` | What kwatch watches, when it last scanned and how its channels are doing |

## Connect a client

Use your dashboard URL (reach it with a port-forward or your ingress) and export
the token:

```bash
export KWATCH_TOKEN=$(kubectl -n kwatch get secret kwatch-dashboard -o jsonpath='{.data.token}' | base64 -d)
```

Claude Code:

```bash
claude mcp add --transport http kwatch https://kwatch.example.com/mcp \
  --header "Authorization: Bearer ${KWATCH_TOKEN}"
```

Cursor, in `.cursor/mcp.json`:

```json
{
  "mcpServers": {
    "kwatch": {
      "url": "https://kwatch.example.com/mcp",
      "headers": { "Authorization": "Bearer ${env:KWATCH_TOKEN}" }
    }
  }
}
```

Keep the token to yourself: it reads everything the dashboard shows.
