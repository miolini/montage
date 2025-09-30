defmodule Montage.Render.LiveStreamer do
  @moduledoc """
  Live streaming renderer for Montage timelines.

  Streams rendered frames directly to streaming targets (YouTube, Twitch, custom RTMP, etc.)
  without storing intermediate frames. Uses ffmpeg for encoding and streaming.

  Supported targets:
  - YouTube Live via RTMP
  - Twitch via RTMP
  - Custom RTMP servers
  - Local file output (for testing)

  Architecture:
  - Renders frames on-the-fly using CanvasCraft
  - Streams raw RGBA frames to ffmpeg via FIFO pipe
  - ffmpeg encodes and streams to target in real-time
  - Supports parallel frame rendering with dirty schedulers
  - Frame rate pacing to match real-time playback
  """

  require Logger

  alias Montage.Render.OfflineRenderer

  @type stream_target ::
    {:youtube, rtmp_url :: String.t(), stream_key :: String.t()} |
    {:twitch, rtmp_url :: String.t(), stream_key :: String.t()} |
    {:rtmp, url :: String.t()} |
    {:file, path :: String.t()}

  @type stream_opts :: [
    duration: pos_integer() | :infinity,
    threads: pos_integer(),
    video_bitrate: String.t(),
    max_bitrate: String.t(),
    vcodec: String.t(),
    audio_bitrate: String.t(),
    preset: String.t(),
    buffer_size: pos_integer()
  ]

  @doc """
  Start streaming a Montage timeline to a target.

  ## Options
  - `:duration` - Stream duration in seconds (default: :infinity for continuous)
  - `:threads` - Number of parallel rendering threads (default: System.schedulers_online())
  - `:video_bitrate` - Video bitrate for streaming (default: "4500k")
  - `:max_bitrate` - Maximum video bitrate for VBR (default: same as video_bitrate for CBR)
  - `:vcodec` - Video codec: "h264" or "hevc" (default: "h264")
  - `:audio_bitrate` - Audio bitrate if audio is added (default: "128k")
  - `:preset` - ffmpeg encoding preset (default: "veryfast" for low latency)
  - `:buffer_size` - Frame buffer size for smoothing (default: 15 frames, ~1s at 15fps)

  ## Examples

      # Stream to YouTube Live
      LiveStreamer.stream(plan,
        {:youtube, "rtmps://a.rtmp.youtube.com/live2", "your-stream-key"},
        duration: 3600, threads: 8)

      # Stream to file for testing
      LiveStreamer.stream(plan,
        {:file, "/tmp/live_test.mp4"},
        duration: 60, threads: 4)
  """
  @spec stream(map(), stream_target(), stream_opts()) :: :ok | {:error, term()}
  def stream(plan, target, opts \\ []) do
    case System.find_executable("ffmpeg") do
      nil -> {:error, :encoder_not_found}
      ffmpeg -> do_stream(plan, target, ffmpeg, opts)
    end
  end

  defp do_stream(%{fps: fps, size: {w, h}} = plan, target, ffmpeg, opts) do
    duration = Keyword.get(opts, :duration, :infinity)
    threads = Keyword.get(opts, :threads, System.schedulers_online())
    video_bitrate = Keyword.get(opts, :video_bitrate, "4500k")
    max_bitrate = Keyword.get(opts, :max_bitrate, video_bitrate)
    vcodec = Keyword.get(opts, :vcodec, "h264")
    preset = Keyword.get(opts, :preset, "veryfast")
    buffer_frames = Keyword.get(opts, :buffer_size, 15)

    Logger.info("Starting live stream: #{inspect(target)}")
    Logger.info("Resolution: #{w}x#{h} @ #{fps}fps")
    Logger.info("Using #{threads} rendering threads")

    # Create FIFO for frame streaming
    fifo = Path.join(System.tmp_dir!(), "montage_live_#{System.unique_integer([:positive])}.fifo")
    File.rm_rf(fifo)
    {_, 0} = System.cmd("mkfifo", [fifo])

    try do
      # Build ffmpeg arguments for the target
      ffmpeg_args = build_ffmpeg_args(w, h, fps, fifo, target, video_bitrate, max_bitrate, vcodec, preset, threads)
      Logger.info("Starting ffmpeg with args: #{inspect(ffmpeg_args)}")
      Logger.info("Streaming to: #{format_target(target)}")

      # Start ffmpeg process
      port = Port.open(
        {:spawn_executable, ffmpeg},
        [:binary, :exit_status, :stderr_to_stdout, {:args, ffmpeg_args}]
      )

      # Start frame rendering and streaming
      instructions = Map.get(plan, :instructions, [])
      render_ctx = OfflineRenderer.precompute_render_context(instructions, w, fps)

      case File.open(fifo, [:write, :raw, :binary]) do
        {:ok, io} ->
          result = stream_frames(io, port, plan, render_ctx, duration, threads, buffer_frames)
          File.close(io)

          # Wait for ffmpeg to finish
          wait_for_port_exit(port)

          result

        {:error, reason} ->
          Port.close(port)
          {:error, {:fifo_open_failed, reason}}
      end
    after
      File.rm_rf(fifo)
    end
  end

  defp build_ffmpeg_args(w, h, fps, fifo, target, video_bitrate, max_bitrate, vcodec, preset, threads) do
    # For live streaming platforms, add a silent audio stream
    # YouTube and Twitch expect both audio and video streams
    is_live_stream = match?({:youtube, _, _}, target) or match?({:twitch, _, _}, target) or match?({:rtmp, _}, target)

    # Determine codec library and settings
    {codec_lib, codec_profile, codec_tune} = case vcodec do
      "h264" -> {"libx264", "high", "zerolatency"}
      "hevc" -> {"libx265", "main", "zerolatency"}
      _ -> {"libx264", "high", "zerolatency"}
    end

    base_input = if is_live_stream do
      [
        "-hide_banner",
        "-nostdin",
        # Video input from FIFO
        "-f", "rawvideo",
        "-pix_fmt", "rgba",
        "-s", "#{w}x#{h}",
        "-r", to_string(fps),
        "-i", fifo,
        # Silent audio input (required by YouTube/Twitch)
        "-f", "lavfi",
        "-i", "anullsrc=r=44100:cl=stereo"
      ]
    else
      [
        "-hide_banner",
        "-nostdin",
        "-f", "rawvideo",
        "-pix_fmt", "rgba",
        "-s", "#{w}x#{h}",
        "-r", to_string(fps),
        "-i", fifo
      ]
    end

    # Parse bitrate values for buffer calculation
    bitrate_num = String.to_integer(String.trim_trailing(video_bitrate, "k"))
    maxrate_num = String.to_integer(String.trim_trailing(max_bitrate, "k"))
    bufsize = max(maxrate_num * 2, bitrate_num * 2) |> to_string() |> Kernel.<>("k")

    encoding = if is_live_stream do
      [
        # Video encoding
        "-c:v", codec_lib,
        "-preset", preset,
        "-tune", codec_tune,  # Low latency encoding for live
        "-b:v", video_bitrate,
        "-maxrate", max_bitrate,
        "-bufsize", bufsize,
        "-pix_fmt", "yuv420p",
        "-g", to_string(fps * 2),  # GOP size: 2 seconds (keyframe interval)
        "-keyint_min", to_string(fps * 2),  # Minimum GOP size
        "-sc_threshold", "0",  # Disable scene detection
        "-profile:v", codec_profile,  # Codec profile for better compatibility
        "-threads", to_string(threads),
        # Audio encoding (silent audio required by YouTube/Twitch)
        "-c:a", "aac",
        "-b:a", "128k",
        "-ar", "44100",
        "-strict", "experimental"
      ]
    else
      [
        "-c:v", codec_lib,
        "-preset", preset,
        "-b:v", video_bitrate,
        "-maxrate", max_bitrate,
        "-bufsize", bufsize,
        "-pix_fmt", "yuv420p",
        "-g", to_string(fps * 2),
        "-profile:v", codec_profile,
        "-threads", to_string(threads)
      ]
    end

    # For live streams with audio, use shortest to stop when video ends
    duration_control = if is_live_stream, do: ["-shortest"], else: []

    output = case target do
      {:youtube, rtmp_url, stream_key} ->
        [
          "-f", "flv",
          "#{rtmp_url}/#{stream_key}"
        ]

      {:twitch, rtmp_url, stream_key} ->
        [
          "-f", "flv",
          "#{rtmp_url}/#{stream_key}"
        ]

      {:rtmp, url} ->
        [
          "-f", "flv",
          url
        ]

      {:file, path} ->
        [
          "-movflags", "+faststart",
          path
        ]
    end

    base_input ++ encoding ++ duration_control ++ output
  end

  defp stream_frames(io, port, %{fps: fps, size: {w, h}} = _plan, render_ctx, duration, threads, buffer_frames) do
    start_time = System.monotonic_time(:millisecond)
    frame_period_ms = trunc(1000 / fps)

    total_frames = case duration do
      :infinity -> :infinity
      seconds when is_integer(seconds) -> seconds * fps
    end

    Logger.info("Starting frame generation (duration: #{inspect(duration)}, total_frames: #{inspect(total_frames)})")

    parent = self()

    # Start buffer process that sends frames back to parent for writing
    buffer_pid = spawn_link(fn ->
      frame_buffer_loop(port, parent, start_time, frame_period_ms, fps, 0, %{}, buffer_frames)
    end)

    # Render frames in parallel and send to buffer
    render_task = Task.async(fn ->
      try do
        render_frames_continuous(w, h, render_ctx, fps, total_frames, threads, buffer_pid, start_time)
      catch
        :throw, reason -> {:error, reason}
      end
    end)

    # Main process handles all IO writes (to avoid :not_on_controlling_process error)
    result = handle_frame_writes(io, buffer_pid, render_task)

    result
  end

  defp handle_frame_writes(io, buffer_pid, render_task) do
    receive do
      {:write_frame, frame_bin, reply_to} ->
        result = IO.binwrite(io, frame_bin)
        send(reply_to, {:write_result, result})
        handle_frame_writes(io, buffer_pid, render_task)

      {:buffer_done, :ok} ->
        # Wait for rendering to complete
        Task.await(render_task, :infinity)
        :ok

      {:buffer_error, reason} ->
        Task.shutdown(render_task, :brutal_kill)
        {:error, reason}
    after
      30000 ->
        Logger.error("Timeout in frame write loop")
        Task.shutdown(render_task, :brutal_kill)
        {:error, :write_timeout}
    end
  end

  defp render_frames_continuous(w, h, render_ctx, fps, total_frames, threads, buffer_pid, _start_time) do
    frame_generator = case total_frames do
      :infinity -> Stream.iterate(0, &(&1 + 1))
      n when is_integer(n) -> 0..(n - 1)
    end

    # Use async_stream with unordered processing for maximum rendering throughput
    # Use 2x oversampling instead of 4x to reduce memory pressure
    frame_generator
    |> Task.async_stream(
      fn i ->
        # Check if we should stop (for infinite streams)
        if Process.alive?(buffer_pid) do
          case render_single_frame(w, h, render_ctx, i, fps) do
            {:ok, frame_bin} -> {i, frame_bin}
            error -> error
          end
        else
          {:stop, :buffer_terminated}
        end
      end,
      max_concurrency: threads * 2,  # 2x oversampling to balance throughput and memory
      timeout: :infinity,
      ordered: false  # Unordered for maximum rendering parallelism
    )
    |> Enum.reduce_while(:ok, fn
      {:ok, {:stop, _}}, _acc ->
        {:halt, :ok}

      {:ok, {i, frame_bin}}, acc ->
        send(buffer_pid, {:frame, i, frame_bin})
        {:cont, acc}

      {:exit, reason}, _acc ->
        {:halt, {:error, {:task_exit, reason}}}
    end)
  end

  defp render_single_frame(w, h, render_ctx, frame_idx, fps) do
    case CanvasCraft.create_canvas(w, h) do
      {:ok, handle} ->
        OfflineRenderer.draw_canvas_frame_to_handle(handle, w, h, render_ctx, frame_idx, fps)

        case CanvasCraft.export_raw(handle) do
          {:ok, {^w, ^h, stride, bin}} ->
            frame_bin = if stride == w * 4, do: bin, else: OfflineRenderer.repack_rgba(bin, w, h, stride)
            # Canvas handle will be GC'd, freeing native resources
            {:ok, frame_bin}
          other ->
            {:error, {:export_failed, other}}
        end

      other ->
        {:error, {:create_canvas_failed, other}}
    end
  end

  defp frame_buffer_loop(port, parent, start_time, frame_period_ms, fps, next_frame, buffer, max_buffer) do
    # Check if port is still alive
    case Port.info(port) do
      nil ->
        Logger.warning("ffmpeg port closed unexpectedly")
        send(parent, {:buffer_error, :port_closed})
        :ok

      _ ->
        cond do
          # Buffer has next frame ready - send it to parent for writing with timing
          Map.has_key?(buffer, next_frame) ->
            # Calculate when this frame should be written
            target_time = start_time + next_frame * frame_period_ms
            now = System.monotonic_time(:millisecond)
            sleep_ms = max(0, target_time - now)

            if sleep_ms > 0 do
              :timer.sleep(sleep_ms)
            end

            frame_bin = Map.fetch!(buffer, next_frame)
            # Send frame to parent for writing and wait for response
            send(parent, {:write_frame, frame_bin, self()})

            receive do
              {:write_result, :ok} ->
                new_buffer = Map.delete(buffer, next_frame)

                # Log progress every 60 frames with real-time factor
                if rem(next_frame, 60) == 0 do
                  elapsed_s = (System.monotonic_time(:millisecond) - start_time) / 1000
                  video_time_s = next_frame / fps
                  realtime_factor = if elapsed_s > 0, do: video_time_s / elapsed_s, else: 0.0
                  Logger.info("Streamed #{next_frame} frames (#{Float.round(elapsed_s, 1)}s elapsed, #{Float.round(video_time_s, 1)}s video, #{Float.round(realtime_factor, 2)}x realtime, buffer: #{map_size(new_buffer)} frames)")

                  # Force garbage collection every 300 frames (20s at 15fps) to manage memory
                  if rem(next_frame, 300) == 0 do
                    :erlang.garbage_collect(self())
                  end
                end

                frame_buffer_loop(port, parent, start_time, frame_period_ms, fps, next_frame + 1, new_buffer, max_buffer)

              {:write_result, {:error, reason}} ->
                Logger.error("Failed to write frame #{next_frame}: #{inspect(reason)}")
                send(parent, {:buffer_error, {:write_failed, reason}})
            after
              5000 ->
                Logger.error("Timeout waiting for write result for frame #{next_frame}")
                send(parent, {:buffer_error, :write_timeout})
            end          # Buffer too full - wait for frames to be consumed
          map_size(buffer) >= max_buffer ->
            receive do
              {:frame, i, frame_bin} ->
                # Drop oldest frame or this frame to prevent memory bloat
                if i > next_frame do
                  # This frame is ahead, drop it
                  Logger.debug("Buffer full (#{map_size(buffer)} frames), dropping frame #{i}")
                  frame_buffer_loop(port, parent, start_time, frame_period_ms, fps, next_frame, buffer, max_buffer)
                else
                  # Shouldn't happen, but handle gracefully
                  Logger.warning("Received old frame #{i} while waiting at #{next_frame}")
                  frame_buffer_loop(port, parent, start_time, frame_period_ms, fps, next_frame, buffer, max_buffer)
                end

              :done ->
                # Drain remaining buffer
                drain_buffer(parent, buffer, next_frame, start_time, frame_period_ms)
                send(parent, {:buffer_done, :ok})
            after
              100 ->
                frame_buffer_loop(port, parent, start_time, frame_period_ms, fps, next_frame, buffer, max_buffer)
            end

          # Wait for more frames
          true ->
            receive do
              {:frame, i, frame_bin} ->
                new_buffer = Map.put(buffer, i, frame_bin)
                frame_buffer_loop(port, parent, start_time, frame_period_ms, fps, next_frame, new_buffer, max_buffer)

              :done ->
                # Drain remaining buffer
                drain_buffer(parent, buffer, next_frame, start_time, frame_period_ms)
                send(parent, {:buffer_done, :ok})
            after
              5000 ->
                Logger.error("Timeout waiting for frame #{next_frame}")
                send(parent, {:buffer_error, :frame_timeout})
            end
        end
    end
  end

  defp drain_buffer(parent, buffer, next_frame, start_time, frame_period_ms) do
    if Map.has_key?(buffer, next_frame) do
      target_time = start_time + next_frame * frame_period_ms
      now = System.monotonic_time(:millisecond)
      sleep_ms = max(0, target_time - now)

      if sleep_ms > 0, do: :timer.sleep(sleep_ms)

      frame_bin = Map.fetch!(buffer, next_frame)
      # Send to parent for writing
      send(parent, {:write_frame, frame_bin, self()})

      receive do
        {:write_result, :ok} ->
          new_buffer = Map.delete(buffer, next_frame)
          drain_buffer(parent, new_buffer, next_frame + 1, start_time, frame_period_ms)
        {:write_result, {:error, reason}} ->
          Logger.error("Failed to drain buffer at frame #{next_frame}: #{inspect(reason)}")
      after
        5000 ->
          Logger.error("Timeout draining buffer at frame #{next_frame}")
      end
    end
  end

  defp format_target({:youtube, rtmp_url, stream_key}) do
    "YouTube (#{rtmp_url}/#{String.slice(stream_key, 0..7)}...)"
  end

  defp format_target({:twitch, rtmp_url, stream_key}) do
    "Twitch (#{rtmp_url}/#{String.slice(stream_key, 0..7)}...)"
  end

  defp format_target({:rtmp, url}) do
    "RTMP (#{url})"
  end

  defp format_target({:file, path}) do
    "File (#{path})"
  end

  defp wait_for_port_exit(port) do
    receive do
      {^port, {:data, chunk}} ->
        # Log important messages at info level for visibility
        chunk_str = String.trim_trailing(chunk)
        cond do
          String.contains?(chunk_str, ["error", "Error", "ERROR", "failed", "Failed"]) ->
            Logger.error("[ffmpeg] #{chunk_str}")
          String.contains?(chunk_str, ["warning", "Warning", "WARNING"]) ->
            Logger.warning("[ffmpeg] #{chunk_str}")
          String.contains?(chunk_str, ["Stream", "Output", "fps=", "bitrate=", "speed="]) ->
            Logger.info("[ffmpeg] #{chunk_str}")
          true ->
            Logger.debug("[ffmpeg] #{chunk_str}")
        end
        wait_for_port_exit(port)

      {^port, {:exit_status, code}} ->
        Logger.info("[ffmpeg] exit status: #{code}")
        if code != 0 do
          Logger.error("ffmpeg exited with non-zero status: #{code}")
        end
        code
    after
      30000 ->
        Logger.warning("Timeout waiting for ffmpeg to exit")
        Port.close(port)
        1
    end
  end
end
