# WordPress Dev Skill

![Agent Skill](https://img.shields.io/badge/Agent-Skill-5A4FCF?style=flat)
![SKILL.md](https://img.shields.io/badge/format-SKILL.md-0A0A0A?style=flat&logo=anthropic&logoColor=white)
![WordPress](https://img.shields.io/badge/WordPress-21759B?style=flat&logo=wordpress&logoColor=white)
![WooCommerce](https://img.shields.io/badge/WooCommerce-96588A?style=flat&logo=woocommerce&logoColor=white)
![License: MIT](https://img.shields.io/badge/license-MIT-green?style=flat)
![PRs welcome](https://img.shields.io/badge/PRs-welcome-brightgreen?style=flat)

> An AI Pod by **DMAI** — the AI studio at DM WebSoft LLP.

**Give your coding agent ten years of WordPress agency experience.** A portable [Agent Skill](https://docs.claude.com/en/docs/agents-and-tools/agent-skills) (`SKILL.md`) that teaches Claude — or any skill-aware coding agent — to build WordPress the way a professional shop ships it: code that survives a core update, passes review, and doesn't open a security hole.

It's not a wrapper or a prompt. It's the hard-won rules — *where* code belongs, *how* to escape and sanitize, *when* a block is dynamic vs static, *how* to extend WooCommerce without touching a template — plus runnable scaffolding and an automated security scan.

## Why it matters

Most AI-written WordPress code works in the demo and breaks in production: it edits the parent theme, echoes unescaped user input, skips the nonce, hand-rolls SQL, and dies on the next update. This skill encodes the guardrails so the agent gets it right the first time.

## What's inside

| | |
|---|---|
| **`SKILL.md`** | The playbook: where code belongs, the golden rules, themes, plugins, blocks, ACF, WooCommerce (incl. HPOS), REST endpoints, security, performance, and a pre-ship checklist. |
| **`scripts/new-plugin.sh`** | Scaffold a correct plugin skeleton — header, direct-access guard, activation hook, textdomain, `uninstall.php`. |
| **`scripts/new-block.sh`** | Scaffold a Gutenberg block — `block.json` (apiVersion 3) + dynamic `render.php`. |
| **`scripts/security-scan.sh`** | Grep-based scan for the classic WordPress footguns: unescaped output, unsanitized input, raw SQL, missing nonces, `eval`, exposed secrets. |
| **`references/security.md`** | The escape/sanitize function map, nonces vs capabilities, and safe DB access — the detail behind the checklist. |

## Install & use

### Claude Code / skill-aware agents
Drop the folder into your skills directory:

```bash
git clone https://github.com/DM-WebSoft-LLP/wordpress-skill.git ~/.claude/skills/wordpress-dev
```

The agent loads it automatically when a task matches the `description` in `SKILL.md` (building or editing a theme, plugin, block, ACF group, WooCommerce customization, or WP REST code).

### Any agent / any editor
`SKILL.md` is plain Markdown. Point your agent at it, paste it into your system prompt, or keep it open as a reference. The scripts are standalone:

```bash
bash scripts/new-plugin.sh "My Feature" my-feature
bash scripts/security-scan.sh ./wp-content/plugins/my-feature
```

## Pairs with the WordPress MCP server

- **This skill** = the *know-how*: how to write WordPress correctly.
- **[wordpress-mcp](https://github.com/DM-WebSoft-LLP/wordpress-mcp)** = the *tools*: let the agent read and manage a live WordPress + WooCommerce site over the REST API.

Use them together for an agent that both **knows** WordPress and can **operate** it.

## License

MIT © DM WebSoft LLP. Use it, fork it, ship with it.

---

**Built by [DM WebSoft LLP](https://www.dmwebsoft.com)** — 10+ years, 500+ projects, a WordPress-first web studio now building in the open as **DMAI**.
📧 bhargav@dmwebsoft.com · 💬 WhatsApp +91 9712800450
