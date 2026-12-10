#!/usr/bin/env bash
# Scan built _site HTML for <img> src references under assets/images/.
# Allows storing original PNG/JPG/GIF assets in Git as long as they are not
# referenced directly in rendered HTML.
# Fails if any local/same-site referenced image under assets/images/:
#   1. uses any extension other than .webp (or .svg vector assets),
#   2. escapes SITE_DIR after path canonicalization,
#   3. is a .webp reference whose target file is missing or lacks a RIFF....WEBP header, or
#   4. is a .webp file exceeding its size budget (default: 300 KB for member portraits,
#      600 KB for other referenced WebP images).
# Usage: scripts/check_referenced_images.sh [SITE_DIR]   (default: _site)
set -euo pipefail

SITE_DIR="${1:-_site}"
MEMBER_MAX_BYTES="${MAX_MEMBER_WEBP_BYTES:-300000}"
GENERAL_MAX_BYTES="${MAX_GENERAL_WEBP_BYTES:-600000}"

if [[ ! "$MEMBER_MAX_BYTES" =~ ^[0-9]+$ || ! "$GENERAL_MAX_BYTES" =~ ^[0-9]+$ ]]; then
  echo "Invalid size budget override: MAX_MEMBER_WEBP_BYTES='$MEMBER_MAX_BYTES', MAX_GENERAL_WEBP_BYTES='$GENERAL_MAX_BYTES'" >&2
  exit 1
fi

if [[ ! -d "$SITE_DIR" ]]; then
  echo "Built site directory '$SITE_DIR' not found. Run jekyll build first." >&2
  exit 1
fi

SITE_DIR_REAL="$(realpath -m "$SITE_DIR")"

html_files=$(find "$SITE_DIR" -type f -name '*.html' | sort)
if [[ -z "$html_files" ]]; then
  echo "No HTML files found in $SITE_DIR; nothing to scan." >&2
  exit 0
fi

urldecode() {
  local s="${1//+/+}"
  printf '%b' "${s//%/\\x}"
}

bad_refs_file=$(mktemp)
trap "rm -f '$bad_refs_file'" EXIT

site_prefix="${SITE_DIR%/}/"

while IFS= read -r file; do
  rel_html="${file#"$site_prefix"}"
  # Collapse newlines so multiline <img> tags are scanned; isolate each <img...>
  # tag first, then extract its first src attribute (avoiding data-src).
  { tr '\n\r' '  ' < "$file" | grep -oE '<img[[:space:]][^>]*>' 2>/dev/null || true; } \
    | while IFS= read -r tag; do
      src_attr="$(printf '%s\n' "$tag" | grep -oE '[[:space:]]src=("[^"]+"|'\''[^'\'']+'\'')' | head -n 1 || true)"
      [[ -z "$src_attr" ]] && continue
      src="$(printf '%s\n' "$src_attr" | sed -E "s/^[[:space:]]+src=[\"']([^\"']+)[\"']$/\1/")"
      clean_src="${src%%[?#]*}"
      case "$clean_src" in
        *assets/images/*)
          shopt -s nocasematch
          # Skip third-party absolute or protocol-relative URLs before checking extensions.
          if [[ "$clean_src" =~ ^(https?:)?// && ! "$clean_src" =~ ^(https?:)?//(secquoia\.github\.io|localhost|127\.0\.0\.1)(:[0-9]+)?/ ]]; then
            shopt -u nocasematch
            continue
          fi
          if [[ "$clean_src" =~ \.svg$ ]]; then
            shopt -u nocasematch
            continue
          elif [[ "$clean_src" =~ \.webp$ ]]; then
            raw_rel="assets/images/${clean_src#*assets/images/}"
            decoded_rel="$(urldecode "$raw_rel")"
            asset_path="$(realpath -m "${SITE_DIR_REAL}/${decoded_rel}")"
            if [[ "$asset_path" != "${SITE_DIR_REAL}/"* ]]; then
              echo "path escapes site root: $src (in $rel_html)" >> "$bad_refs_file"
              shopt -u nocasematch
              continue
            fi
            canon_rel="${asset_path#"${SITE_DIR_REAL}/"}"
            if [[ ! -f "$asset_path" ]]; then
              echo "missing referenced WebP: $canon_rel (in $rel_html)" >> "$bad_refs_file"
            else
              # Verify 12-byte RIFF....WEBP container header (52494646........57454250).
              magic="$(LC_ALL=C head -c 12 "$asset_path" | od -An -tx1 | tr -d ' \n')"
              if [[ ${#magic} -lt 24 || "${magic:0:8}" != "52494646" || "${magic:16:8}" != "57454250" ]]; then
                echo "invalid WebP header (magic=${magic:-empty}): $canon_rel (in $rel_html)" >> "$bad_refs_file"
              fi
              size_bytes="$(wc -c < "$asset_path" | tr -d '[:space:]')"
              if [[ "$canon_rel" == assets/images/members/* ]]; then
                max_bytes="$MEMBER_MAX_BYTES"
                budget_label="member portrait"
              else
                max_bytes="$GENERAL_MAX_BYTES"
                budget_label="general WebP"
              fi
              if (( size_bytes > max_bytes )); then
                echo "oversized ${budget_label} (${size_bytes} bytes > ${max_bytes} bytes): $canon_rel (in $rel_html)" >> "$bad_refs_file"
              fi
            fi
          else
            echo "non-WebP extension: $src (in $rel_html)" >> "$bad_refs_file"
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
