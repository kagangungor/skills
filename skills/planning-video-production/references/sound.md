# Sound design

The agent cannot hear. Check sound by measuring it, and leave the final call to the user's ears.

## Order

1. **Plan first:** do not put an effect on every cut. From the shot list, pick the moments that
   need sound (click, transition, accent) and show them to the user as a short list. The sound's
   character must fit the scene's style (for example soft clicks in a minimal UI scene; 8-bit
   game sounds only in pixel-art scenes). In a mixed-style video the sound changes with the scene.
   Do not start on sound until the user approves.
2. **Find or make the sound:**
   - A custom effect (click, whoosh, UI sound) → make it with **earshot**. Ask for several
     variations and take WAV.
   - A real recording (ambience, nature, an object) → search the **Openverse API** with source
     Freesound and licence **CC0**. Check the licence on the sound's own page before downloading.
3. **Place it:** put the sound on the frame where the event happens on screen (for example the
   frame where a button is pressed). Use the chosen engine's own timing method.
4. **Cut to the beat:** if cuts should follow the music, find the beats with **librosa** and put
   the cuts on those frame numbers.
5. **Check:** render the video and look for drifting sounds with ffmpeg; measure loudness. Give
   the user a list of which sound plays at which second, and ask them to listen.

## Tools

### earshot
- Source: Leonxlnx/earshot (MIT)
- What it does: renders a sound described in plain words, in code; no audio model, CPU only.
- Use: short synthetic effects such as UI sounds, clicks, whooshes, transitions, accents.
- Don't use: when the sound of a real place or object is needed (rain, a crowd, a door); use
  Openverse/Freesound there.
- Needs: Python 3.10+. ffmpeg only to write ogg/mp3/m4a/webm; not needed for WAV.
- Distributed as: a skill package and a Python tool (`pip`/`uv`). The "listen" extra downloads a
  large torch package; do not install it unless needed. `earshot doctor` shows what is installed.

### Openverse API and Freesound
- Nothing to install; Openverse is a public search service.
- Use **CC0 only**. CC BY sounds can be used commercially but need credit; use them only if the
  user asks. Never use NC (non-commercial) or ND licensed sounds.
- Keep a record of every sound: name, author, licence, URL.

### librosa
- Python library (ISC). Finds the beats and tempo of music.
- Use: when the video has music and cuts should land on the beat.
- Don't use: in videos with no music or with voice-over only.

## Music

- Unless the project's rules say otherwise, music has no vocals.
- Music, like sounds, must be CC0 or supplied by the user.
