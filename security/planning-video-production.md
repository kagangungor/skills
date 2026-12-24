# Security scan: planning-video-production

| | |
|---|---|
| Result | **SAFE** |
| Risk score | 12 / 100 (LOW) |
| Scanner | [NVIDIA SkillSpector](https://github.com/NVIDIA/SkillSpector) v2.14.0, static analysis (`--no-llm`) |
| Scanned on | 2026-12-24 |
| Coverage | 6 / 6 files (100.0%) |
| Executable scripts | yes |
| Content SHA-256 | `bc88a7266f774ddd6f9b96f7d384e4536064276c98dbdabbabb248d4d4e45ea2` |

## Findings

| Severity | Category | Location | Finding | Accepted |
|---|---|---|---|---|
| MEDIUM | MCP Rug Pull: MCP server referenced without pinned version: 'npx skills'. | `SKILL.md:82` | npx skills | yes, see below |
| MEDIUM | MCP Rug Pull: MCP server referenced without pinned version: 'npx skills'. | `references/tools.md:56` | npx skills | yes, see below |
| MEDIUM | MCP Rug Pull: MCP server referenced without pinned version: 'npx skills'. | `references/tools.md:187` | npx skills | yes, see below |

## Why these findings are accepted

These findings come from what the skill is built to do. They were reviewed and are kept on purpose; the text was not changed to hide them from the scanner.

- **RP1** in `SKILL.md` (`npx skills`): The skill names `npx skills add` only to forbid running it directly: it tells the agent never to run a tool's README install command and to install through the scanning-skills-before-install skill, after the user approves. Nothing in the skill runs npx.
- **RP1** in `references/tools.md` (`npx skills`): The lines only say how a third-party tool is shipped ("Distributed as: a skill package (`npx skills add`)") and which Node version its installer needs. The top of the file says installation always goes through the scanning-skills-before-install skill with the user's approval. Nothing in the skill runs npx.

**Publishing rule:** passes. A skill is published only if it is SAFE, CAUTION with every finding accepted above, or DO_NOT_INSTALL with no executable scripts and every finding accepted above.
