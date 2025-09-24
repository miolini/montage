defmodule Montage.Ext.IngestSource do
  @moduledoc """
  Behaviour for ingest source extensions (stub for T016).
  """

  @callback start_link(opts :: map()) :: {:ok, pid()} | {:error, term}
  @callback info(source :: term()) :: map()
end
