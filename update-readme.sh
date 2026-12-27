#!/bin/bash
set -eo pipefail

# =============================================================================
# Configuration - Edit these to add/remove sources
# =============================================================================

# Projects whose latest release is listed, as "repo|name to show"
RELEASES_FROM=(
  "taskdn|Taskdn"
  "astro-editor|Astro Editor"
  "obsidian-taskdn|Obsidian Taskdn"
  "roberts-radio|RadioBar"
)

# Repos whose star count appears between <!-- stars:repo --> and <!-- /stars --> markers
STARS_FROM=(
  "astro-editor"
  "tauri-template"
)

ARTICLES_FEED="https://danny.is/rss/articles.xml"
NOTES_FEED="https://danny.is/rss/notes.xml"

ITEMS_PER_COLUMN=5

# =============================================================================
# Functions
# =============================================================================

fetch_rss_items() {
  local feed_url="$1"
  local count="$2"
  local xml
  xml=$(curl -sfL --retry 3 --max-time 30 "$feed_url") || { echo "Failed to fetch $feed_url" >&2; return 1; }
  echo "$xml" | xmllint --xpath "//item[1]/title/text()" - >/dev/null || { echo "No items in $feed_url" >&2; return 1; }

  for i in $(seq 1 "$count"); do
    local title=$(echo "$xml" | xmllint --xpath "//item[$i]/title/text()" - 2>/dev/null) || break
    local link=$(echo "$xml" | xmllint --xpath "//item[$i]/link/text()" - 2>/dev/null)
    local pubdate=$(echo "$xml" | xmllint --xpath "//item[$i]/pubDate/text()" - 2>/dev/null)

    [ -z "$title" ] && break

    # Format date as "Mon DD"
    local formatted_date=""
    if [ -n "$pubdate" ]; then
      formatted_date=$(jq -rn --arg d "$pubdate" '$d | strptime("%a, %d %b %Y %H:%M:%S GMT") | strftime("%b %d")')
    fi

    echo "- [${title}](${link})$([ -n "$formatted_date" ] && echo " <small>($formatted_date)</small>")"
  done
}

# Lists the latest release of each project, newest first
fetch_releases() {
  local entry repo name

  for entry in "${RELEASES_FROM[@]}"; do
    repo="${entry%%|*}"
    name="${entry#*|}"
    gh release list --repo "dannysmith/$repo" --limit 1 --exclude-pre-releases --exclude-drafts --json tagName,publishedAt | \
      jq -r --arg repo "$repo" --arg name "$name" '.[] |
        "\(.publishedAt)\t- [\($name) \(.tagName)](https://github.com/dannysmith/\($repo)/releases/tag/\(.tagName)) <small>(\(.publishedAt | fromdate | strftime("%b %d")))</small>"' || return 1
  done | sort -r | cut -f2-
}

# Puts a repo's current star count between its markers
update_stars() {
  local file="$1"
  local repo="$2"
  local count="$3"
  local temp_file=$(mktemp)

  sed "s|<!-- stars:$repo -->[^<]*<!-- /stars -->|<!-- stars:$repo -->$count<!-- /stars -->|" "$file" > "$temp_file"
  mv "$temp_file" "$file"
}

replace_section() {
  local file="$1"
  local marker="$2"
  local content="$3"
  local temp_file=$(mktemp)
  local content_file=$(mktemp)

  # Write content to temp file to avoid awk variable escaping issues
  echo "$content" > "$content_file"

  awk -v marker="$marker" -v cfile="$content_file" '
    BEGIN { in_section = 0 }
    $0 ~ "<!-- " marker " starts -->" {
      print
      while ((getline line < cfile) > 0) print line
      close(cfile)
      in_section = 1
      next
    }
    $0 ~ "<!-- " marker " ends -->" {
      in_section = 0
    }
    !in_section { print }
  ' "$file" > "$temp_file"

  mv "$temp_file" "$file"
  rm -f "$content_file"
}

# =============================================================================
# Main
# =============================================================================

echo "Fetching releases..."
RELEASES=$(fetch_releases)

echo "Fetching articles..."
ARTICLES=$(fetch_rss_items "$ARTICLES_FEED" "$ITEMS_PER_COLUMN")

echo "Fetching notes..."
NOTES=$(fetch_rss_items "$NOTES_FEED" "$ITEMS_PER_COLUMN")

echo "Fetching star counts..."
STARS=()
for repo in "${STARS_FROM[@]}"; do
  STARS+=("$(gh repo view "dannysmith/$repo" --json stargazerCount --jq .stargazerCount)")
done

echo "Updating README.md..."

# Replace each section
replace_section "README.md" "releases" "$RELEASES"
replace_section "README.md" "articles" "$ARTICLES"
replace_section "README.md" "notes" "$NOTES"

for i in "${!STARS_FROM[@]}"; do
  update_stars "README.md" "${STARS_FROM[$i]}" "${STARS[$i]}"
done

echo "Done!"
