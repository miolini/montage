defmodule Montage.Integration.ResumeRenderAfterFailureTest do
  use ExUnit.Case, async: false

  alias Montage.Render.OfflineRenderer

  @out "/tmp/montage_resume_out.mp4"

  setup do
    File.rm_rf!(@out)
    :ok
  end

  test "resume render after transient failure (idempotent frame retries)" do
    timeline = %{
      fps: 30,
      tracks: [
        %{type: :video, clips: [
          %{id: "a", start: 0, duration: 60}
        ]}
      ]
    }

    # First attempt: simulate a transient failure (future implementation will use :simulate option)
    assert {:error, :not_implemented} = OfflineRenderer.render(timeline, @out, simulate: :transient_error)

    # Resume attempt: expect not implemented for now; future should resume without reprocessing successful frames
    assert {:error, :not_implemented} = OfflineRenderer.render(timeline, @out, resume: true)

    refute File.exists?(@out)
  end
end
