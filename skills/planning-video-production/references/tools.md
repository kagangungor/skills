# Tools

Checked on GitHub on 2026-12-19. Installation always happens with the user's approval, in the way
step 4 of `SKILL.md` gives for that kind of tool (skill, program or plugin); "Distributed as" below
only says how a tool is shipped.

Install skills **per project** (`<project>/.claude/skills/`), not globally, so they do not load
in projects that have nothing to do with video. Add MCP servers only to that project's
`.mcp.json`.

Every tool has a "Use" and a "Don't use" line. Read both before proposing a tool. If one of the
"Don't use" cases applies, do not propose it.

## Engine (one per video)

The engine is chosen together with the user. Use the pros and cons below in the proposal.

### Remotion
- Source: remotion-dev/remotion, agent skills: remotion-dev/skills
- What it does: writes video as React components and renders it to MP4.
- Pros: mature, large community, official agent skills; many ready packages (captions,
  transitions, maps, charts); preview and fine-tuning in Remotion Studio.
- Cons: a React-based setup; companies above a certain size need a paid licence.
- Use: long-running video projects, many similar videos (templates), data-driven videos,
  product promos with ShotCraft.
- Don't use: a one-off, very simple job (when ffmpeg is enough); work for a large company
  without a licence (ask the user first).
- Needs: Node.js, npm. Downloads its own Chrome on the first render.
- Licence: free for individuals and for-profit companies with up to 3 employees, commercial
  use included. The agent skills repo has no licence file of its own; see `licensing.md`.

### HyperFrames
- Source: heygen-com/hyperframes (Apache-2.0)
- What it does: turns an HTML/CSS/JS scene into an MP4 video. Can also edit your own footage.
- Pros: plain HTML/CSS; the licence is free in every case; a free Studio app; ships a skill
  that ports a Remotion project to HyperFrames.
- Cons: newer than Remotion; a smaller ecosystem of ready packages.
- Use: motion graphics designed like a web page, quick one-off videos, jobs that already have
  an HTML design, cases where licence cost matters.
- Don't use: when the project is already built on Remotion and the user has not asked to switch.
- Distributed as: a skill package (`npx skills add`) or a Claude Code plugin.

## Ready-made scene and style libraries

### Video ShotCraft
- Source: Vincentwei1021/video-shotcraft (Apache-2.0; the Remotion licence also applies)
- What it does: product promo videos; 124 shot recipe cards, 150 motion previews, cutting to
  the beat, sound design, frame checks.
- Use: a promo or launch video for software, an app or a product, when the engine is Remotion.
- Don't use: when the engine is HyperFrames; videos whose style plan has no promo scenes
  (tutorials, stories, character animation).
- Needs: Node.js, npm, ffmpeg/ffprobe.

### Lemo Opuscar
- Source: lemomo-ai/lemo-opuscar
- What it does: 99 ready film styles; name a style and the video is made in it, in code.
- Use: when the user wants a specific visual style, or when examples are needed for "what
  style should it be?" (offer options from its style gallery).
- Don't use: when the project already has a set visual language (brand colours, existing
  templates); to apply a style on your own without the user choosing it.
- Needs: Node 20+, ffmpeg 7+, Python 3.11+ (or uv).
- Licence: films made with it belong to the user, commercial use included. The style files
  (Markdown) are non-commercial: do not copy and redistribute them.
- Distributed as: a Claude Code plugin.

## Editing existing footage

### ffmpeg
- Use: cutting, joining, resizing, converting, burning in subtitles, adjusting loudness and
  exporting per platform for existing video or audio files; final checks on any engine's output.
- Don't use: to create animation from scratch (that is the engine's job).
- Note: if the project has `ffmpeg-skill`, use its scripts.

## Style-specific tools

These tools are proposed **only** if the approved style plan has that style: in the whole video
or in the scenes the plan names. They are never added to a scene "as decoration".
The "Don't use" lines below apply when the style plan does **not** have that style.

### pixelfx
- Source: patch-gg/pixelfx (MIT)
- What it does: 244 pixel-art effects (explosions, lightning, magic).
- Use: pixel-art or retro game videos or scenes, game trailers.
- Don't use: in minimal, corporate, realistic or hand-drawn videos whose style plan has no pixel art.
- Distributed as: a Claude Code plugin.

### ClaudeAnimationBase
- Source: JohnHeibel/ClaudeAnimationBase (MIT)
- What it does: hand-drawn, brush-textured cartoon characters with p5.js + p5.brush.
- Use: when the whole video or a planned section is hand-drawn/cartoon style and tells a
  story with a character.
- Don't use: in motion graphics, product promo or UI videos whose style plan has no hand-drawn style.
- Warning: the Clawd character in it belongs to Anthropic; do not use it. Use only the method.
- Needs: Node.js, Google Chrome, ffmpeg.

### rossark-motion-skill
- Source: rossark0/rossark-motion-skill (MIT)
- What it does: turns an SVG drawing into a 60 fps animation (facial expressions, body acting).
- Use: when the user has an SVG character or mascot and wants it animated.
- Don't use: when the video has no character; to "invent" a character just to add one.
- Needs: ffmpeg.

### Manim (Community)
- Source: ManimCommunity/manim (MIT)
- What it does: math and explainer animations (formulas, graphs, geometry).
- Use: tutorials that explain a concept, formula or data step by step.
- Don't use: in videos and scenes whose style plan has no formula/graph explanation.

## 3D

These tools are proposed **only** if the approved style plan has a 3D scene (whole video or a section).

### open-3d-skills
- Source: Moh4696/open-3d-skills (MIT)
- What it does: three.js scenes, scroll films, transparent video, exploded product views.
- Use: 3D product shots, a product splitting into parts, web-based 3D scenes.
- Don't use: as an "effect" in 2D videos whose style plan has no 3D.
- Needs: Node 22.20+ for `npx skills`. Single skills can be installed one by one.

### Blender MCP
- Source: ahujasid/mcp-for-blender (GPL-3.0; the videos made belong to the user)
- What it does: lets the agent use Blender to build and animate a 3D scene.
- Use: realistic 3D scenes, modelling, or 3D work too heavy for the web.
- Don't use: for simple 3D that open-3d-skills can do.
- Needs: Blender, uv (from its official installer, not `pip install uv`).
- This is an MCP server: add it only to the `.mcp.json` of the project that needs it.

## Sound

Details of the sound tools are in `sound.md`.

## Not used

| Tool | Why |
|---|---|
| OneTake (feitangyuan/onetake) | Commercial use is forbidden. Reconsider if the paid "onetake Pro" is bought. |
| lemo-wake (lemomo-ai/lemo-wake) | The code and the videos made with it are non-commercial (CC BY-NC 4.0). |
| Collage B-Roll (pyang5166/gbro-collage-broll) | Needs a paid Gemini API key; on hold. |
| sfxwright (m4bwav/sfxwright) | Very new and little used; on hold. |
| ui-redline-walkthrough | Very narrow use; on hold. |
