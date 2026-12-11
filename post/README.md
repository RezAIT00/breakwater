# BREAKWATER trailer

This edit uses a 24-second in-engine sequence and a two-second title hold. The cue sheet ties the sound effects to the replay at 30 frames per second. The stereo master is included.

## Rebuild the edit

Use Windows with Godot 4.5.1, Python 3, Node.js, FFmpeg and FFprobe. Install NumPy, SciPy, SoundFile and OpenCV for the audio tools and delivery checks. Start in the repository root after importing the Godot project. The capture needs a display that can fit 2304 × 1296 and about 7 GB of temporary space.

```powershell
.\game\buildtools\capture.ps1 -Engine godot
Set-Location post
New-Item -ItemType Directory -Force review
npm.cmd run check
npm.cmd run render -- --fps 30 --workers 5 --quality delivery --crf 13 --output review/picture.mp4
python tools/deliver.py
```

The title and locator are in [compositions](compositions). The renderer reads the silent reel from `assets/reel.mp4`. The delivery script uses the stereo master and writes `BREAKWATER-Trailer.mp4` in the repository root.

## Rebuild the sound

From this directory, run the following commands. The first step downloads the [source recordings](CREDITS.md). The effects also use the game assets in the neighboring game directory.

```powershell
python tools/library.py
python tools/score.py
python tools/effects.py
python tools/master.py
```

Each fire, spark and burst entry in [cues.json](cues.json) contains a time in seconds, a pan from −1 to +1 and a gain in decibels.
