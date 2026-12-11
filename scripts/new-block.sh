#!/usr/bin/env bash
# Scaffold a dynamic Gutenberg block (block.json apiVersion 3 + render.php).
# Usage: bash new-block.sh "Block Title" namespace/block-slug [output-dir]
set -euo pipefail

TITLE="${1:-}"
FQSLUG="${2:-}"
OUT="${3:-.}"

if [[ -z "$TITLE" || -z "$FQSLUG" || "$FQSLUG" != */* ]]; then
  echo "Usage: bash new-block.sh \"Block Title\" namespace/block-slug [output-dir]" >&2
  echo "  e.g. bash new-block.sh \"Price Table\" dmws/price-table" >&2
  exit 1
fi

NS="${FQSLUG%%/*}"
SLUG="${FQSLUG##*/}"
DIR="$OUT/$SLUG"
if [[ -e "$DIR" ]]; then echo "Refusing to overwrite existing $DIR" >&2; exit 1; fi
mkdir -p "$DIR"

cat > "$DIR/block.json" <<JSON
{
	"\$schema": "https://schemas.wp.org/trunk/block.json",
	"apiVersion": 3,
	"name": "$FQSLUG",
	"title": "$TITLE",
	"category": "widgets",
	"icon": "block-default",
	"description": "TODO describe the block.",
	"textdomain": "$NS",
	"attributes": {
		"heading": { "type": "string", "default": "" }
	},
	"supports": { "html": false, "align": ["wide", "full"] },
	"render": "file:./render.php",
	"editorScript": "file:./index.js",
	"style": "file:./style.css"
}
JSON

cat > "$DIR/render.php" <<'PHP'
<?php
/**
 * Dynamic render. $attributes, $content, $block are in scope.
 * Escape every output.
 */
defined( 'ABSPATH' ) || exit;

$heading = isset( $attributes['heading'] ) ? $attributes['heading'] : '';
?>
<div <?php echo get_block_wrapper_attributes(); ?>>
	<?php if ( $heading ) : ?>
		<h3><?php echo esc_html( $heading ); ?></h3>
	<?php endif; ?>
	<!-- TODO block markup -->
</div>
PHP

cat > "$DIR/index.js" <<JS
// Minimal editor script. Build with @wordpress/scripts: \`wp-scripts build\`.
import { registerBlockType } from '@wordpress/blocks';
import { useBlockProps } from '@wordpress/block-editor';
import metadata from './block.json';

registerBlockType( metadata.name, {
	edit: () => <p { ...useBlockProps() }>$TITLE — edit view</p>,
	// Dynamic block: no save(); PHP render.php handles the front end.
	save: () => null,
} );
JS

cat > "$DIR/style.css" <<CSS
/* Front-end + editor styles for the $TITLE block. */
.wp-block-${NS}-${SLUG} { }
CSS

echo "Created block: $DIR  ($FQSLUG)"
echo "  block.json  apiVersion 3, dynamic (render.php)"
echo "  render.php  server render — escapes output"
echo "  index.js    editor script (build with @wordpress/scripts)"
echo "Register with: register_block_type( __DIR__ . '/$SLUG' );"
