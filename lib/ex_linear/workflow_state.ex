defmodule ExLinear.WorkflowState do
  @moduledoc """
  Typed Workflow State resource.
  """

  @type t :: %__MODULE__{
          __info__: map(),
          id: String.t() | nil,
          name: String.t() | nil,
          type: String.t() | nil,
          position: number() | nil
        }

  defstruct [:__info__, :id, :name, :type, :position]

  @spec from_map(map()) :: t()
  def from_map(data) when is_map(data) do
    %__MODULE__{
      __info__: unknown_fields(data, ["id", "name", "type", "position"]),
      id: get(data, "id"),
      name: get(data, "name"),
      type: get(data, "type"),
      position: get(data, "position")
    }
  end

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
