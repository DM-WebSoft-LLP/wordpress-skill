# WordPress security reference

The detail behind the checklist in `SKILL.md`. Three rules cover most of it: **sanitize on input, escape on output, authorize every change.**

## 1. Escape on output

Escape *at the point of output*, matching the context — not once at the top. Late escaping is correct escaping.

| Context | Function |
|---|---|
| HTML text | `esc_html( $v )` |
| HTML attribute | `esc_attr( $v )` |
| URL (href/src) | `esc_url( $v )` |
| Rich HTML you must allow | `wp_kses_post( $v )` or `wp_kses( $v, $allowed )` |
| JavaScript value | `esc_js( $v )` |
| Textarea content | `esc_textarea( $v )` |
| Translated + escaped | `esc_html__()`, `esc_attr_e()` |

```php
echo '<a href="' . esc_url( $url ) . '">' . esc_html( $title ) . '</a>';
```

Never `echo $_GET['x']`, never echo a DB value raw — even data you wrote can contain markup.

## 2. Sanitize on input

Clean data as it enters; validate that it's the shape you expect.

| Input | Function |
|---|---|
| Plain text | `sanitize_text_field( $v )` |
| Email | `sanitize_email( $v )` |
| Integer | `absint( $v )` / `intval( $v )` |
| URL (storage) | `esc_url_raw( $v )` |
| Slug / key | `sanitize_key( $v )`, `sanitize_title( $v )` |
| Filename | `sanitize_file_name( $v )` |
| Multi-line text | `sanitize_textarea_field( $v )` |
| HTML to keep | `wp_kses_post( $v )` |

Validate separately from sanitizing: an email that sanitizes clean can still be the wrong user's — check `is_email()`, ranges, allow-lists.

## 3. Authorize every state change: nonce **and** capability

They answer different questions. You need both.

- **Nonce** — "did this request come from a real form on my site?" (anti-CSRF). It is **not** a permission check.
- **Capability** — "is this user allowed to do this?" (`current_user_can()`).

```php
// Form
wp_nonce_field( 'dmws_save_thing', 'dmws_thing_nonce' );

// Handler
if ( ! isset( $_POST['dmws_thing_nonce'] )
  || ! wp_verify_nonce( sanitize_text_field( wp_unslash( $_POST['dmws_thing_nonce'] ) ), 'dmws_save_thing' ) ) {
    wp_die( 'Invalid request.' );
}
if ( ! current_user_can( 'edit_posts' ) ) {
    wp_die( 'Not allowed.' );
}
// ...now it's safe to act
```

- **Admin-post / AJAX:** `check_admin_referer()` / `check_ajax_referer()`, then the capability check.
- **REST:** a real `permission_callback`. `__return_true` on anything that writes is a public backdoor.

## 4. Database access

Never concatenate a variable into SQL. Use the query builders, or `$wpdb->prepare()`:

```php
$rows = $wpdb->get_results(
  $wpdb->prepare( "SELECT * FROM {$wpdb->posts} WHERE post_author = %d AND post_status = %s", $author_id, $status )
);
```

`%d` integers, `%s` strings, `%f` floats. Prefer `WP_Query`, `get_posts()`, `wc_get_orders()`, or the REST API — they're prepared and cached for you. On a WooCommerce **HPOS** store, orders are **not** in `wp_posts` — use `wc_get_orders()`.

## 5. The rest

- **Block direct access:** `defined( 'ABSPATH' ) || exit;` atop every PHP file.
- **Secrets** live in `wp-config.php` constants or the environment, never in committed code.
- **Uploads:** `wp_handle_upload()` with a type allow-list; never trust the client-sent MIME or extension alone.
- **Redirects:** `wp_safe_redirect()` for anything that includes user input (stops open-redirects).
- **SSRF:** validate and allow-list any URL you fetch server-side with `wp_remote_get()`.

## Quick self-audit

Run the scanner, then eyeball what it can't see (logic, authorization intent):

```bash
bash scripts/security-scan.sh ./wp-content/plugins/your-plugin
```
