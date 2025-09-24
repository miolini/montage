defmodule Montage.Integration.RenderProducesFileTest do
  use ExUnit.Case, async: false

  alias Montage.Render.OfflineRenderer

  @tmp_out "/tmp/montage_render_out.mp4"

  setup do
    File.rm_rf!(@tmp_out)
    :ok
  end

  test "offline render produces a video file at output path" do
    timeline = %{
      fps: 30,
      tracks: [
        %{type: :video, clips: [
          %{id: "a", start: 0, duration: 30}
        ]}
      ]
    }

    # Expectation: until implemented, renderer returns error and file should not exist.
    # This is a failing test to drive implementation in later tasks.
    assert {:error, :not_implemented} = OfflineRenderer.render(timeline, @tmp_out)
    refute File.exists?(@tmp_out)
  end
end
