defmodule Montage.Project.TemplateCatalog do
  @moduledoc """
  Catalog of project templates available under the repository's `examples/` directory.

  Provides functions to list available templates and describe a specific template.
  """

  @examples_dir Path.expand("../../../examples", __DIR__)

  @type template_id :: String.t()
  @type template_info :: %{id: template_id, path: String.t(), description: String.t()}

  @doc """
  Lists available templates.

  Returns a list of maps with id and absolute path. Description is not loaded here for speed.
  """
  @spec list() :: [map()]
  def list do
    case File.dir?(@examples_dir) do
      true ->
        @examples_dir
        |> File.ls!()
        |> Enum.filter(fn entry -> File.dir?(Path.join(@examples_dir, entry)) end)
        |> Enum.map(fn id -> %{id: id, path: Path.join(@examples_dir, id)} end)
      false ->
        []
    end
  end

  @doc """
  Describes a template by id.

  Loads a short description from README.md first line if present.
  """
  @spec describe(template_id) :: template_info | {:error, :not_found}
  def describe(id) when is_binary(id) do
    path = Path.join(@examples_dir, id)

    if File.dir?(path) do
      readme_line =
        path
        |> Path.join("README.md")
        |> read_first_line()

      desc =
        case File.exists?(Path.join(path, "timeline.exs")) do
          true -> String.trim(readme_line <> " — includes timeline.exs")
          false -> readme_line
        end

      %{id: id, path: path, description: desc}
    else
      {:error, :not_found}
    end
  end

  defp read_first_line(file) do
    with true <- File.exists?(file),
         {:ok, content} <- File.read(file),
         [first | _] <- String.split(content, "\n", parts: 2) do
      String.trim(first)
    else
      _ -> ""
    end
  end
end
