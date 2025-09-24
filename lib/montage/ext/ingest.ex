defmodule Montage.Ext.Ingest do
  @moduledoc """
  Ingest extension facade (stub for T011).

  Intended to attach external live sources (e.g., RTMP/SRT/devices) and expose
  them as inputs to timelines. This stub returns a not_implemented error to
  drive tests-first development.
  """

  @type protocol :: :rtmp | :srt | :device | atom()
  @type options :: map()
  @type source_id :: term()

  @spec attach_source(protocol, options) :: {:ok, %{id: source_id}} | {:error, term}
  def attach_source(_protocol, _opts) do
    {:error, :not_implemented}
  end
end
