# Security scan: scanning-skills-before-install

| | |
|---|---|
| Result | **CAUTION** |
| Risk score | 44 / 100 (MEDIUM) |
| Scanner | [NVIDIA SkillSpector](https://github.com/NVIDIA/SkillSpector) v2.13.7, static analysis (`--no-llm`) |
| Scanned on | 2026-12-18 |
| Coverage | 2 / 2 files (100.0%) |
| Executable scripts | yes |
| Content SHA-256 | `472360e21a8280aa5b030cdcebbfe1c9b06f3e89920725b48f2d34e706b8437c` |

## Findings

| Severity | Category | Location | Finding | Accepted |
|---|---|---|---|---|
| HIGH | Agent Snooping: Agent Config Directory Access | `SKILL.md:55` | ~/.gemini/config | yes, see below |
| HIGH | Agent Snooping: Agent Config Directory Access | `scripts/install_skill.py:12` | ~/.gemini/config | yes, see below |
| MEDIUM | MCP Least Privilege: Skill declares no tool scope ('permissions' or 'allowed-tools') but code capabilities were detected: file_read, file_write. | `SKILL.md:1` | Skill declares no tool scope ('permissions' or 'allowed-tools') but code capabilities were detected: file_read, file_write. | yes, see below |

## Why these findings are accepted

These findings come from what the skill is built to do. They were reviewed and are kept on purpose; the text was not changed to hide them from the scanner.

- **AS1** in `SKILL.md` (`~/.gemini/config`): The skill installs other skills for Antigravity, whose skills folder is `~/.gemini/config/skills/`. The path is named so the user can see where the skill will write. Nothing else under `~/.gemini/` is read or written.
- **AS1** in `scripts/install_skill.py` (`~/.gemini/config`): The install script copies a scanned skill into `~/.gemini/config/skills/<name>` when the user picks `--agent antigravity`. It only creates that one folder (and `.backup/` next to it with `--replace`); it never reads other files there.
- **LP3** in `SKILL.md` (`Skill declares no tool scope ('permissions' or 'allowed-tools') but code capabilities were detected: file_read, file_write.`): The bundled script reads the scanned skill folder and writes a copy into the chosen skills directory; that file access is its whole job. No `allowed-tools` field is set because that field differs between agents and could block the install step in some of them.

**Publishing rule:** passes. A skill is published only if it is SAFE, CAUTION with every finding accepted above, or DO_NOT_INSTALL with no executable scripts and every finding accepted above.
