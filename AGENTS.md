# AGENTS.md: instructions for AI coding assistants

You're helping someone install Driftwall, or make wallpapers for it, on their Windows PC. Driftwall is an animated-wallpaper app: one C# source file, built with the C# compiler that ships with Windows, plus a folder of GLSL shader wallpapers.

## Install for the user

1. Check that this is Windows 10 or 11 and that the compiler exists:
   `%WINDIR%\Microsoft.NET\Framework64\v4.0.30319\csc.exe`
   If it's missing, ask the user to turn on **.NET Framework 4.8** under *Windows Features*. Don't download a compiler or SDK; none is needed.
2. From the repository root, run `build.cmd`. It produces `Driftwall.exe` and should print `Built Driftwall.exe`.
3. Run `powershell -NoProfile -ExecutionPolicy Bypass -File install.ps1`.
   This installs to `%LOCALAPPDATA%\Programs\Driftwall` for the current user only (no admin rights), keeps any existing `settings.ini`, adds Desktop and Start menu shortcuts and an entry in *Settings > Apps*, registers start-at-sign-in, and launches the app.
4. Confirm it's running: a `Driftwall.exe` process exists, and `%LOCALAPPDATA%\Programs\Driftwall\Driftwall.log` shows `started` and `attached: ... monitors=N`.

Ask the user before turning on start-at-sign-in if they may not want it. They can also toggle it later from the tray menu ("Start with Windows").

To uninstall, use *Settings > Apps > Driftwall*, or run `%LOCALAPPDATA%\Programs\Driftwall\uninstall.ps1`.

## Make a wallpaper for the user

Wallpapers are Shadertoy-style fragment shaders in `wallpapers/` (installed copy: `%LOCALAPPDATA%\Programs\Driftwall\wallpapers`). The running app hot-reloads that folder, so a saved file appears in the gallery within a second.

- The entry point is `void mainImage(out vec4 fragColor, in vec2 fragCoord)`.
- The inputs are `iTime`, `iTimeDelta`, `iFrame`, `iFrameRate`, `iResolution`, `iMouse`, `iDate`, and `iChannel0`-`iChannel3` with `iChannelResolution`.
- Put header comments on the first lines: `// name: Collection - Title`, optionally `// collection: X`, `// fps: 30` (cap heavy scenes) and `// safe: off`.
- For multi-pass scenes, add `name.bufa.glsl`-`name.bufd.glsl` and bind them with comments such as `// iChannel0: bufa`.
- For an image input, add `name.png` next to `name.glsl`; it's bound as `iChannel0`.
- Shared helpers: `#include "retro.glsl"` (in `wallpapers/lib/`).

**Design for every screen shape.** Users have ultrawide (32:9), standard (16:9) and portrait (9:16) monitors, each rendered on its own unless span mode is on. Work in `p = fragCoord / iResolution.y` with `ar = iResolution.x / iResolution.y`, keep the main subject centred (`ar * 0.5`), and scale or hide side elements when `ar` is small.

**Check your work before handing it over.** Render previews and timings with:

```
Driftwall.exe --snap <outDir> <width> <height> <time> <wallpaperId>
```

For example, `--snap out 1920 1080 6 my_scene`, then also `5120 1440` and `1080 1920`. The command writes `<id>.png` and `report.txt` (an `OK`/`FAIL` line with the compile error, and ms per frame at 1440x810). Look at the PNGs. Keep heavy scenes under about 4 ms per frame at that size, and add `// fps: 30` if they're close.

Animate with gentle motion. A wallpaper is watched for hours: slow drift, soft loops, and rare surprise events (every 10 to 60 seconds) work better than constant action.

## Extending the app

- All of the app is `Driftwall.cs`. Rebuild with `build.cmd`. The running copy must be closed (tray > Exit) before `install.ps1` can replace it.
- Ideas users ask for: calendar events on the wall (fetch the user's private iCal URL, render events into a PNG atlas, bind it as a texture channel), weather, and time-of-day lighting. Store personal URLs only in the user's `settings.ini`. Never commit them.

## Ground rules

- Don't commit `settings.ini`, logs, `cache/`, or built `.exe`/`.scr` files (see `.gitignore`).
- If you paste a shader from Shadertoy or elsewhere, keep the original author's credit and license in the file header.
