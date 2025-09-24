defmodule Montage.Integration.LiveBroadcastScalableProfileTest do
  use ExUnit.Case, async: true

  alias Montage.Live.Broadcaster

  test "start live broadcast with scalable profile reports healthy segments" do
    # In the future, this should start the stream and emit segment metrics.
    # For now, we expect a not_implemented error to drive implementation.
    assert {:error, :not_implemented} = Broadcaster.start(:scalable, output: :tmp)
  end
end
