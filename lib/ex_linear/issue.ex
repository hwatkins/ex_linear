defmodule ExLinear.Issue do
  @moduledoc """
  Typed Issue resource.
  """

  @type t :: %__MODULE__{
          __info__: map(),
          id: String.t() | nil,
          identifier: String.t() | nil,
          title: String.t() | nil,
          description: String.t() | nil,
          priority: integer() | nil,
          state_id: String.t() | nil,
          state_name: String.t() | nil,
          team_id: String.t() | nil,
          team_name: String.t() | nil
        }

  defstruct [
    :__info__,
    :id,
    :identifier,
    :title,
    :description,
    :priority,
    :state_id,
    :state_name,
    :team_id,
    :team_name
  ]

  @spec from_map(map()) :: t()
  def from_map(data) when is_map(data) do
    state = get(data, "state")
    team = get(data, "team")

    %__MODULE__{
      __info__:
        unknown_fields(data, [
          "id",
          "identifier",
          "title",
          "description",
          "priority",
          "state",
          "team"
        ]),
      id: get(data, "id"),
      identifier: get(data, "identifier"),
      title: get(data, "title"),
      description: get(data, "description"),
      priority: get(data, "priority"),
      state_id: nested(state, "id"),
      state_name: nested(state, "name"),
      team_id: nested(team, "id"),
      team_name: nested(team, "name")
    }
  end

  defp nested(map, key) when is_map(map), do: get(map, key)
  defp nested(_, _), do: nil

  defp get(map, key) do
    atom_key = String.to_atom(key)

    cond do
      Map.has_key?(map, key) -> Map.get(map, key)
      Map.has_key?(map, atom_key) -> Map.get(map, atom_key)
      true -> nil
    end
  end

  defp unknown_fields(data, keys) do
    atom_keys = Enum.map(keys, &String.to_atom/1)
    Map.drop(data, keys ++ atom_keys)
  end
end
