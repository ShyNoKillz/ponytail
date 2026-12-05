#!/usr/bin/env bash
# Give ChatGPT and Codex an OpenAI marketplace that installs this fork, not upstream.
# If upstream ships its own OpenAI files they are kept; only a source URL pointing at upstream is redirected here.
# Otherwise both files are rebuilt from upstream's Claude manifests on every sync, so they never go stale.
set -euo pipefail
upstream="$1"
fork="${GITHUB_REPOSITORY:?}"
market=.agents/plugins/marketplace.json
category="Developer Tools"

if [ ! -f .codex-plugin/plugin.json ]; then
  mkdir -p .codex-plugin
  jq --arg category "$category" '
    {name, version, description, author, homepage, repository, license, keywords, skills}
    | with_entries(select(.value != null))
    | .interface = {displayName: .name, shortDescription: .description, developerName: .author.name, category: $category}
  ' .claude-plugin/plugin.json > .codex-plugin/plugin.json
fi

if [ -f "$market" ]; then
  jq --arg from "https://github.com/$upstream" --arg to "https://github.com/$fork.git" '
    (.plugins[].source | select(type == "object" and .source == "url"
      and ((.url | ascii_downcase | rtrimstr(".git")) == ($from | ascii_downcase))) | .url) = $to
  ' "$market" > "$market.tmp" && mv "$market.tmp" "$market"
else
  mkdir -p .agents/plugins
  jq --arg url "https://github.com/$fork.git" --arg category "$category" '{
    name,
    interface: {displayName: .name},
    plugins: [.plugins[] | {
      name,
      source: {source: "url", url: $url, ref: "main"},
      policy: {installation: "AVAILABLE", authentication: "ON_INSTALL"},
      category: $category
    }]
  }' .claude-plugin/marketplace.json > "$market"
fi
