defmodule Montage.Ext.AutomationProvider do
  @moduledoc """
  Behaviour for automation providers (stub for T016).
  """

  @callback generate(prompt :: term(), opts :: map()) :: {:ok, list()} | {:error, term}
end
