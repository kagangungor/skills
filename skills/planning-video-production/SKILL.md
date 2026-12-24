---
name: planning-video-production
description: Roadmap for video work that picks the tools together with the user - which engine and tools fit each kind of video and style, when not to use a tool, and what to do when a tool is not installed. Use for any video, reel, short, motion graphics, animation, 3D scene, sound effect, music or video editing task.
compatibility: Needs nothing to load. The tools it routes to (Node.js, ffmpeg, Python, Remotion, HyperFrames and others) are checked with scripts/check-tools.ps1 (Windows PowerShell) and installed only with the user's approval.
---

# Planning video production

This skill is a router: it does not make the video, it says which tool to use and when.
Details live in `references/`; read only the file the task needs.

The videos are used **commercially**. Never use a tool or asset (sound, music, font, image)
whose licence forbids commercial use. When unsure, read `references/licensing.md`.

## Core principle: tools are chosen together with the user

No tool is the default. The video's **purpose and style** decide the tools, not the agent's
habits. Propose the engine and every tool that goes into the video, and get the user's
approval; never pick on your own and start.

## 1. Look at the project

- If the project has its own rules (`CLAUDE.md`, `AGENTS.md`, `.agents/rules/`) or its own
  video skills (under `.claude/skills/`), **they come first.** Use this roadmap only for
  what the project does not cover.
- If the project already uses an engine (for example `remotion` in `package.json`), tell the
  user. Switching engines in a project that is under way is costly, but the decision is
  the user's.

## 2. Understand the video

Before proposing tools, find out the following (ask in one message if the brief does not say):

- **Purpose:** product promo, tutorial or explainer, short social video, edit of existing footage...
- **Style:** minimal motion graphics, hand-drawn, pixel art, 3D, a specific film style...
  One style, or a deliberate mix of styles (for example a pixel-art section inside a motion
  graphics video, or a video whose subject is the switch between styles)? For a mix, find
  out which scene uses which style and how the styles connect.
  Different videos in one project can have different styles; style is decided per video.
- **Material:** is there footage or a screen recording, or is everything made from scratch?
- **Length and format:** vertical or horizontal, how many seconds.

## 3. Propose and decide together

Write the user a short proposal with:

1. **Style plan:** the video's style or styles. For a mix, which style each scene uses and
   the transitions between styles.
2. **Engine:** 2-3 suitable options, the pros and cons of each for this video, and your pick.
   If one engine cannot cover every style in a mix, name the main engine and the scenes
   that will come from another tool as clips.
3. **Extra tools:** tools that fit the styles in the plan and the video's purpose, each with
   one sentence on "why in this video, in which scene". Do not propose tools that do not fit
   the plan.
4. **Missing installs:** which proposed tools are not installed (see step 4).

Do not start production until the user approves. If a new tool becomes necessary during the
work, ask first again. Some skills start building as soon as they get a brief (for example
remocn's `video` and Remotion's `remotion-create`); load them only after this approval.

The approved style plan is the rule for this video; every later step follows it.

## 4. Check whether the tools are installed

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File <skill-folder>/scripts/check-tools.ps1 -Project <project-folder>
```

`-ExecutionPolicy Bypass` applies to this one run only; without it, Windows' default setting blocks
the script. On macOS or Linux, check each tool with `<tool> --version` instead.

If a tool is missing, **do not install it yourself.** Tell the user which tool is missing,
why it is needed and its repository link from `references/sources.md`. Every installation needs the user's
approval, and how it is done depends on what the tool is:

| Kind | Examples | How |
|---|---|---|
| Skill (a folder with `SKILL.md`) | open-3d-skills, Remotion's agent skills, remocn, ffmpeg-skill, C++ 3D Styles | The `scanning-skills-before-install` skill, into the project: `--dest <project>/.claude/skills` |
| Program or package | ffmpeg, Blender, uv, Remotion, Manim, librosa | That skill does not cover these. Use the official site or package manager only, check the exact package name, and show the user the command before running it |
| Plugin or MCP server | pixelfx, Lemo Opuscar, Blender MCP | It can also bring hooks, commands and servers, which a skill scan does not fully cover. Scan the skill folders inside it, read its hooks, scripts and MCP settings, tell the user what they do, and let the user install it |

Never run the `npx skills add` or `claude plugin install` commands from a tool's README directly.

## 5. Tool map

The "use / don't use" limits of every tool are in `references/tools.md`. Summary:

| Group | Tools | When |
|---|---|---|
| Engine (pick one) | Remotion, HyperFrames | Any video made in code; chosen in step 3. With Remotion, also use its agent skills (start from `remotion-best-practices`) |
| Editing existing footage | ffmpeg, ffmpeg-skill (use its scripts if the project has it) | Cutting, joining, converting, subtitles, loudness of existing video or audio files |
| Ready-made scenes and styles | Video ShotCraft, remocn, Lemo Opuscar, C++ 3D Styles | Product promos (ShotCraft), ready Remotion components and short video types such as changelogs and feature announcements (remocn), a specific film style the user wants (Lemo Opuscar), or a short cinematic 3D clip, **only** if the style plan has a 3D scene (C++ 3D Styles) |
| Style-specific tools | pixelfx, ClaudeAnimationBase, rossark-motion-skill, Manim | **Only** if the style plan has that style (whole video or a section) |
| 3D | open-3d-skills, Blender MCP | **Only** if the style plan has a 3D scene |
| Sound | earshot, Openverse/Freesound, librosa | Sound effects, real recordings, cutting to music (`references/sound.md`) |

## 6. Fixed rules

- **Follow the style plan:** never add, on your own, an element that is not in the approved
  style plan. For example, do not drop a pixel-art character, a 3D scene or a math animation
  into a minimal motion graphics video "as decoration". In a mixed-style plan, each style is
  used in the scenes the plan gives it. If adding a new style would make the video better,
  propose it and wait for approval.
- **Main engine:** the main body of the video is built in one engine. Scenes that need another
  tool are made there as separate clips and brought into the main engine as video files;
  this must be written in the plan from step 3.
- Never use Anthropic's **Clawd** character (the small orange character) in any video; it
  appears in the ClaudeAnimationBase and Lemo Opuscar examples.
- Sounds are **CC0** only, or made with earshot. Record the name, author, licence and URL of
  every outside sound in a log file in the project.
- Never upload or publish a video anywhere yourself.
- Say so clearly before proposing a path that needs a paid service or an API key.
