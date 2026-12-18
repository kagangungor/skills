# Security scan: design-references

| | |
|---|---|
| Result | **SAFE** |
| Risk score | 12 / 100 (LOW) |
| Scanner | [NVIDIA SkillSpector](https://github.com/NVIDIA/SkillSpector) v2.13.7, static analysis (`--no-llm`) |
| Scanned on | 2026-12-18 |
| Coverage | 1 / 1 files (100.0%) |
| Executable scripts | no |
| Content SHA-256 | `de99eb55dbab7949a242d455dbc5c7a3adf5dcd91dd8462318cd243e8aa1750d` |

## Findings

| Severity | Category | Location | Finding | Accepted |
|---|---|---|---|---|
| MEDIUM | MCP Rug Pull: MCP server referenced without pinned version: 'npx shadcn'. | `SKILL.md:57` | npx shadcn | yes, see below |
| MEDIUM | MCP Rug Pull: MCP server referenced without pinned version: 'npx shadcn'. | `SKILL.md:61` | npx shadcn | yes, see below |
| MEDIUM | MCP Rug Pull: MCP server referenced without pinned version: 'npx shadcn'. | `SKILL.md:67` | npx shadcn | yes, see below |
| MEDIUM | MCP Rug Pull: MCP server referenced without pinned version: 'npx shadcn'. | `SKILL.md:68` | npx shadcn | yes, see below |

## Why these findings are accepted

These findings come from what the skill is built to do. They were reviewed and are kept on purpose; the text was not changed to hide them from the scanner.

- **RP1** in `SKILL.md` (`npx shadcn`): `npx shadcn@latest add ...` is the install command that Aceternity UI and React Bits document themselves. Pinning a version here would break as their registries change. The skill only runs it after the user approves the component and its packages.

**Publishing rule:** passes. A skill is published only if it is SAFE, CAUTION with every finding accepted above, or DO_NOT_INSTALL with no executable scripts and every finding accepted above.
