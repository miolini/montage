defmodule Montage.Integration.LiveUpdateTimelineTest do
  use ExUnit.Case, async: true

  alias Montage.Live.Broadcaster

  test "live timeline update applies without interruption (semantics TBD)" do
    # Future: start a live session, then apply a timeline update (overlay/title change)
    # Expectation TBD (hot-swap vs seamless). For now, ensure API surface exists.
    assert {:error, :not_implemented} = Broadcaster.start(:scalable, output: :tmp)
    # When update API exists, we will assert no interruption and state consistency.
  end
end
