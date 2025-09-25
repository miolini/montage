defmodule Montage.Live.Profiles.LowLatencyProfile do
  @moduledoc """
  Ultra-low-latency output profile (e.g., RTP/SRT/WebRTC-like pipeline).

  Implements `Montage.Ext.OutputProfile` behaviour and focuses on reporting
  end-to-end latency and realtime health metrics. Not yet wired into the
  Broadcaster core.
  """

  @behaviour Montage.Ext.OutputProfile

  defstruct id: nil,
            endpoint: nil,
            started_at: nil,
            latency_ms: 0,
            max_latency_ms: 0,
            frames: 0,
            dropped_frames: 0,
            bitrate_bps: 0,
            meta: %{}

  @type t :: %__MODULE__{
          id: reference(),
          endpoint: String.t() | nil,
          started_at: integer(),
          latency_ms: non_neg_integer(),
          max_latency_ms: non_neg_integer(),
          frames: non_neg_integer(),
          dropped_frames: non_neg_integer(),
          bitrate_bps: non_neg_integer(),
          meta: map()
        }

  @impl true
  @spec start(Path.t(), map()) :: {:ok, t()} | {:error, term()}
  def start(endpoint, opts) when is_binary(endpoint) or is_list(endpoint) do
    now = System.system_time(:millisecond)
    bitrate = opts |> Map.new() |> Map.get(:bitrate_bps, 0)

    {:ok,
     %__MODULE__{
       id: make_ref(),
       endpoint: to_string(endpoint),
       started_at: now,
       latency_ms: 0,
       max_latency_ms: 0,
       frames: 0,
       dropped_frames: 0,
       bitrate_bps: bitrate,
       meta: Map.new(opts || %{})
     }}
  end

  @impl true
  @spec metrics(t()) :: map()
  def metrics(%__MODULE__{} = s) do
    %{
      profile: :low_latency,
      latency_ms: %{current: s.latency_ms, max: s.max_latency_ms},
      frames: %{sent: s.frames, dropped: s.dropped_frames},
      bitrate_bps: s.bitrate_bps,
      uptime_ms: System.system_time(:millisecond) - s.started_at
    }
  end

  @doc false
  @spec record_frame(t(), latency_ms :: non_neg_integer(), dropped? :: boolean()) :: t()
  def record_frame(%__MODULE__{} = s, latency_ms, dropped? \\ false) do
    s = %{s | latency_ms: latency_ms, max_latency_ms: max(s.max_latency_ms, latency_ms)}

    s
    |> Map.update!(:frames, &(&1 + 1))
    |> maybe_drop(dropped?)
  end

  defp maybe_drop(s, true), do: Map.update!(s, :dropped_frames, &(&1 + 1))
  defp maybe_drop(s, false), do: s
end
