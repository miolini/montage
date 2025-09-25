defmodule FinancialTVExampleRendersTest do
  use ExUnit.Case

  @moduletag :integration

  defp backend_available?() do
    Application.get_env(:montage, :drawing_backend, :none) != :none
  end

  @tag :skip_when_backend_missing
  test "renders a valid output for the financial_tv example (skips if 2D backend unavailable)", ctx do
    if not backend_available?() do
      IO.puts("[warn] 2D drawing backend not configured, skipping render test")
      assert true
      :ok
    else
      # Example timeline path we will create in later tasks
      example_path = "/Users/mio/work/montage/examples/financial_tv/timeline.exs"
      assert File.exists?(example_path),
             "Example timeline not found at #{example_path}; create it in T010"

      # Load DSL script by evaluating file (it should return a compiled plan or AST)
      {timeline_or_ast, _binding} = Code.eval_file(example_path)

      # Accept either AST -> compile, or precompiled plan
      plan =
        case timeline_or_ast do
          %{instructions: _} = compiled -> compiled
          ast ->
            try do
              apply(Montage.DSL.Compiler, :compile, [ast])
            rescue
              UndefinedFunctionError -> flunk("Montage.DSL.Compiler.compile/1 not implemented yet")
            end
        end

      tmp = System.tmp_dir!()
      out = Path.join(tmp, "financial_tv_smoke.mp4")

      case Montage.Render.OfflineRenderer.render(plan, out, retries: 0) do
        {:ok, ^out} ->
          assert File.exists?(out)
        {:error, reason} -> flunk("render failed: #{inspect(reason)}")
      end
    end
  end
end
