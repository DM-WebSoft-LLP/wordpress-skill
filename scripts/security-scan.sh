#!/usr/bin/env bash
# Heuristic security scan for common WordPress PHP footguns.
# Usage: bash security-scan.sh <path-to-plugin-or-theme>
# Exit code: 0 clean, 1 findings, 2 usage error. Heuristic — review, don't trust blindly.
set -uo pipefail

TARGET="${1:-}"
if [[ -z "$TARGET" || ! -e "$TARGET" ]]; then
  echo "Usage: bash security-scan.sh <path-to-plugin-or-theme>" >&2
  exit 2
fi

FINDINGS=0
# scan(label, extended-regex)
scan() {
  local label="$1" re="$2"
  local hits
  hits="$(grep -rnE --include='*.php' "$re" "$TARGET" 2>/dev/null || true)"
  if [[ -n "$hits" ]]; then
    echo ""
    echo "⚠️  $label"
    echo "$hits" | sed 's/^/   /'
    FINDINGS=$(( FINDINGS + $(printf '%s\n' "$hits" | grep -c . ) ))
  fi
}

echo "🔍 Scanning: $TARGET"

scan "Superglobal used without sanitizing (sanitize_*/absint/wp_unslash nearby?)" \
  '\$_(GET|POST|REQUEST|COOKIE)\['
scan "echo/print of a variable without esc_* (verify it's escaped)" \
  '(echo|print)[[:space:]]+\$[A-Za-z_]'
scan "Raw SQL interpolation — use \$wpdb->prepare()" \
  '\$wpdb->(query|get_(results|row|var|col))\([^)]*\$'
scan "permission_callback => __return_true (public endpoint — intended?)" \
  'permission_callback.*__return_true'
scan "Dangerous call: eval / create_function / assert" \
  '\b(eval|create_function|assert)[[:space:]]*\('
scan "Code execution via system shell" \
  '\b(system|exec|shell_exec|passthru|popen|proc_open)[[:space:]]*\('
scan "base64_decode (often used to hide payloads — confirm legit)" \
  '\bbase64_decode[[:space:]]*\('
scan "unserialize of external data (object-injection risk)" \
  '\bunserialize[[:space:]]*\('
scan "Hard-coded secret/key/password" \
  '(api_?key|secret|password|passwd|token)[[:space:]]*=[[:space:]]*["'"'"'][^"'"'"']{8,}'
# Per-file: PHP files that never mention ABSPATH (no direct-access guard).
NOGUARD=""
while IFS= read -r f; do
  base="$(basename "$f")"
  [[ "$base" == "uninstall.php" || "$base" == "index.php" ]] && continue
  if ! grep -q 'ABSPATH' "$f" 2>/dev/null; then
    NOGUARD+="   $f"$'\n'
  fi
done < <(find "$TARGET" -type f -name '*.php' 2>/dev/null)
if [[ -n "$NOGUARD" ]]; then
  echo ""
  echo "⚠️  No direct-access guard (add: defined( 'ABSPATH' ) || exit;)"
  printf '%s' "$NOGUARD"
  FINDINGS=$(( FINDINGS + $(printf '%s' "$NOGUARD" | grep -c .) ))
fi

echo ""
if [[ "$FINDINGS" -eq 0 ]]; then
  echo "✅ No obvious footguns found. (Still review authorization logic by hand.)"
  exit 0
else
  echo "Found $FINDINGS line(s) to review. Each is a prompt to verify, not proof of a bug."
  echo "See references/security.md for the correct pattern in each case."
  exit 1
fi
