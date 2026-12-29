# Reality Fabricator

## Character art: always start from the sheet

Stephen's rule, December 29, 2026. No exceptions, for stills, video, mockups and UI art.

1. **Attach the sheet to every request** that shows a character: [Vega](../art/characters/vega/sheet.jpg), [Nyx](../art/characters/nyx/sheet.jpg). An earlier painting is never a substitute, because its mistakes get copied. If you also send a painting for the pose, send the sheet with it.
2. **Paste the character's lock text** from [the locks](../art/characters/LOCKS.md) into the prompt.
3. **Weapons are held naturally.** The weapon points where she faces. Facing us, the muzzle comes toward the viewer in perspective. Facing away, it points away. Copy the weapon's design from the sheet, never its angle. Muzzle away from her body and never on the ground. One hand on the grip, one supporting. At rest the stock is down and the muzzle is up. The stock end and muzzle end must be the right way round.
4. **Compare the result with the sheet at full size before anyone sees it**: jacket, top, skirt or shorts, legs, boots, gloves, hair, weapon shape, weapon direction, hands. If anything differs, fix it first.
5. **Run the whole [art check](../docs/art-check.md)**, including the second look by a fresh reviewer. Three failed tries: put it on hold and tell Stephen.
6. Stephen approves new character art before it goes in the game.

Read RFAB_API_KEY from the ignored local .env and send only as X-API-Key to api.rfab.ai. Never log keys, embed them in builds or send them through Relay. Only send approved creative inputs or minimal call details. Never send source code, private records, or credentials as content. Check current costs before spending. Prices below are provider estimates.

Base URL: https://api.rfab.ai   Full docs: https://rfab.ai/llms-full.txt (read the part for a job before you start it)

WHEN TO USE IT: when a job needs something to look good (art, a page header, buttons, a loading animation), it is usually worth making the real thing here rather than a placeholder; a picture costs a few cents.
- Art: POST /api/image-generation/generate { prompt, modelId: "openai:gpt-image-2", width, height, async: true }, then poll GET /api/image-generation/job/:jobId until completed. Image URLs are permanent. Leave "quality" out: the default tier looks the same at normal size, so to get a better picture change the model or the prompt instead. Ranked model list: GET /api/image-generation/models.
- Video: draw a still, then POST /api/image-generation/generate-video { imageUrl, prompt, duration }. Leave the video model out: the default is the right one for up to 15 seconds, and longer clips get the long-clip model by themselves. Video is always a job; poll the same endpoint for result.videoUrl. Clips and sounds as references (no picture needed): videoUrls / audioUrls on the models in "Video From Reference Clips and Sounds" (llms-full.txt). Describe only what moves, and write "camera locked" when the camera should stay still.
- Game assets: { style: "pixel-art" } or { style: "game-assets" } for sprites, alphaRegion for HUD frames with a see-through window, POST /api/image-generation/isolate-figure for a transparent cut-out. Write ONE character paragraph and start every prompt in a set with it, so the set matches.
- Page headers: draw wider and taller than the banner (e.g. 1536x1024) and crop to fit. Never stretch, pad or blur the edges. Keep words out of the picture and put the real heading over it in HTML, because image models misspell words.
- Buttons: draw the button art (a glossy illustrated panel, an icon, a themed frame) and put the real label on top in HTML/CSS, so the label stays sharp and editable. Give it a hover state.
- Loading animations: follow "Transparent Looping Animation" in the docs (character on solid green, animate it, key out the green with ffmpeg, loop it as a transparent .webm). Use one for any wait over two seconds.
- One look per project: write a short style paragraph once (characters, palette, art style), keep it in the project, and start every prompt with it.
- Sound effects for a game or a video: POST /api/tools/sound-effect { text, seconds, loop } (mp3 URL back, 200 tokens a second). Watching a video you were sent (YouTube or a video file link): POST /api/tools/watch-video { videoUrl, question }. If your tool supports MCP, https://api.rfab.ai/api/mcp with this key as a Bearer token gives all of this as tools.
- A rigged 2.5D VTuber model from one picture of my character: read GET /api/cutelab/guide, tell me the two prices from GET /api/cutelab/estimate, then POST /api/cutelab/jobs { name, imageUrl }; poll GET /api/cutelab/jobs/<id>, show me job.masterUrl (the chibi version) and only when I say it is right POST /api/cutelab/jobs/<id>/rig. Give me the link https://rfab.ai/cutelab/<id> to see the model move and download it for CuteLab Desktop.
- One character drawn the same way every time (my VTuber model, mascot or OC): read GET /api/character-lab/guide, then POST /api/character-lab/labs with my reference pictures; POST /labs/<id>/run {} runs the quick test of the models already measured to work (about a dollar), and lab.recipe.text is the model and prompt to reuse. Give me the link https://rfab.ai/character-lab/<id> to look at the pictures.
- A video from a link, and editing it: POST /api/downloader/jobs { url, mode: "video" | "audio", start, end } saves a video (or its sound) from YouTube, X, TikTok and most sites, free; poll GET /api/downloader/jobs/:id for files[0].downloadUrl. To edit one by its words (cut passages, drop filler words and long pauses, captions, vertical shorts): read GET /api/video-editor/guide, then POST /api/video-editor/transcribe { videoUrl, compact: true } and POST /api/video-editor/cut { transcriptId, keep | cut, render: true }.

Cost: it spends tokens from my rfab.ai balance (GET /api/tokens/balance; $1 = 50,000 tokens). A picture is a few cents and a call is about 20 cents a minute.
## Urgent blockers

Use only after trying Metatron and completing independent work. Only call for an urgent blocker requiring Stephen. Never call for status, routine approvals or a solvable issue.

Use the sole verified number from GET /api/phone-calls/verified-numbers. If ambiguous or absent, use chat. Never store the number in this note. One call maximum per blocker, no retries. If unanswered, send a ChatGPT push alert where available, otherwise an in-chat alert. Device delivery depends on notification settings.

POST /api/phone-calls with phoneNumber, a one-line purpose, and context stating the blocker, required decision and next action. Poll GET /api/phone-calls/:id every 10 seconds until ended or failed. Review summary, actionItems and transcript for the decision. Keep private information out of logs.

Run python3 tools/rfab_check.py for a read-only check.
