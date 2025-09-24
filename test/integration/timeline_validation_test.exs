defmodule Montage.Integration.TimelineValidationTest do
  use ExUnit.Case, async: true

  alias Montage.Timeline.Validator

  describe "validate/1" do
    test "rejects negative clip duration" do
      timeline = %{
        fps: 30,
        tracks: [
          %{type: :video, clips: [
            %{id: "a", start: 0, duration: -10}
          ]}
        ]
      }

      assert {:error, errors} = Validator.validate(timeline)
      assert Enum.any?(List.wrap(errors), &String.contains?(&1, "negative"))
    end

    test "rejects overlapping clips within same track" do
      timeline = %{
        fps: 30,
        tracks: [
          %{type: :video, clips: [
            %{id: "a", start: 0, duration: 30},
            %{id: "b", start: 20, duration: 20}
          ]}
        ]
      }

      assert {:error, errors} = Validator.validate(timeline)
      assert Enum.any?(List.wrap(errors), &String.contains?(&1, "overlap"))
    end
  end
end
