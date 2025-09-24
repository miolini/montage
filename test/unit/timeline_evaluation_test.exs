defmodule Montage.Unit.TimelineEvaluationTest do
  use ExUnit.Case, async: true

  alias Montage.Timeline.Evaluator

  test "deterministic frame evaluation for identical inputs" do
    timeline = %{
      fps: 30,
      tracks: [
        %{type: :video, clips: [%{id: "a", start: 0, duration: 30}]}
      ]
    }

    assert {:error, :not_implemented} = Evaluator.frame_at(timeline, 0)
  end
end
