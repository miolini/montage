defmodule DSLAstNormalizationTest do
  use ExUnit.Case, async: true

  @moduletag :dsl

  @moduledoc false

  test "normalizes timebase from seconds to frames and validates durations" do
    # Minimal stub AST compatible shape for now; tests assert the public API we will build
    ast = %{
      type: :timeline,
      fps: 60,
      duration_s: 2.5,
      scenes: [
        %{type: :scene, at_s: 0, duration_s: 1.0},
        %{type: :scene, at_s: 1.0, duration_s: 1.5}
      ]
    }

    # When we add Montage.DSL.AST.normalize/1 it should return frames and validate totals
    normalized =
      try do
        apply(Montage.DSL.AST, :normalize, [ast])
      rescue
        UndefinedFunctionError -> :not_implemented
      end

    case normalized do
      :not_implemented ->
        # Force a failing expectation to drive TDD until implementation exists
        flunk("Montage.DSL.AST.normalize/1 not implemented yet")

      %{fps: 60, duration_frames: 150, scenes: scenes} ->
        assert Enum.map(scenes, & &1.at_frame) == [0, 60]
        assert Enum.map(scenes, & &1.duration_frames) == [60, 90]

      other ->
        flunk("Unexpected normalize result: #{inspect(other)}")
    end
  end
end
