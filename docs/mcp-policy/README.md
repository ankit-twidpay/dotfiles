# Agent MCP Setup and Access Policy

This document describes the intended MCP setup for Kiro and Codex so local LLM agents can use workplace tools without getting broader access than intended.

No secrets belong in this repository. Keep OAuth refresh tokens, API keys, AWS credentials, Slack bot tokens, Elasticsearch keys, and VPN credentials in SSO, macOS Keychain, Bitwarden, AWS SSO, or local ignored files.

## Goals

- Google Docs and Sheets: read anything the user can access, write only to files owned by the user.
- Google Mail: read only.
- Jira: read all Jira content the user can access, write only to issues assigned to the user.
- Slack: read only.
- AWS: read only for beta.
- Elasticsearch: read only for beta and production.
- VPN: check connection state, disconnect conflicting VPNs when approved, connect the intended Tunnelblick profile.

## Client Layout

Use the same logical MCP servers from both Kiro and Codex:

- `google_workspace_guarded`
- `atlassian_rovo`
- `slack_readonly`
- `aws_beta_readonly`
- `elastic_beta_readonly`
- `elastic_prod_readonly`
- `vpn_tunnelblick`

Prefer guarded wrapper servers for Google Workspace, Jira, and VPN because the requested policy is more specific than normal OAuth scopes. Vendor scopes can limit broad read/write classes, but they usually cannot express rules like "write only when I own the document" or "write only when I am the Jira assignee".

The current live Atlassian entry is named `atlassian_rovo` because it points directly at Atlassian's Rovo MCP endpoint. Do not rename it to `atlassian_guarded` until a local wrapper enforces the assignee-only write policy.

## Kiro MCP Config

Kiro commonly reads MCP configuration from `~/.kiro/settings/mcp.json`. Keep the real file local unless all values are non-secret and safe to publish.

Example shape:

```json
{
  "mcpServers": {
    "google_workspace_guarded": {
      "command": "uvx",
      "args": ["personal-google-workspace-mcp"],
      "env": {
        "GOOGLE_WORKSPACE_POLICY": "read-accessible-write-owned"
      }
    },
    "atlassian_rovo": {
      "command": "npx",
      "args": [
        "-y",
        "mcp-remote@latest",
        "https://mcp.atlassian.com/v1/mcp/authv2"
      ]
    },
    "slack_readonly": {
      "command": "npx",
      "args": ["-y", "@zencoderai/slack-mcp-server"],
      "env": {
        "SLACK_TEAM_ID": "from-local-env",
        "SLACK_BOT_TOKEN": "from-local-env"
      }
    },
    "aws_beta_readonly": {
      "command": "uvx",
      "args": ["awslabs.aws-api-mcp-server@latest"],
      "env": {
        "AWS_PROFILE": "beta-readonly"
      }
    },
    "elastic_beta_readonly": {
      "command": "npx",
      "args": ["-y", "@elastic/mcp-server-elasticsearch"],
      "env": {
        "ES_URL": "from-local-env",
        "ES_API_KEY": "from-local-env"
      }
    },
    "elastic_prod_readonly": {
      "command": "npx",
      "args": ["-y", "@elastic/mcp-server-elasticsearch"],
      "env": {
        "ES_URL": "from-local-env",
        "ES_API_KEY": "from-local-env"
      }
    },
    "vpn_tunnelblick": {
      "command": "uvx",
      "args": ["personal-tunnelblick-mcp"],
      "env": {
        "TUNNELBLICK_TARGET_PROFILE": "beta"
      }
    }
  }
}
```

## Codex MCP Config

Codex reads MCP configuration from `~/.codex/config.toml`. Keep the real file local unless all values are non-secret and safe to publish.

Example shape:

```toml
[mcp_servers.google_workspace_guarded]
command = "uvx"
args = ["personal-google-workspace-mcp"]
env = { GOOGLE_WORKSPACE_POLICY = "read-accessible-write-owned" }

[mcp_servers.atlassian_rovo]
command = "npx"
args = ["-y", "mcp-remote@latest", "https://mcp.atlassian.com/v1/mcp/authv2"]

[mcp_servers.slack_readonly]
command = "npx"
args = ["-y", "@zencoderai/slack-mcp-server"]
env = { SLACK_TEAM_ID = "from-local-env", SLACK_BOT_TOKEN = "from-local-env" }

[mcp_servers.aws_beta_readonly]
command = "uvx"
args = ["awslabs.aws-api-mcp-server@latest"]
env = { AWS_PROFILE = "beta-readonly" }

[mcp_servers.elastic_beta_readonly]
command = "npx"
args = ["-y", "@elastic/mcp-server-elasticsearch"]
env = { ES_URL = "from-local-env", ES_API_KEY = "from-local-env" }

[mcp_servers.elastic_prod_readonly]
command = "npx"
args = ["-y", "@elastic/mcp-server-elasticsearch"]
env = { ES_URL = "from-local-env", ES_API_KEY = "from-local-env" }

[mcp_servers.vpn_tunnelblick]
command = "uvx"
args = ["personal-tunnelblick-mcp"]
env = { TUNNELBLICK_TARGET_PROFILE = "beta" }
```

After adding or changing Codex MCP config:

```sh
codex mcp list
codex mcp login atlassian_rovo
```

Restart Codex, then use `/mcp` in the TUI to confirm the active servers.

## Access Policy

| System | Read Policy | Write Policy | Enforcement |
| --- | --- | --- | --- |
| Google Docs | Files the user can access | Only files owned by the user | Guarded MCP wrapper checks Drive owner before write |
| Google Sheets | Sheets the user can access | Only sheets owned by the user | Guarded MCP wrapper checks Drive owner before write |
| Gmail | Messages the user can access | No writes | OAuth scopes and no write tools exposed |
| Jira | Issues the user can access | Only issues assigned to the user | Guarded MCP wrapper checks assignee before mutation |
| Slack | Channels and messages available to the Slack app | No writes | Slack app scopes exclude write scopes |
| AWS beta | Resources permitted by beta read-only role | No writes | AWS SSO or IAM read-only role |
| Elasticsearch beta | Search and metadata on approved beta indices | No writes | Read-only Elasticsearch API key |
| Elasticsearch prod | Search and metadata on approved production indices | No writes | Separate read-only Elasticsearch API key |
| VPN | Current VPN state and known Tunnelblick profiles | Connect target profile after approval | Local wrapper validates profile and handles conflicts |

## Google Workspace

Use OAuth with the narrowest scopes possible:

- Drive metadata and file read scopes for discovery.
- Docs and Sheets read scopes for content access.
- Docs and Sheets write scopes only inside the guarded wrapper.
- Gmail read-only scope only.

The Google wrapper must enforce this write flow:

1. Resolve file ID from user input.
2. Fetch Drive metadata.
3. Verify the authenticated user is the owner.
4. Reject the write if ownership cannot be proven.
5. Apply the Docs or Sheets write.
6. Return the edited file URL and summary.

Do not expose raw write tools that bypass the ownership check.

## Jira

Atlassian Rovo MCP endpoint:

```text
https://mcp.atlassian.com/v1/mcp/authv2
```

Use OAuth where possible. The MCP server acts with the user's existing Atlassian permissions, so the assignee-only write rule needs an additional policy wrapper. Until that wrapper exists, treat `atlassian_rovo` as read-only from agent policy even if the server exposes mutation tools.

The Jira wrapper must enforce this mutation flow:

1. Resolve the issue key.
2. Fetch the issue with assignee fields.
3. Resolve the authenticated user's Atlassian account ID.
4. Verify the issue assignee is the authenticated user.
5. Reject the write if the issue is unassigned or assigned to someone else.
6. Apply the mutation.
7. Return the issue URL and mutation summary.

Allowed Jira writes should be limited to comments, status transitions, field updates, and assignment-safe edits that the user explicitly requests.

## Slack

Create a Slack app with read-only scopes. Do not grant `chat:write`, `reactions:write`, workflow, admin, or user-token scopes unless the policy changes.

Recommended scope family:

- `channels:read`
- `channels:history`
- `groups:read`, only if private channel read is required and approved
- `groups:history`, only if private channel read is required and approved
- `users:read`
- `users.profile:read`

If a third-party Slack MCP server exposes write tools, do not rely on prompts alone. Either remove the write scopes from the Slack app or place a wrapper in front of the server that exposes only read tools.

## Mail

Use Gmail read-only access only. The server should expose search, fetch thread, fetch message, and list label tools. It should not expose send, draft, delete, archive, mark read, mark unread, label mutation, or mailbox mutation tools.

## AWS Beta

Use a dedicated AWS SSO permission set or IAM role for agents:

```text
beta-readonly
```

The role should be read-only and scoped to beta accounts only. Prefer a custom read-only policy over broad access if the exact services are known.

Never point agents at production AWS credentials unless a separate policy is written and approved.

## Elasticsearch

Use separate API keys:

- `elastic-beta-readonly`
- `elastic-prod-readonly`

Each key should allow only:

- `read`
- `view_index_metadata`

Restrict index patterns to the smallest useful set. Do not grant `write`, `create_index`, `manage`, `manage_security`, `monitor`, or ingest pipeline mutation privileges.

Keep beta and production as separate MCP servers so the LLM must select the environment explicitly.

## VPN and Tunnelblick

VPN control is local machine state, not just data access. Treat connect and disconnect as side-effecting actions that require explicit approval from the user.

The Tunnelblick wrapper should expose:

- `vpn_status`: read current VPN state.
- `vpn_connect_target`: connect the approved target profile.
- `vpn_disconnect_conflicting`: disconnect only configured conflicting VPN profiles.

The connect flow must be:

1. Read current network and VPN state.
2. If target Tunnelblick profile is already connected, return success.
3. If another VPN is connected, verify it is in the configured conflict allowlist.
4. Ask for approval before disconnecting any active VPN.
5. Disconnect the conflicting VPN.
6. Connect the target Tunnelblick profile.
7. Verify connectivity after connection.

Do not expose a generic shell command tool for VPN operations.

## Secret Handling

Allowed in this repository:

- Server names.
- Non-secret URLs.
- Placeholder environment variable names.
- Policy text.
- Wrapper source code that reads secrets from the environment or keychain.

Not allowed in this repository:

- OAuth refresh tokens.
- API tokens.
- Slack bot tokens.
- AWS access keys.
- Elasticsearch API keys.
- Jira API tokens.
- Google OAuth client secrets, unless they are explicitly public desktop-client credentials and accepted by policy.
- VPN credentials.

## Package Management Notes

This dotfiles repo already manages:

- Kiro CLI as a Homebrew cask in `configuration.nix`.
- Codex as a Homebrew cask in `configuration.nix`.
- AWS CLI as a Homebrew formula in `configuration.nix`.
- Docker Desktop as a Homebrew cask in `configuration.nix`.

If `node`, `npx`, `uv`, or `uvx` are required for MCP servers, add them declaratively to Nix or Homebrew before relying on the configs above. Do not install them manually outside the dotfiles model.

## Implementation Order

1. Add runtime tools declaratively if missing: Node.js for `npx`, and `uv` for `uvx`.
2. Configure Atlassian Rovo MCP and complete OAuth.
3. Create read-only Slack app and connect the Slack MCP server.
4. Create AWS beta read-only SSO or IAM role and connect AWS MCP.
5. Create Elasticsearch read-only API keys and connect beta and production MCP servers separately.
6. Build guarded Google Workspace wrapper.
7. Build guarded Jira wrapper if Atlassian's raw tools cannot enforce assignee-only writes.
8. Build guarded Tunnelblick wrapper.
9. Verify Kiro and Codex list the same logical servers.

## Validation Checklist

- Kiro can list configured MCP servers.
- Codex `codex mcp list` shows the configured MCP servers.
- Codex `/mcp` shows expected active tools.
- Google write attempt on a non-owned file is rejected.
- Jira write attempt on an issue assigned to someone else is rejected.
- Slack has no write tools available.
- Gmail has no write tools available.
- AWS identity resolves to beta read-only only.
- Elasticsearch beta key cannot write.
- Elasticsearch production key cannot write.
- VPN status works without changing network state.
- VPN connect requires approval before disconnecting another active VPN.
