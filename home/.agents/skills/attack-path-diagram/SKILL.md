---
name: attack-path-diagram
description: Explain Wiz issues (toxic combinations, exposed vulnerabilities, any "what could an attacker do with this" finding) as Graham Helton-style attack path diagrams, generated from markdown specs into SVG/PNG plus HTML explainer pages with fix views. Use when asked to explain, triage or visualise Wiz issues or attack paths.
---

# Attack path diagrams from Wiz issues

The tooling lives in `/Users/tin.nguyen/codes/sm/docs/attack-paths/`:

- `RULES.md`: the diagram rules. Read it before writing any spec.
- `apd.py`: `build <dir>`, `check <spec.md>`, `png <dir>`.
- `wc-id-3892/`: a complete worked example (index.md, specs/, out/, drafts/). Copy its spec format.

## Workflow

1. **Pull the issues** through Executor's `wiz` app: `list_issues` (filter by `source_rule_id`,
   severity, status), `get_issue`, `get_green_agent_analysis`. Keep full issue UUIDs for links.
2. **Group by entry point.** Resolve hostnames (`dig +short`) and check
   `cloudflare-manage-records` (`cafe.libsonnet`, `zones/`). Many Wiz issues are one door.
3. **Trace each pivot in GitOps** (`workloads`, `infra-workloads`, chart sources). Read Secret and
   key names only, never values. Typical questions:
   - Which ServiceAccount runs at the entry point, and what can its RBAC read? Check chart
     defaults at the pinned chart version.
   - Which credentials sit in Kubernetes Secrets (operator defaults like ECK and ARC), and which
     come from Vault via banker (`VAULT_ENVIRONMENTS`, per-ServiceAccount roles)?
   - Do NetworkPolicies allow or block the next hop? Draw blocked steps; they explain risk as well
     as open ones.
4. **Write one spec per path** in `<dir>/specs/NN-name.md`, plus `00-overview.md` (type: map) and
   `<dir>/index.md`. Nodes are what the attacker holds; edges are pivot verbs. Every step needs a
   status (confirmed/config/inferred/unverified/blocked), evidence and a source. Don't invent
   facts; write gaps down.
5. **Build and look:** `python3 apd.py build <dir> && python3 apd.py png <dir>`. Open every PNG
   with `view_image` and review it against the checklist in RULES.md §6. Fix layout by changing
   grid cells (`@col,row`) or `[route=hv|vh|hvh|vhv label=left|right|above|below]`, not by editing
   SVG. Each changed render becomes a new draft under `drafts/`.
6. **Report** the bottom line per path: what Wiz says, what the evidence adds, the earliest
   cheapest fix, and what stays unverified.

## Rules of engagement

- Never run kubectl (workspace rule). Cluster facts come from GitOps, chart defaults and Wiz, so
  label them `config` or `inferred`, not `confirmed`.
- Every potential path's org boundary says "potential path, not observed".
- No git pushes or PRs outside `security-*` repos.
