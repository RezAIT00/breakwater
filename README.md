# BREAKWATER

**[Play in your browser](https://rezait00.github.io/breakwater/)** · [Windows v1.0 (Uplink only)](https://github.com/RezAIT00/breakwater/releases/download/v1.0.0/BREAKWATER-Windows.zip) · [1080p trailer](https://github.com/RezAIT00/breakwater/releases/download/v1.0.0/BREAKWATER-Trailer.mp4)

[![A drone approaching Relay Station 07 in a North Atlantic storm](docs/relay.jpg)](https://rezait00.github.io/breakwater/)

## Operations

All four operations are available from the start on the same North Atlantic station.

| Operation | Objective |
| --- | --- |
| 1 · Uplink | Clear three waves of drones. Follow the cyan diamond to the console under the radar dish and restore the link. |
| 2 · Blackout | Start with 60 seconds. Restart nodes A and B in order, then link the console. Each node adds 15 seconds and refills your shield and charge. |
| 3 · Leviathan | Face the carrier at dawn. At each section of its health bar, destroy both escorts to drop its shield. |
| 4 · Survival | Hold out against endless waves. A shielded carrier arrives every fifth wave. Each wave cleared restores 25 shield and fully recharges your pulse. |

Your fastest mission times and highest Survival drone count are saved locally when storage is available. Choose **Operations** from pause or results to change modes.

## Play

Choose **Play in browser**, select an operation, then **Deploy**. Use a WebGL 2 browser with hardware acceleration. The web build uses reduced texture sizes and simplified lighting. To play all four operations on Windows with full-resolution materials, volumetric fog and screen-space reflections, run the project in Godot or build it below.

| Action | Keyboard and mouse | Touch in landscape |
| --- | --- | --- |
| Select operation | 1–4, left/right arrows or click | Tap an operation |
| Deploy / continue | Enter or click | Tap the highlighted action |
| Move | WASD, Shift to sprint | Drag on the left |
| Look | Mouse | Drag on the right |
| Pulse | Hold left mouse button | Hold Pulse and drag to aim |
| Focus | Hold right mouse button | Hold Focus |
| Jump | Space | Jump |
| Link a node or console | Hold E nearby | Hold Link nearby |
| Pause | Escape | Pause |

On desktop, press **F** for fullscreen, **F3** to switch graphics quality and **M** to toggle sound. The game contains flashes and loud sounds.

## Source

Open [game/project.godot](game/project.godot) in Godot 4.5.1 and run the main scene. All game assets are included. The [mission script](game/main.gd) handles movement, encounters and objectives. The [operations script](game/operations.gd) sets up the station, new models and records. The [cinematic replay](game/reel.gd) uses the same scene with scripted camera paths.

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
