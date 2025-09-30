defmodule Mix.Tasks.Montage.Live do
  use Mix.Task

  @shortdoc "Stream live video from a Montage timeline to YouTube, Twitch, or RTMP"
  @moduledoc """
  Streams live video from a Montage DSL timeline to streaming platforms.

  Renders frames on-the-fly and streams directly without storing intermediate files.
  Uses ffmpeg for encoding and streaming to targets like YouTube Live, Twitch, or custom RTMP servers.

  ## Usage

      mix montage.live TARGET [OPTIONS]

  ## Targets

      youtube                      Stream to YouTube Live (requires --stream-key)
      twitch                       Stream to Twitch (requires --stream-key)
      rtmp                         Stream to custom RTMP server (requires --rtmp-url)
      file PATH                    Stream to local file (for testing)

  ## Options

      --timeline, -t PATH      Path to timeline DSL file (default: timeline.exs)
      --stream-key, -k KEY     Stream key for YouTube or Twitch
      --rtmp-url, -r URL       RTMP URL (default for YouTube: rtmps://a.rtmp.youtube.com/live2)
                               (default for Twitch: rtmps://live.twitch.tv/app)
      --fps, -f N              Override FPS from timeline (e.g., 30, 60)
      --duration, -d SECONDS   Stream duration in seconds (default: infinite)
      --threads, -j N          Number of parallel rendering threads (default: CPU cores)
      --bitrate, -b RATE       Video bitrate (default: 4500k)
      --max-bitrate RATE       Maximum video bitrate (default: same as --bitrate)
      --vcodec CODEC           Video codec: h264, hevc (default: h264)
      --preset PRESET          Encoding preset: ultrafast, superfast, veryfast, faster, fast, medium (default: veryfast)
      --backend BACKEND        Drawing backend (default: canvas_craft)
      --buffer-size N          Frame buffer size (default: 15 frames, ~1s at 15fps)

  ## Examples

      # Stream to YouTube Live for 1 hour
      mix montage.live youtube --stream-key your-stream-key-here --duration 3600

      # Stream to YouTube with custom RTMP URL and 30 FPS
      mix montage.live youtube --stream-key abc123 --rtmp-url rtmp://custom.youtube.com/live --fps 30

      # Stream to Twitch with custom settings
      mix montage.live twitch --stream-key your-stream-key --bitrate 6000k --preset fast --fps 60

      # Stream with HEVC codec and variable bitrate
      mix montage.live youtube --stream-key abc123 --vcodec hevc --bitrate 3000k --max-bitrate 6000k --fps 30

      # Test stream to local file for 60 seconds at 30 FPS
      mix montage.live file /tmp/test_stream.mp4 --duration 60 --threads 4 --fps 30

      # Stream to custom RTMP server
      mix montage.live rtmp --rtmp-url rtmp://your-server.com/live/stream_key

  ## Notes

  - Requires ffmpeg to be installed
  - For YouTube/Twitch, get your stream key from the platform dashboard
  - Higher bitrates require more bandwidth and CPU
  - Lower presets (ultrafast) use less CPU but more bandwidth
  - Recommended: 4500k-6000k bitrate with veryfast preset for 1080p60
  """

  alias Montage.Render.LiveStreamer

  @impl Mix.Task
  def run(args) do
    Mix.Task.clear()
    Application.ensure_all_started(:montage)

    {opts, positional, _} =
      OptionParser.parse(args,
        switches: [
          timeline: :string,
          stream_key: :string,
          rtmp_url: :string,
          fps: :integer,
          duration: :integer,
          threads: :integer,
          bitrate: :string,
          max_bitrate: :string,
          vcodec: :string,
          preset: :string,
          backend: :string,
          buffer_size: :integer
        ],
        aliases: [
          t: :timeline,
          k: :stream_key,
          r: :rtmp_url,
          f: :fps,
          d: :duration,
          j: :threads,
          b: :bitrate
        ]
      )

    # Parse target from positional arguments and options
    target = parse_target(positional, opts)

    unless target do
      Mix.raise("""
      Invalid target specification. Use one of:
        mix montage.live youtube --stream-key YOUR_KEY
        mix montage.live twitch --stream-key YOUR_KEY
        mix montage.live rtmp --rtmp-url RTMP_URL
        mix montage.live file OUTPUT_PATH

      See: mix help montage.live
      """)
    end

    # Load timeline
    dsl_path = opts[:timeline] || "timeline.exs"
    ensure_backend!(opts[:backend])

    dsl_path = Path.expand(dsl_path)
    unless File.exists?(dsl_path) do
      Mix.raise("Timeline file not found: #{dsl_path}\nSpecify with --timeline path/to/timeline.exs")
    end

    {dsl_ast, _binding} = Code.eval_file(dsl_path)
    plan = Montage.DSL.Compiler.compile(dsl_ast)

    # Override FPS if specified
    plan = case opts[:fps] do
      nil -> plan
      fps when fps > 0 -> Map.put(plan, :fps, fps)
      _ ->
        Mix.raise("Invalid FPS value. Must be a positive integer.")
    end

    # Prepare streaming options
    duration = opts[:duration] || :infinity
    threads = opts[:threads] || System.schedulers_online()
    bitrate = opts[:bitrate] || "4500k"
    max_bitrate = opts[:max_bitrate] || bitrate
    vcodec = opts[:vcodec] || "h264"
    preset = opts[:preset] || "veryfast"
    buffer_size = opts[:buffer_size] || 30

    # Validate vcodec
    unless vcodec in ["h264", "hevc"] do
      Mix.raise("Invalid vcodec: #{vcodec}. Must be 'h264' or 'hevc'.")
    end

    stream_opts = [
      duration: duration,
      threads: threads,
      video_bitrate: bitrate,
      max_bitrate: max_bitrate,
      vcodec: vcodec,
      preset: preset,
      buffer_size: buffer_size
    ]

    # Display stream configuration
    display_stream_info(target, plan, stream_opts)

    # Start streaming
    case LiveStreamer.stream(plan, target, stream_opts) do
      :ok ->
        Mix.shell().info([:green, "\n✓ Stream completed successfully"])

      {:error, :encoder_not_found} ->
        Mix.raise("ffmpeg not found. Please install ffmpeg to use live streaming.")

      {:error, reason} ->
        Mix.raise("Stream failed: #{inspect(reason)}")
    end
  end

  defp parse_target(["youtube"], opts) do
    case opts[:stream_key] do
      nil ->
        Mix.raise("YouTube streaming requires --stream-key option")
      stream_key ->
        rtmp_url = opts[:rtmp_url] || "rtmps://a.rtmp.youtube.com/live2"
        {:youtube, rtmp_url, stream_key}
    end
  end

  defp parse_target(["twitch"], opts) do
    case opts[:stream_key] do
      nil ->
        Mix.raise("Twitch streaming requires --stream-key option")
      stream_key ->
        rtmp_url = opts[:rtmp_url] || "rtmp://live.twitch.tv/app"
        {:twitch, rtmp_url, stream_key}
    end
  end

  defp parse_target(["rtmp"], opts) do
    case opts[:rtmp_url] do
      nil ->
        Mix.raise("RTMP streaming requires --rtmp-url option")
      url ->
        {:rtmp, url}
    end
  end

  defp parse_target(["file", path], _opts) do
    {:file, path}
  end

  defp parse_target(_, _), do: nil

  defp display_stream_info(target, plan, opts) do
    {w, h} = plan.size
    fps = plan.fps
    duration = opts[:duration]
    threads = opts[:threads]
    bitrate = opts[:video_bitrate]
    max_bitrate = opts[:max_bitrate]
    vcodec = opts[:vcodec]
    preset = opts[:preset]

    target_desc = case target do
      {:youtube, _, key} -> "YouTube Live (key: #{String.slice(key, 0..7)}...)"
      {:twitch, _, key} -> "Twitch (key: #{String.slice(key, 0..7)}...)"
      {:rtmp, url} -> "RTMP: #{url}"
      {:file, path} -> "File: #{path}"
    end

    duration_desc = case duration do
      :infinity -> "continuous (infinite)"
      seconds -> "#{seconds}s (#{Float.round(seconds / 60, 1)} minutes)"
    end

    bitrate_desc = if bitrate == max_bitrate do
      "#{bitrate} (CBR)"
    else
      "#{bitrate} - #{max_bitrate} (VBR)"
    end

    codec_desc = case vcodec do
      "h264" -> "H.264/AVC"
      "hevc" -> "H.265/HEVC"
      other -> other
    end

    Mix.shell().info([
      :cyan,
      "\n╭─ Live Stream Configuration ─────────────────────────",
      "\n│ Target:     #{target_desc}",
      "\n│ Resolution: #{w}x#{h} @ #{fps}fps",
      "\n│ Duration:   #{duration_desc}",
      "\n│ Codec:      #{codec_desc}",
      "\n│ Bitrate:    #{bitrate_desc}",
      "\n│ Preset:     #{preset}",
      "\n│ Threads:    #{threads}",
      "\n│ Buffer:     #{opts[:buffer_size]} frames",
      "\n╰─────────────────────────────────────────────────────\n"
    ])

    Mix.shell().info([:yellow, "Press Ctrl+C twice to stop streaming\n"])
  end

  defp ensure_backend!(nil) do
    case Application.get_env(:montage, :drawing_backend, :none) do
      :none -> Application.put_env(:montage, :drawing_backend, :canvas_craft)
      _ -> :ok
    end
  end

  defp ensure_backend!(backend) when is_binary(backend) do
    atom = case backend do
      "image_sequence" -> :image_sequence
      "canvas_craft" -> :canvas_craft
      other ->
        try do
          String.to_existing_atom(other)
        rescue
          ArgumentError -> :canvas_craft
        end
    end

    Application.put_env(:montage, :drawing_backend, atom)
  end
end
