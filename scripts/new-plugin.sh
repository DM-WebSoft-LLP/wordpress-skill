#!/usr/bin/env bash
# Scaffold a correct WordPress plugin skeleton.
# Usage: bash new-plugin.sh "Plugin Name" plugin-slug [output-dir]
set -euo pipefail

NAME="${1:-}"
SLUG="${2:-}"
OUT="${3:-.}"

if [[ -z "$NAME" || -z "$SLUG" ]]; then
  echo "Usage: bash new-plugin.sh \"Plugin Name\" plugin-slug [output-dir]" >&2
  exit 1
fi

# Normalise slug and build a PHP-safe prefix (slug with - -> _).
SLUG="$(echo "$SLUG" | tr '[:upper:] ' '[:lower:]-' | tr -cd 'a-z0-9-')"
PREFIX="$(echo "$SLUG" | tr '-' '_')"
UPREFIX="$(echo "$PREFIX" | tr '[:lower:]' '[:upper:]')"
DIR="$OUT/$SLUG"

if [[ -e "$DIR" ]]; then echo "Refusing to overwrite existing $DIR" >&2; exit 1; fi
mkdir -p "$DIR"

cat > "$DIR/$SLUG.php" <<PHP
<?php
/**
 * Plugin Name: $NAME
 * Description: TODO one sentence on what this plugin does.
 * Version:     1.0.0
 * Author:      DM WebSoft LLP
 * License:     GPL-2.0-or-later
 * Text Domain: $SLUG
 */

defined( 'ABSPATH' ) || exit;

define( '${UPREFIX}_VERSION', '1.0.0' );
define( '${UPREFIX}_FILE', __FILE__ );

register_activation_hook( __FILE__, '${PREFIX}_activate' );
function ${PREFIX}_activate() {
	// Create tables / set defaults / flush rewrites here, then:
	flush_rewrite_rules();
}

register_deactivation_hook( __FILE__, '${PREFIX}_deactivate' );
function ${PREFIX}_deactivate() {
	flush_rewrite_rules();
}

add_action( 'init', '${PREFIX}_init' );
function ${PREFIX}_init() {
	load_plugin_textdomain( '$SLUG' );
	// Register post types, taxonomies, shortcodes here.
}
PHP

cat > "$DIR/uninstall.php" <<PHP
<?php
// Runs when the plugin is deleted. Leave the database clean.
defined( 'WP_UNINSTALL_PLUGIN' ) || exit;

// delete_option( '${PREFIX}_settings' );
// For multisite, loop sites and clean each.
PHP

cat > "$DIR/readme.txt" <<TXT
=== $NAME ===
Contributors: dmwebsoft
Requires at least: 6.0
Tested up to: 6.7
Requires PHP: 7.4
License: GPLv2 or later

TODO short description.
TXT

echo "Created plugin skeleton: $DIR"
echo "  $SLUG.php      main file (header + activation + textdomain)"
echo "  uninstall.php  cleanup on delete"
echo "  readme.txt     plugin header"
echo "Next: add behaviour on the 'init' hook, then run security-scan.sh on $DIR"
