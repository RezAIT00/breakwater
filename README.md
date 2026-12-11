# BREAKWATER

**[Play in your browser](https://rezait00.github.io/breakwater/)** · [Windows download](https://github.com/RezAIT00/breakwater/releases/download/v1.0.0/BREAKWATER-Windows.zip) · [1080p trailer](https://github.com/RezAIT00/breakwater/releases/download/v1.0.0/BREAKWATER-Trailer.mp4)

[![A drone approaching Relay Station 07 in a North Atlantic storm](docs/relay.jpg)](https://rezait00.github.io/breakwater/)

Nine drones have cut the radio link to Relay Station 07. Clear three waves, follow the cyan diamond beneath the main radar dish, then hold the uplink control to bring the station back online.

## Play

Choose **Play in browser**, then **Deploy**. Use a WebGL 2 browser with hardware acceleration. The web build uses reduced texture sizes and simplified lighting. The Windows build includes the full-resolution materials, volumetric fog and screen-space reflections. Extract the entire ZIP before starting `BREAKWATER.exe`.

| Action | Keyboard and mouse | Touch in landscape |
| --- | --- | --- |
| Move | WASD, Shift to sprint | Drag on the left |
| Look | Mouse | Drag on the right |
| Pulse | Hold left mouse button | Hold Pulse and drag to aim |
| Focus | Hold right mouse button | Hold Focus |
| Jump | Space | Jump |
| Restore uplink | Hold E | Hold Link |
| Pause | Escape | Pause |

On desktop, press **F** for fullscreen, **F3** to switch graphics quality and **M** to toggle sound. The game contains flashes and loud sounds.

## Source

Open [game/project.godot](game/project.godot) in Godot 4.5.1 and run the main scene. All game assets are included. The [mission script](game/main.gd) controls movement, enemy behavior and the uplink. The [cinematic replay](game/reel.gd) uses the same scene with scripted camera paths.

With Godot 4.5.1 and its export templates installed, run these commands from the repository root.

```powershell
godot --headless --path game --import
godot --headless --path game --fixed-fps 60 -- --test
New-Item -ItemType Directory -Force dist
godot --headless --path game --export-release "Windows Desktop" ../dist/BREAKWATER.exe
Copy-Item credits/*.txt dist/
python tools/build_web.py
```

The web build script uses a temporary project to prepare smaller assets. It updates the game files in [docs](docs), which GitHub Pages serves from the main branch. Serve that folder over HTTP for local testing.

[Game credits and asset sources](credits/GAME.txt) · [Trailer project](post/README.md) · [Music and sound credits](post/CREDITS.md)
