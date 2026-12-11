---
name: wordpress-dev
description: Build and maintain professional WordPress & WooCommerce sites the right way — themes, plugins, Gutenberg blocks, ACF, and the WP REST API — with security, i18n, and upgrade-safety built in. Use whenever creating or editing a WordPress theme, child theme, plugin, mu-plugin, block, ACF field group, or WooCommerce customization, or when writing code that touches the WordPress or WooCommerce REST API.
---

# WordPress development

An opinionated, battle-tested guide for building WordPress the way an agency ships it — so the code survives a core update, passes review, and does not open a security hole. Pair it with the **WordPress MCP server** (github.com/DM-WebSoft-LLP/wordpress-mcp) when you also need to *operate* a live site; this skill is about *writing* the code.

## The first question: where does this code belong?

Never reach for the theme's `functions.php` by reflex. Decide first.

| You are changing… | Put it in… | Why |
|---|---|---|
| Site **behaviour** (shortcodes, REST routes, post types, integrations) | a **plugin** (or `mu-plugin`) | survives a theme switch; behaviour is not presentation |
| **Presentation** (markup, styles, templates) | a **child theme** | never edit the parent theme — an update wipes it |
| Something that must **always be on** and can't be deactivated | a **must-use plugin** (`wp-content/mu-plugins/`) | loads first, can't be turned off by accident |
| A **content block** for editors | a **block** (`block.json` + render) | editors compose pages; don't hard-code layout |
| A one-off **content** change | the editor / WP-CLI, **not code** | code is for behaviour, not data |

If you catch yourself about to edit a parent theme or WordPress core, stop — the change belongs somewhere else.

## Golden rules (these are non-negotiable)

1. **Never edit WordPress core or a parent theme.** Use hooks (`add_action`, `add_filter`) and child themes.
2. **Escape on output, sanitize on input, validate in between.** Every dynamic value. No exceptions. See `references/security.md`.
3. **Nonce + capability check on every state change.** `check_admin_referer()` / `wp_verify_nonce()` *and* `current_user_can()`. A nonce proves intent, not permission — you need both.
4. **Never build SQL by hand.** `$wpdb->prepare()` always, or use `WP_Query` / the REST API.
5. **Prefix everything global** — functions, classes, options, hooks, handles — with a unique slug (`dmws_`). The global namespace is shared with every other plugin.
6. **Enqueue scripts and styles** with `wp_enqueue_script/style` on the right hook. Never hard-code `<script>`/`<link>` in a template.
7. **Make every string translatable** — `__()`, `_e()`, `esc_html__()` with a text domain. It's cheap now and impossible to retrofit later.
8. **Load textdomain and assets on the correct hook**, not at file top (`init`, `wp_enqueue_scripts`, `admin_enqueue_scripts`, `rest_api_init`).

## Themes

- **Child theme always.** `style.css` with a `Template:` header + `functions.php` that enqueues the parent style. For block themes, a child `theme.json` overrides tokens without touching the parent.
- **Respect the template hierarchy** — `single-{posttype}.php`, `archive-{posttype}.php`, `taxonomy-{tax}.php`. Don't `if`-branch inside `index.php` what a template file does for free.
- **FSE / block themes:** design tokens and layout live in `theme.json` (colors, spacing, typography, `settings`/`styles`). Prefer editing `theme.json` over writing CSS — it feeds both the editor and the front end.
- **Enqueue with a real version** (filemtime or plugin version) so cache-busting works.

## Plugins

Minimum viable plugin that won't embarrass you:

```php
<?php
/**
 * Plugin Name: DMWS Example
 * Description: One sentence on what it does.
 * Version:     1.0.0
 * Author:      DM WebSoft LLP
 * License:     GPL-2.0-or-later
 * Text Domain: dmws-example
 */
defined( 'ABSPATH' ) || exit;            // never run this file directly

define( 'DMWS_EXAMPLE_VERSION', '1.0.0' );

register_activation_hook( __FILE__, 'dmws_example_activate' );
function dmws_example_activate() { /* flush rewrites, create tables, set defaults */ }

add_action( 'init', 'dmws_example_init' );
function dmws_example_init() { load_plugin_textdomain( 'dmws-example' ); }
```

- `defined( 'ABSPATH' ) || exit;` at the top of **every** PHP file — stops direct access.
- Register post types / taxonomies / rewrite rules on `init`, then `flush_rewrite_rules()` **only** on activation, never on every load.
- Ship an `uninstall.php` (or `register_uninstall_hook`) that removes options and tables — leave the database clean.
- Use `scripts/new-plugin.sh` to scaffold this correctly.

## Gutenberg blocks

- **`block.json` is the source of truth** (`apiVersion: 3`). Register with `register_block_type( __DIR__ )` — it reads the JSON.
- **Dynamic block** (content changes per render: queries, user, time) → `render.php` / `render_callback`. **Static block** (fixed markup) → `save()` in JS. Choosing static for dynamic content causes "block validation failed" on every edit.
- Build with `@wordpress/scripts` (`wp-scripts build`). Don't hand-roll a webpack config.
- Use `scripts/new-block.sh` for a correct `block.json` + `render.php` skeleton.

## ACF (Advanced Custom Fields)

- **Register field groups in PHP** (`acf_add_local_field_group`), not only in the admin UI — code is versioned, the UI is not. Export from the UI, commit the PHP.
- Prefix field keys/names (`dmws_`). `get_field()` returns `null` when ACF is inactive — guard with `function_exists( 'get_field' )` so a disabled plugin doesn't fatal the site.
- **Escape ACF output** like any other data — ACF does not escape for you.

## WooCommerce

- **Extend via hooks**, not template edits, wherever a hook exists (`woocommerce_before_add_to_cart_button`, `woocommerce_checkout_fields`, …).
- **Override a template** only when you must: copy it to `your-theme/woocommerce/<path>` and edit the copy. Declare support so Woo knows you track its version.
- **HPOS (High-Performance Order Storage):** declare compatibility with `FeaturesUtil::declare_compatibility( 'custom_order_tables', __FILE__ )` and read orders via `wc_get_orders()` / the CRUD API — never query `wp_posts` for orders on an HPOS store.
- Money is a decimal — use `wc_price()` to display and WooCommerce's APIs to calculate; don't float-multiply in templates.

## Custom REST API endpoints

```php
add_action( 'rest_api_init', function () {
  register_rest_route( 'dmws/v1', '/thing/(?P<id>\d+)', array(
    'methods'             => 'GET',
    'callback'            => 'dmws_get_thing',
    'permission_callback' => function () { return current_user_can( 'read' ); },
    'args'                => array( 'id' => array( 'validate_callback' => 'is_numeric' ) ),
  ) );
} );
```

- **`permission_callback` is mandatory.** Returning `__return_true` on a write route is a public backdoor — WordPress will even warn you in the logs. Think about who should call it.
- Validate and sanitize `args`; return `WP_Error` with a proper status, not a bare string.

## Security checklist (run before every ship)

- [ ] Every output escaped (`esc_html`, `esc_attr`, `esc_url`, `wp_kses_post`)
- [ ] Every input sanitized (`sanitize_text_field`, `absint`, `sanitize_email`, …)
- [ ] Every form/AJAX/REST write has a **nonce + capability** check
- [ ] Every DB query uses `$wpdb->prepare()` (or no raw SQL at all)
- [ ] No secrets in code — use `wp-config.php` constants / env
- [ ] Direct file access blocked (`defined( 'ABSPATH' ) || exit;`)
- [ ] File uploads validated by type and run through `wp_handle_upload()`

Run `scripts/security-scan.sh <path>` to catch the common footguns automatically.

## Performance

- Cache expensive work with the **Transients API** (`get_transient` / `set_transient`) or an object cache.
- Never run queries in a loop (the N+1 trap) — pass `post__in`, or prime caches with `_prime_post_caches`.
- Avoid `posts_per_page => -1` on unbounded data; paginate.
- Autoloaded options stay in memory every request — set `autoload = 'no'` for anything large or rarely read.

## Before you call it done

1. `scripts/security-scan.sh` is clean.
2. Code is in the right place (plugin vs child theme vs block) per the table above.
3. Activating, deactivating, and uninstalling all work and leave no mess.
4. No PHP notices with `WP_DEBUG` on.
5. Strings are translatable; assets are enqueued, not inlined.

---

*An AI Pod by DMAI — the AI studio at DM WebSoft LLP. Free & open-source. MIT licensed.*
