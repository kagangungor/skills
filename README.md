# Skills

**Agent skills I write and use every day, packaged so any coding agent can use them too.**

Skills are folders of instructions, scripts, and references that an agent loads on demand when a task calls for them. Each skill in this repo is small, self-contained, and focused on one job. They follow the open [Agent Skills](https://agentskills.io) format, so they work with Claude Code, Antigravity, Codex, Cursor, Gemini CLI, and any other agent that reads `SKILL.md` files.

Every skill here is my own work and one I actually use. Nothing is added just to grow the list.

---

## Quick Start

**Any agent, one command.** The [skills CLI](https://github.com/vercel-labs/skills) installs into most coding agents:

```bash
npx skills add kagangungor/skills            # install all skills
npx skills add kagangungor/skills --list     # browse before installing
```

Install a single skill:

```bash
npx skills add kagangungor/skills --skill <skill-name>
```

<details>
<summary><b>Manual install</b> (copy the folder)</summary>

Clone the repo and copy the skill folder you want into your agent's skills directory:

```bash
git clone https://github.com/kagangungor/skills.git
```

| Agent | Global skills directory |
|-------|-------------------------|
| Claude Code | `~/.claude/skills/` |
| Antigravity | `~/.gemini/config/skills/` |

Restart the agent after copying so it picks up the new skill.

</details>

---

## Skills

| Skill | What it does | Requires | Invoked by | Security scan |
|-------|--------------|----------|------------|---------------|
| [auditing-web-app-security](skills/auditing-web-app-security/SKILL.md) | Pre-launch security audit of a website, web app or API (secrets, access control, auth, CSRF, injection, payments and business logic, headers, abuse limits, CI/CD, domain email, AI features): reports findings with evidence, fixes only what you approve, tests only local or staging. | Nothing; git and the package manager when present | agent | [DO_NOT_INSTALL](security/auditing-web-app-security.md) (read why) |
| [building-accessible-ui](skills/building-accessible-ui/SKILL.md) | Minimum accessibility and layout rules for any UI: contrast, touch targets, mobile-first, icons, images, form labels and errors, focus, modals, motion. | Nothing | agent | [SAFE](security/building-accessible-ui.md) |
| [design-references](skills/design-references/SKILL.md) | A toolbox of UI reference sites (styles, design systems, section prompts, animated React components) to consult instead of producing a generic interface. | Web access; Node.js (optional) | agent | [SAFE](security/design-references.md) |
| [finding-skills](skills/finding-skills/SKILL.md) | Searches skills.sh and GitHub for existing skills, checks and compares them, and hands the chosen one to `scanning-skills-before-install`. | Web access; [skills CLI](https://github.com/vercel-labs/skills) (optional) | agent | [SAFE](security/finding-skills.md) |
| [planning-video-production](skills/planning-video-production/SKILL.md) | Roadmap for video work: agrees on a style plan and engine with you, routes each kind of video and style to the right tool (and says when not to use one), checks what is installed and keeps sounds and assets safe for commercial use. | Nothing to load; Windows PowerShell for the tool check. The video tools it routes to are installed only with your approval | agent | [SAFE](security/planning-video-production.md) |
| [scanning-skills-before-install](skills/scanning-skills-before-install/SKILL.md) | Scans a third-party skill with NVIDIA SkillSpector and installs it, with its bundled script, only from the exact copy that passed. | [SkillSpector](https://github.com/NVIDIA/SkillSpector), git, Python 3.8+ | agent | [CAUTION](security/scanning-skills-before-install.md) |
| [securing-supabase-tables](skills/securing-supabase-tables/SKILL.md) | Row Level Security, grant and type-safety rules for Supabase tables, views, functions, Storage, keys and queries. | Supabase CLI, Supabase MCP or dashboard | agent | [SAFE](security/securing-supabase-tables.md) |

**Requires** lists the tools a skill needs besides your agent. Skills that need extra tools also list them in the `compatibility` field of their `SKILL.md`.

**Invoked by** tells you how a skill starts: **you** (you type `/skill-name`) or **agent** (the agent picks it up on its own when the task matches the skill's description).

**Security scan** links to the skill's [NVIDIA SkillSpector](https://github.com/NVIDIA/SkillSpector) report. `CAUTION` means the scanner flagged something that the skill does on purpose; the report explains each finding. `DO_NOT_INSTALL` on a skill here means a text-only skill (no scripts) whose findings are all reviewed and explained, usually because it describes attacks in order to find them; read the report and decide for yourself. See [Security](#security).

Looking for the other skills I use, written by other people? See [Skills I Use](skills-i-use.md) for the full list and where each one comes from.

---

## How Skills Are Built

Every skill follows the same anatomy:

```
skills/<skill-name>/
├── SKILL.md          # required: frontmatter + instructions
├── scripts/          # optional: helper scripts the skill runs
└── references/       # optional: extra docs, loaded only when needed
```

The rest of the repo:

```
scripts/scan.ps1      # scans every skill and writes the reports
security/             # one SkillSpector report per skill + a summary
security/accepted-findings.json   # reviewed findings and why each one is kept
```

`SKILL.md` starts with two required frontmatter fields:

```markdown
---
name: skill-name
description: What the skill does. Use when <the situations that should trigger it>.
---
```

Design principles:

- **One job per skill.** A skill that tries to do everything triggers at the wrong time.
- **The description is the trigger.** The agent decides whether to load a skill from its `description` alone, so it says both *what* the skill does and *when* to use it.
- **Steps, not essays.** Skills are workflows the agent follows, with clear checkpoints, not background reading.
- **Progressive disclosure.** `SKILL.md` stays short. Long references live in `references/` and load only when needed.
- **Verify before done.** Where it applies, a skill ends with a check the agent must pass before claiming the work is finished.

---

## Security

Skills run with your agent's permissions, so you should know what you install.

**How skills here are checked**

- Every skill is scanned with [NVIDIA SkillSpector](https://github.com/NVIDIA/SkillSpector) before it is published. A skill is added only if it is rated `SAFE`, or `CAUTION` with every finding reviewed and explained. A `DO_NOT_INSTALL` skill is added only if it has no executable scripts and every finding is reviewed and explained the same way; its report says so at the top and leaves the decision to you. A `DO_NOT_INSTALL` skill with scripts is never added.
- A `CAUTION` finding is accepted only when it comes from what the skill is built to do, for example a skill whose job is to install other skills has to write to agent skill folders. The reason is written in [`security/accepted-findings.json`](security/accepted-findings.json) and shown in the skill's report. Wording is never changed just to get past the scanner. The scan script fails if a `CAUTION` or `DO_NOT_INSTALL` skill has a finding without a reason.
- Each scan is saved as a report in [`security/`](security/): result, risk score, scanner version, date, and every finding, with the reason for any accepted one. The report also records a SHA-256 hash of the skill's files, so you can tell which version was scanned.
- Scripts are kept to a minimum, and each one is explained in its skill's `SKILL.md`.

**Run your own checks**

A clean scan lowers the risk; it does not remove it. Static scanners can miss things, and a skill can change after it was scanned. Before you install any skill, from this repo or anywhere else:

1. Read its `SKILL.md` and any scripts it ships with.
2. Scan it yourself:

   ```bash
   git clone https://github.com/kagangungor/skills.git
   skillspector scan skills/skills/<skill-name> --no-llm
   ```

If you find a security problem, please open an issue.

---

## Contributing

Issues and suggestions are welcome. If a skill doesn't trigger when it should, or does something unexpected, open an issue with the prompt you used and what happened.

---

## Support

These skills are free and open source. If they save you time, you can support my work:

[![Buy Me a Coffee](https://img.shields.io/badge/Buy%20Me%20a%20Coffee-FFDD00?style=for-the-badge&logo=buymeacoffee&logoColor=black)](https://buymeacoffee.com/kagangungor)

---

## License

[MIT](LICENSE): use these skills in your own projects, teams, and tools.
