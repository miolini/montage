defmodule Montage.Live.Profiles.ScalableProfile do
  @moduledoc """
  Scalable distribution output profile (e.g., HLS/DASH-like segmenter).

  Implements `Montage.Ext.OutputProfile` behaviour and exposes segment-oriented
  metrics. This module is functional but not yet wired into the Broadcaster.
  """

  @behaviour Montage.Ext.OutputProfile

  defstruct id: nil,
            output_path: nil,
            started_at: nil,
            segments: 0,
            healthy_segments: 0,
            meta: %{}

  @type t :: %__MODULE__{
          id: reference(),
          output_path: Path.t(),
          started_at: integer(),
          segments: non_neg_integer(),
          healthy_segments: non_neg_integer(),
          meta: map()
        }

  @impl true
  @spec start(Path.t(), map()) :: {:ok, t()} | {:error, term()}
  def start(output_path, opts) when is_binary(output_path) or is_list(output_path) do
    now = System.system_time(:millisecond)

    {:ok,
     %__MODULE__{
       id: make_ref(),
       output_path: output_path |> to_string(),
       started_at: now,
       segments: 0,
       healthy_segments: 0,
       meta: Map.new(opts || %{})
     }}
  end

  @impl true
  @spec metrics(t()) :: map()
  def metrics(%__MODULE__{} = s) do
    %{
      profile: :scalable,
      segments: %{produced: s.segments, healthy: s.healthy_segments},
      uptime_ms: System.system_time(:millisecond) - s.started_at
    }
  end

  # Optional helpers to simulate segment production for tests/dev flows later.
  @doc false
  @spec record_segment(t(), healthy :: boolean()) :: t()
  def record_segment(%__MODULE__{} = s, healthy? \\ true) do
    s
    |> Map.update!(:segments, &(&1 + 1))
    |> maybe_mark_healthy(healthy?)
  end

  defp maybe_mark_healthy(s, true), do: Map.update!(s, :healthy_segments, &(&1 + 1))
  defp maybe_mark_healthy(s, false), do: s
end
