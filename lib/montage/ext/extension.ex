defmodule Montage.Ext.Extension do
  @moduledoc """
  Base extension behaviour (stub for T016).

  Extensions provide capabilities, identify themselves, and may initialize
  internal state. Concrete extension types (ingest, automation, output) will
  also implement their specific behaviours.
  """

  @callback name() :: String.t()
  @callback version() :: String.t()
  @callback capabilities() :: [atom()]
  @callback init(opts :: map()) :: {:ok, state :: term()} | {:error, term()}
end
