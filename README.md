# Driftwall

**Animated wallpapers and screensavers for Windows, drawn live on your GPU, behind your desktop icons.**

Every wallpaper is one small shader file. Drop a `.glsl` file into the `wallpapers` folder and it shows up in the app instantly, no restart needed. You can write your own, paste one in from [Shadertoy](https://www.shadertoy.com), or just ask your AI assistant to make one for you.

![Driftwall gallery](docs/gallery.png)

It ships with 31 scenes: classics (aurora, nebula, synthwave, lava lamp), retro travel-poster and diner scenes, a Halloween set, and a Christmas scene where a puppy catches snowflakes while a grumpy kitten hides under the tree.

## Features

- Runs behind your desktop icons on every monitor. It can also span one scene across all your screens as a single canvas.
- Works as your Windows screensaver too.
- Lives in the system tray, with a gallery, collections, shuffle, a frame-rate cap and a quality setting.
- Pauses by itself when windows cover the desktop, the PC is locked, the display is off, or you're on battery (your choice).
- **Hot reload:** save a wallpaper file and it updates on screen right away.
- Runs Shadertoy-style shaders, including multi-pass buffers (A to D), plus GIFs and looping videos.
- Small and dependency-free: one C# file, built with the compiler that already ships with Windows.

## Install

Driftwall is shared as **source code**, and you build it on your own PC. There's no installer to download and nothing to trust from a stranger: your own Windows compiles it in a few seconds. You need Windows 10 or 11. Nothing else.

### Option 1: let your AI assistant do it

Point Claude Code, Codex, Cursor or a similar coding assistant at this repository and say:

> Install Driftwall for me.

[AGENTS.md](AGENTS.md) tells the assistant exactly how to build it, install it, and make new wallpapers for you.

### Option 2: double-click

1. Download this repository (**Code > Download ZIP**) and unzip it.
2. Double-click **`install.cmd`**.

It builds `Driftwall.exe`, installs it for your Windows user (no admin rights needed), adds Desktop and Start menu shortcuts, and starts it.

### Option 3: by hand

```bat
build.cmd
powershell -ExecutionPolicy Bypass -File install.ps1
```

**Uninstall** any time from **Settings > Apps > Driftwall**.

## Using it

- **Double-click the Driftwall shortcut** (or the tray icon) to open the gallery. Click a thumbnail to apply it. With several monitors, pick a monitor first (or *All monitors*).
- **The tray menu** has wallpapers grouped by collection, next/random, shuffle, pause, frame rate, quality, the screensaver settings, *Halloween all October*, and *Start with Windows*.
- **To open the wallpapers folder,** use the tray menu > *Open wallpapers folder*.

## Make your own wallpaper

A wallpaper is a Shadertoy-style fragment shader:

```glsl
// name: My Scenes - Hello Gradient
// A soft gradient that slowly shifts colour.

void mainImage(out vec4 fragColor, in vec2 fragCoord) {
    vec2 uv = fragCoord / iResolution.xy;
    vec3 col = 0.5 + 0.5 * cos(iTime * 0.3 + uv.xyx + vec3(0, 2, 4));
    fragColor = vec4(col, 1.0);
}
```

Save it as `wallpapers/hello_gradient.glsl` and it appears in the gallery under **My Scenes**.

| File | What it is |
|---|---|
| `name.glsl` | The scene: `mainImage(out vec4, in vec2)` |
| `name.png` | Optional image for `name.glsl`, available as `iChannel0` |
| `name.bufa.glsl` to `name.bufd.glsl` | Shadertoy Buffer A to D tabs (feedback works) |
| `name.common.glsl` | Shadertoy "Common" tab |
| `name.gif`, `name.mp4` / `.wmv` / `.mov` | Animated GIF or looping, muted video wallpaper |

**Header lines** (the first lines of a `.glsl` file):

```
// name: Retro - My Scene      display name; "Collection - Title" puts it in a collection
// collection: Retro           or set the collection explicitly
// fps: 24                     cap the frame rate for heavy scenes
// safe: off                   don't keep this scene clear of the taskbar and icons
```

**Inputs** are the same as on Shadertoy: `iTime`, `iTimeDelta`, `iFrame`, `iFrameRate`, `iResolution`, `iMouse` (follows your cursor; clicks on the empty desktop count), `iDate`, and `iChannel0` to `iChannel3` with `iChannelResolution`. To choose a channel's input, put a comment anywhere in the file, for example `// iChannel0: bufa`. Valid inputs are `bufa` to `bufd`, `image` and `noise`.

**Shared library:** `#include "retro.glsl"` pulls in `wallpapers/lib/retro.glsl`, which has a comic-book palette, shape helpers (`sdBox`, `sdSeg`, `sdEll`, `sdTri`, `smin`), ink outlines, halftone dots, neon text and a starfield. [open_all_night.glsl](wallpapers/open_all_night.glsl) is a short example.

**Preview without installing:** `Driftwall.exe --snap <folder> [width height time id]` renders a PNG of each wallpaper and reports how long a frame takes on your GPU.

### Pasting from Shadertoy

Copy each Shadertoy tab into its own file, as in the table above. Check the shader's license first: Shadertoy's default is [CC BY-NC-SA 3.0](https://creativecommons.org/licenses/by-nc-sa/3.0/), so keep the author's credit in the file and don't use it commercially without permission.

## Ideas to build on

Driftwall is meant to be extended, and most of these are an afternoon with an AI assistant:

- **Your calendar on the wall.** Fetch your calendar's private iCal link, draw upcoming events into an image, and hand it to a scene as an `iChannel` texture.
- **Weather, time of day, or the season** driving the scene: rain when it rains, a sunset that matches your real sunset.
- **Your own pets, house or city** as a scene. The puppy and kitten scenes started as someone's real pets.

## How it works

`Driftwall.cs` is a single-file WinForms + OpenGL app. It parents a window behind the desktop icons (the WorkerW trick), compiles each wallpaper into a full-screen fragment shader, and renders it with a shared clock so scenes stay in sync across monitors.

## License

MIT for the app and the bundled wallpapers. See [LICENSE](LICENSE).

Made by Jarret Orcutt, built together with [Claude](https://claude.ai).
