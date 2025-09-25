defmodule Montage.Unit.TimelineValidatorEdgeCasesTest do
  use ExUnit.Case, async: true

  alias Montage.Timeline.Validator

  test "invalid structure returns error" do
    assert {:error, _} = Validator.validate(%{})
    assert {:error, _} = Validator.validate(%{tracks: :oops})
    assert {:error, _} = Validator.validate(nil)
  end

  test "zero and positive durations are allowed; negative rejected" do
    tl = %{tracks: [%{clips: [%{id: "a", start: 0, duration: 0}, %{id: "b", start: 1, duration: 2}]}]}
    assert :ok = Validator.validate(tl)

    bad = %{tracks: [%{clips: [%{id: "c", start: 0, duration: -1}]}]}
    assert {:error, errs} = Validator.validate(bad)
    assert Enum.any?(errs, &String.contains?(&1, "negative duration"))
  end

  test "overlap detection with missing ids and default starts" do
    tl = %{tracks: [%{clips: [%{duration: 2}, %{start: 1, duration: 2}]}]}
    assert {:error, errs} = Validator.validate(tl)
    assert Enum.any?(errs, &String.contains?(&1, "overlap"))
  end

  test "no overlap for adjacent clips" do
    tl = %{tracks: [%{clips: [%{id: "a", start: 0, duration: 2}, %{id: "b", start: 2, duration: 2}]}]}
    assert :ok = Validator.validate(tl)
  end
end
