# Security scan: securing-supabase-tables

| | |
|---|---|
| Result | **SAFE** |
| Risk score | 7 / 100 (LOW) |
| Scanner | [NVIDIA SkillSpector](https://github.com/NVIDIA/SkillSpector) v2.14.0, static analysis (`--no-llm`) |
| Scanned on | 2026-12-24 |
| Coverage | 1 / 1 files (100.0%) |
| Executable scripts | no |
| Content SHA-256 | `e85d637876429cd0fb81b5052d2c18ef8a36e369e992203ace720a25b09759d5` |

## Findings

| Severity | Category | Location | Finding | Accepted |
|---|---|---|---|---|
| MEDIUM | Excessive Agency: Autonomous Decision Making | `SKILL.md:39` | without approval | yes, see below |

## Why these findings are accepted

These findings come from what the skill is built to do. They were reviewed and are kept on purpose; the text was not changed to hide them from the scanner.

- **EA2** in `SKILL.md` (`without approval`): The sentence is a restriction: 'Do not switch keys in a running project without approval.' The scanner matched the phrase, but it makes the agent ask first instead of acting on its own.

**Publishing rule:** passes. A skill is published only if it is SAFE, CAUTION with every finding accepted above, or DO_NOT_INSTALL with no executable scripts and every finding accepted above.
