defmodule Mix.Tasks.Montage.New do
  use Mix.Task

  @shortdoc "Create a new Montage video project from a template (skeleton)"
  @moduledoc """
  Creates a new Montage project directory with a minimal Mix project scaffold.

  Usage:
      mix montage.new PATH [--template basic]

  Options:
    --template, -t   Template id to base the project on (listed by TemplateCatalog)
  """

  alias Montage.Project.TemplateCatalog

  @impl Mix.Task
  def run(args) do
    Mix.Task.clear()

    {opts, positional, _} = OptionParser.parse(args, switches: [template: :string], aliases: [t: :template])
    template = opts[:template] || "basic"

    case positional do
      [target_path | _] ->
        target = Path.expand(target_path)
        ensure_template_visible(template)
        create_project!(target, template)
        Mix.shell().info([:green, "Created Montage project at ", target])
      _ ->
        Mix.raise("Usage: mix montage.new PATH [--template basic]")
    end
  end

  defp ensure_template_visible(template) do
    case TemplateCatalog.describe(template) do
      %{id: ^template} -> :ok
      {:error, :not_found} ->
        Mix.shell().info([:yellow, "Warning: template '", template, "' not found in catalog; using minimal scaffold."])
    end
  end

  defp create_project!(target, template) do
    File.mkdir_p!(target)
    write_mix_exs!(target, app_name_from_path(target))
    write_readme!(target, template)
    File.mkdir_p!(Path.join(target, "lib"))
  end

  defp write_mix_exs!(target, app) do
    mod = Macro.camelize(to_string(app))

    contents = """
    defmodule #{mod}.MixProject do
      use Mix.Project

      def project do
        [
          app: :#{app},
          version: "0.1.0",
          elixir: "~> 1.15",
          start_permanent: Mix.env() == :prod,
          deps: deps()
        ]
      end

      def application do
        [extra_applications: [:logger]]
      end

      defp deps do
        []
      end
    end
    """

    File.write!(Path.join(target, "mix.exs"), contents)
  end

  defp write_readme!(target, template) do
    File.write!(Path.join(target, "README.md"), "# Montage Project\n\nGenerated with template: #{template}\n")
  end

  defp app_name_from_path(path) do
    path
    |> Path.basename()
    |> String.downcase()
    |> String.replace(~r/[^a-z0-9_]/, "_")
    |> String.trim("_")
    |> String.to_atom()
  end
end
