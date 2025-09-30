# Montage Live Streaming Guide

## Overview

The `montage.live` command enables real-time streaming from Montage timelines to platforms like YouTube Live, Twitch, or custom RTMP servers without storing intermediate frames on disk.

## Architecture

- **On-the-fly rendering**: Frames are rendered in parallel using CanvasCraft with dirty schedulers
- **Direct streaming**: Raw RGBA frames are piped directly to ffmpeg for encoding
- **Buffered delivery**: 30-frame buffer ensures smooth playback with frame pacing
- **Platform agnostic**: Supports YouTube, Twitch, custom RTMP, or file output

## Quick Start

### Stream to YouTube Live

```bash
# Basic YouTube streaming (1 hour)
mix montage.live youtube \
  --stream-key <key> \
  --duration 3600

# With custom settings
mix montage.live youtube \
  --stream-key <key> \
  --timeline ./timeline.exs \
  --duration 7200 \
  --bitrate 6000k \
  --preset fast \
  --threads 8
```

### Stream to Twitch

```bash
mix montage.live twitch \
  --stream-key your-twitch-key \
  --bitrate 4500k \
  --preset veryfast
```

### Stream to Custom RTMP Server

```bash
mix montage.live rtmp \
  --rtmp-url rtmp://your-server.com/live/stream_key \
  --bitrate 5000k
```

### Test with Local File

```bash
# Great for testing before going live
mix montage.live file /tmp/test_stream.mp4 \
  --duration 60 \
  --threads 4
```

## Command Reference

### Targets

| Target | Description | Required Options |
|--------|-------------|------------------|
| `youtube` | YouTube Live | `--stream-key` |
| `twitch` | Twitch | `--stream-key` |
| `rtmp` | Custom RTMP server | `--rtmp-url` |
| `file PATH` | Local file output | (path as argument) |

### Options

| Option | Alias | Default | Description |
|--------|-------|---------|-------------|
| `--timeline` | `-t` | `timeline.exs` | Path to timeline DSL file |
| `--stream-key` | `-k` | - | Stream key for YouTube/Twitch |
| `--rtmp-url` | `-r` | Platform default | Custom RTMP URL |
| `--fps` | `-f` | Timeline FPS | Override FPS (e.g., 24, 30, 60) |
| `--duration` | `-d` | `infinity` | Stream duration in seconds |
| `--threads` | `-j` | CPU cores | Parallel rendering threads |
| `--bitrate` | `-b` | `4500k` | Video bitrate |
| `--preset` | - | `veryfast` | Encoding preset |
| `--buffer-size` | - | `30` | Frame buffer size |

### Encoding Presets

| Preset | CPU Usage | Bandwidth | Latency | Use Case |
|--------|-----------|-----------|---------|----------|
| `ultrafast` | Very Low | High | Lowest | Low-power systems |
| `superfast` | Low | High | Very Low | Resource-constrained |
| `veryfast` | Medium | Medium | Low | **Recommended default** |
| `faster` | Medium-High | Medium-Low | Medium | Better quality |
| `fast` | High | Low | Medium | High quality streams |
| `medium` | Very High | Very Low | High | Maximum quality |

## Default RTMP URLs

- **YouTube Live**: `rtmp://a.rtmp.youtube.com/live2`
- **Twitch**: `rtmp://live.twitch.tv/app`

You can override these with `--rtmp-url` if needed.

## Getting Stream Keys

### YouTube Live
1. Go to [YouTube Studio](https://studio.youtube.com)
2. Click "Go Live" → "Stream"
3. Copy your **Stream key** from the settings

### Twitch
1. Go to [Twitch Dashboard](https://dashboard.twitch.tv/settings/stream)
2. Click "Settings" → "Stream"
3. Copy your **Primary Stream key**

## Performance Recommendations

### For 1080p60 Streaming (High Quality)

```bash
mix montage.live youtube \
  --stream-key YOUR_KEY \
  --fps 60 \
  --bitrate 4500k \
  --preset veryfast \
  --threads 8
```

- **FPS**: 60 (smoothest motion)
- **Bitrate**: 4500-6000k
- **Preset**: `veryfast` or `fast`
- **Threads**: Match your CPU cores (8 recommended)
- **Buffer**: Default 30 frames is sufficient

### For 1080p30 Streaming (Balanced)

```bash
mix montage.live youtube \
  --stream-key YOUR_KEY \
  --fps 30 \
  --bitrate 3000k \
  --preset veryfast \
  --threads 4
```

- **FPS**: 30 (50% less CPU than 60fps)
- **Bitrate**: 2500-4000k
- **Preset**: `veryfast`
- **Threads**: 4-6 cores
- **Note**: Much lower CPU usage while maintaining good quality

### For 720p60 Streaming

```bash
mix montage.live youtube \
  --stream-key YOUR_KEY \
  --fps 60 \
  --bitrate 3000k \
  --preset veryfast \
  --threads 4
```

- **FPS**: 60
- **Bitrate**: 2500-4000k
- **Preset**: `veryfast`
- **Threads**: 4-6 cores

### For Low-Bandwidth/CPU-Constrained Streaming

```bash
mix montage.live youtube \
  --stream-key YOUR_KEY \
  --fps 24 \
  --bitrate 2000k \
  --preset ultrafast \
  --threads 2
```

- **FPS**: 24 (cinematic, ~60% less CPU than 60fps)
- **Bitrate**: 1500-2500k
- **Preset**: `ultrafast` or `superfast`
- **Threads**: 2-4 cores
- **Note**: Great for weak machines or slow internet

## Choosing the Right FPS

The `--fps` option allows you to override your timeline's FPS for different streaming scenarios:

| FPS | CPU Usage | Bandwidth | Best For |
|-----|-----------|-----------|----------|
| **24** | ~40% of 60fps | ~40% of 60fps | Cinematic content, weak CPUs, slow internet |
| **30** | ~50% of 60fps | ~50% of 60fps | News, talk shows, general content |
| **60** | 100% (highest) | 100% (highest) | Sports, gaming, smooth motion |

### FPS Impact Examples

For a 1080p stream:
- **60 FPS**: ~4500k bitrate, needs 4-8 cores
- **30 FPS**: ~3000k bitrate, needs 2-4 cores  
- **24 FPS**: ~2000k bitrate, needs 2 cores

**Rule of thumb**: If your CPU or internet can't handle 60fps, use 30fps. Only drop to 24fps if absolutely necessary.

**Note**: This is a test key and won't actually stream to YouTube. Replace with your real key for production.

### Testing Different FPS Settings

```bash
# Test at 24 FPS (lowest CPU)
mix montage.live file /tmp/test_24fps.mp4 --fps 24 --duration 10

# Test at 30 FPS (balanced)
mix montage.live file /tmp/test_30fps.mp4 --fps 30 --duration 10

# Test at 60 FPS (highest quality)
mix montage.live file /tmp/test_60fps.mp4 --fps 60 --duration 10
```

## Monitoring

The streamer logs progress every 60 frames:
```
[info] Streamed 60 frames (1.0s elapsed, buffer: 12 frames)
[info] Streamed 120 frames (2.0s elapsed, buffer: 8 frames)
```

## Stopping the Stream

Press **Ctrl+C twice** to gracefully stop the stream.

## Troubleshooting

### "ffmpeg not found"
Install ffmpeg: `brew install ffmpeg` (macOS) or `apt install ffmpeg` (Linux)

### Buffer warnings
If you see "Buffer full" warnings, increase buffer size:
```bash
--buffer-size 60
```

### Low frame rate
- Reduce threads if CPU is overloaded
- Use faster preset (`ultrafast`, `superfast`)
- Lower resolution in your timeline

### Connection issues
- Check your internet upload speed (need 2x your bitrate)
- Verify stream key is correct
- Try custom RTMP URL if default doesn't work

## Architecture Details

The live streaming system uses:

1. **Parallel Rendering**: Renders frames using `Task.async_stream` with 4x oversampling
2. **Frame Buffer**: Separate process maintains ordered buffer with timing control
3. **Real-time Pacing**: Frames are written at exactly the target frame rate
4. **Parent Process Writing**: Main process handles all IO to avoid `:not_on_controlling_process` errors
5. **Clean Shutdown**: Drains buffer completely before closing stream

This architecture ensures smooth real-time streaming without intermediate storage.
