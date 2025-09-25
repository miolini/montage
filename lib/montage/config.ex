defmodule Montage.Config do
  @moduledoc """
  Configuration and secret management scaffolding for Montage.

  Precedence:
  1. Application env (config/runtime.exs, config/config.exs, or Application.put_env)
  2. System environment variables (MONTAGE_*)
  3. Provided default

  Keys can be atoms (e.g., :ingest_url) or nested paths (e.g., [:live, :scalable, :output]).
  Environment variable names derive from the path: e.g., [:live, :scalable, :output] ->
  MONTAGE_LIVE_SCALABLE_OUTPUT
  """

  @app :montage

  @type key_path :: atom | [atom]

  @doc """
  Get a config value with fallback to ENV and default.
  """
  @spec get(key_path, any) :: any
  def get(key, default \\ nil) do
    case coalesce(app_env(key), sys_env(key)) do
      nil -> default
      v -> v
    end
  end

  @doc """
  Fetch a config value or raise.
  """
  @spec fetch!(key_path) :: any
  def fetch!(key) do
    case get(key, :__missing__) do
      :__missing__ -> raise KeyError, message: "Missing config for #{inspect(key)}"
      v -> v
    end
  end

  @doc """
  Get an integer config, parsing from string if necessary.
  """
  @spec get_int(key_path, integer) :: integer
  def get_int(key, default \\ 0) do
    case get(key, default) do
      v when is_integer(v) -> v
      v when is_binary(v) ->
        case Integer.parse(v) do
          {i, _} -> i
          :error -> default
        end
      _ -> default
    end
  end

  @doc """
  Get a boolean config. Accepts true/false, "true"/"false", "1"/"0", "yes"/"no".
  """
  @spec get_bool(key_path, boolean) :: boolean
  def get_bool(key, default \\ false) do
    case get(key, default) do
      v when is_boolean(v) -> v
      v when is_binary(v) ->
        case String.downcase(String.trim(v)) do
          "true" -> true
          "1" -> true
          "yes" -> true
          "y" -> true
          "false" -> false
          "0" -> false
          "no" -> false
          "n" -> false
          _ -> default
        end
      _ -> default
    end
  end

  @doc """
  Get a list config, splitting strings by separator (default ",").
  """
  @spec get_list(key_path, [String.t()], String.t()) :: [String.t()]
  def get_list(key, default \\ [], sep \\ ",") do
    case get(key, default) do
      v when is_list(v) -> v
      v when is_binary(v) ->
        v
        |> String.split(sep)
        |> Enum.map(&String.trim/1)
        |> Enum.reject(&(&1 == ""))
      _ -> default
    end
  end

  @doc """
  Put a value into the application env at runtime (does not persist to files).
  """
  @spec put(key_path, any) :: :ok
  def put(key, value) when is_atom(key) do
    Application.put_env(@app, key, value)
  end

  def put(path, value) when is_list(path) do
    [root | rest] = path
    current = Application.get_env(@app, root) || %{}
    updated = put_in(convert_to_access(current), access_path(rest), value)
    Application.put_env(@app, root, updated)
  end

  # Helpers

  defp app_env(key) when is_atom(key), do: Application.get_env(@app, key)
  defp app_env(path) when is_list(path) do
    [root | rest] = path
    case Application.get_env(@app, root) do
      nil -> nil
      data -> get_in(convert_to_access(data), access_path(rest))
    end
  end

  defp sys_env(key) when is_atom(key), do: System.get_env(env_name([key]))
  defp sys_env(path) when is_list(path), do: System.get_env(env_name(path))

  defp env_name(path) do
    parts = Enum.map(path, &Atom.to_string/1)
    "MONTAGE_" <> (parts |> Enum.map(&String.upcase/1) |> Enum.join("_"))
  end

  defp coalesce(nil, nil), do: nil
  defp coalesce(v, nil), do: v
  defp coalesce(nil, v), do: v
  defp coalesce(v, _), do: v

  # Allow get_in/put_in on both maps and keyword lists
  defp convert_to_access(data) when is_map(data), do: data
  defp convert_to_access(data) when is_list(data) do
    data |> Enum.into(%{})
  end

  defp access_path(rest) do
    Enum.map(rest, fn k -> Access.key(k) end)
  end
end
