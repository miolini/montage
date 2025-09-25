defmodule Montage.Perf.Tests do
  use ExUnit.Case, async: false

  alias Montage.Render.OfflineRenderer

  @tag timeout: 60_000
  test "offline render placeholder throughput within budget" do
    timeline = %{fps: 30, tracks: [%{clips: [%{id: "a", start: 0, duration: 60}]}]}

    t0 = System.monotonic_time(:millisecond)
    assert {:ok, _} = OfflineRenderer.render(timeline, "/tmp/out/perf_demo.mp4")
    t1 = System.monotonic_time(:millisecond)

    assert t1 - t0 < 2_000
  end
end
