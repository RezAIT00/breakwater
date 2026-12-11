param([string]$Engine = "godot")
$ErrorActionPreference="Stop"
$project=Split-Path $PSScriptRoot
$root=Split-Path $project
New-Item -Type Directory -Path (Join-Path $root "post\assets") -Force | Out-Null
$raw=Join-Path $PSScriptRoot "frames.rgb"
$reel=Join-Path $root "post\assets\reel.mp4"
$pending=Join-Path $PSScriptRoot "reel.new.mp4"
& $Engine --path $project --windowed --resolution 2304x1296 --audio-driver Dummy --disable-vsync --fixed-fps 30 -- --capture
if ($LASTEXITCODE -or (Get-Item -LiteralPath $raw).Length -ne 6449725440) { throw "Capture is incomplete. Inspect Godot output." }
& ffmpeg -hide_banner -v error -stats -y -f rawvideo -pixel_format rgb24 -video_size 2304x1296 -framerate 30 -i $raw -an -vf "scale=1920:1080:flags=lanczos+accurate_rnd+full_chroma_int:out_color_matrix=bt709,format=yuv420p" -r 30 -c:v libx264 -preset medium -crf 12 -color_primaries bt709 -color_trc bt709 -colorspace bt709 -movflags +faststart $pending
if ($LASTEXITCODE) {throw "Encoding failed."}
& ffprobe -v error -select_streams v:0 -show_entries stream=width,height,avg_frame_rate,duration,nb_frames -of default=nw=1 $pending
Move-Item -LiteralPath $pending -Destination $reel -Force
Remove-Item -LiteralPath $raw
