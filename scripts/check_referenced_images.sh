#!/usr/bin/env bash
# Scan built _site HTML for <img> src references under assets/images/.
# Allows storing original PNG/JPG/GIF assets in Git as long as they are not
# referenced directly in rendered HTML.
# Fails if any referenced image under assets/images/:
#   1. uses a non-WebP raster extension (.png/.jpg/.jpeg/.gif),
#   2. is a .webp reference whose target file is missing or lacks a RIFF....WEBP header, or
#   3. is a .webp file exceeding its size budget (default: 300 KB for member portraits,
#      600 KB for other referenced WebP images).
# Usage: scripts/check_referenced_images.sh [SITE_DIR]   (default: _site)
set -euo pipefail

SITE_DIR="${1:-_site}"
MEMBER_MAX_BYTES="${MAX_MEMBER_WEBP_BYTES:-300000}"
GENERAL_MAX_BYTES="${MAX_GENERAL_WEBP_BYTES:-600000}"

if [[ ! -d "$SITE_DIR" ]]; then
  echo "Built site directory '$SITE_DIR' not found. Run jekyll build first." >&2
  exit 1
fi

html_files=$(find "$SITE_DIR" -type f -name '*.html' | sort)
if [[ -z "$html_files" ]]; then
  echo "No HTML files found in $SITE_DIR; nothing to scan." >&2
  exit 0
fi

bad_refs_file=$(mktemp)
trap "rm -f '$bad_refs_file'" EXIT

site_prefix="${SITE_DIR%/}/"

while IFS= read -r file; do
  rel_html="${file#"$site_prefix"}"
  # Extract double- or single-quoted src attributes from <img> tags (avoiding data-src).
  { grep -oE '<img[^>]*[[:space:]]src=("[^"]+"|'\''[^'\'']+'\'')' "$file" 2>/dev/null || true; } \
    | sed -E "s/.*[[:space:]]src=[\"']([^\"']+)[\"']/\1/" \
    | while IFS= read -r src; do
      clean_src="${src%%[?#]*}"
      case "$clean_src" in
        *assets/images/*)
          shopt -s nocasematch
          if [[ "$clean_src" =~ \.(png|jpg|jpeg|gif)$ ]]; then
            echo "non-WebP extension: $src (in $rel_html)" >> "$bad_refs_file"
          elif [[ "$clean_src" =~ \.webp$ ]]; then
            # Skip third-party hosts; validate local and same-site references on disk.
            if [[ "$clean_src" =~ ^https?:// && ! "$clean_src" =~ ^https?://(secquoia\.github\.io|localhost|127\.0\.0\.1)(:[0-9]+)?/ ]]; then
              shopt -u nocasematch
              continue
            fi
            rel_asset="assets/images/${clean_src#*assets/images/}"
            asset_path="${SITE_DIR%/}/${rel_asset}"
            if [[ ! -f "$asset_path" ]]; then
              echo "missing referenced WebP: $rel_asset (in $rel_html)" >> "$bad_refs_file"
            else
              # Verify 12-byte RIFF....WEBP container header (52494646........57454250).
              magic="$(LC_ALL=C head -c 12 "$asset_path" | od -An -tx1 | tr -d ' \n')"
              if [[ ${#magic} -lt 24 || "${magic:0:8}" != "52494646" || "${magic:16:8}" != "57454250" ]]; then
                echo "invalid WebP header (magic=${magic:-empty}): $rel_asset (in $rel_html)" >> "$bad_refs_file"
              fi
              size_bytes="$(wc -c < "$asset_path" | tr -d '[:space:]')"
              if [[ "$rel_asset" == assets/images/members/* ]]; then
                max_bytes="$MEMBER_MAX_BYTES"
                budget_label="member portrait"
              else
                max_bytes="$GENERAL_MAX_BYTES"
                budget_label="general WebP"
              fi
              if (( size_bytes > max_bytes )); then
                echo "oversized ${budget_label} (${size_bytes} bytes > ${max_bytes} bytes): $rel_asset (in $rel_html)" >> "$bad_refs_file"
              fi
            fi
          fi
          shopt -u nocasematch
          ;;
      esac
    done
done <<< "$html_files"

if [[ -s "$bad_refs_file" ]]; then
  echo "❌ Referenced-image WebP/size guard failed:" >&2
  sort -u "$bad_refs_file" | sed 's/^/  - /' >&2
  echo "Convert images to genuine RIFF/WEBP within the size budget and update HTML/Markdown references." >&2
  exit 1
fi

echo "✅ All referenced images are valid WebP assets within size budgets (or are outside assets/images)."
