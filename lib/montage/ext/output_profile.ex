defmodule Montage.Ext.OutputProfile do
  @moduledoc """
  Behaviour for output profile extensions (stub for T016).
  """

  @callback start(output_path :: Path.t(), opts :: map()) :: {:ok, term()} | {:error, term}
  @callback metrics(session :: term()) :: map()
end
