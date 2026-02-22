defmodule ExLinear.WorkflowStates do
  @moduledoc """
  Workflow states resource wrappers.
  """

  alias ExLinear.Client
  alias ExLinear.Pagination
  alias ExLinear.WorkflowState

  @list_query """
  query WorkflowStates($teamId: String!, $first: Int!, $after: String) {
    workflowStates(
      first: $first
      after: $after
      filter: { team: { id: { eq: $teamId } } }
    ) {
      nodes {
        id
        name
        type
        position
      }
      pageInfo {
        hasNextPage
        endCursor
      }
    }
  }
  """

  @spec list(Client.t(), String.t(), keyword()) :: {:ok, [WorkflowState.t()]} | {:error, term()}
  def list(%Client{} = client, team_id, opts \\ []) when is_binary(team_id) and is_list(opts) do
    first = Keyword.get(opts, :first, 50)

    fetch_page = fn after_cursor ->
      variables = %{"teamId" => team_id, "first" => first, "after" => after_cursor}

      with {:ok, data} <- Client.query(client, @list_query, variables),
           do: to_page(data, "workflowStates", &WorkflowState.from_map/1)
    end

    Pagination.all_pages(fetch_page)
  end

  defp to_page(data, connection_key, decoder) when is_map(data) and is_function(decoder, 1) do
    with %{} = connection <- fetch_key(data, data_key(connection_key)),
         nodes when is_list(nodes) <- fetch_key(connection, data_key("nodes")),
         %{} = page_info <- fetch_key(connection, data_key("pageInfo")),
         has_next when is_boolean(has_next) <- fetch_key(page_info, data_key("hasNextPage")) do
      {:ok,
       %{
         nodes: Enum.map(nodes, decoder),
         page_info: %{
           has_next_page: has_next,
           end_cursor: fetch_key(page_info, data_key("endCursor"))
         }
       }}
    else
      _ -> {:error, {:invalid_response_shape, connection_key}}
    end
  end

  defp fetch_key(map, key) do
    atom_key = String.to_atom(key)

    cond do
      Map.has_key?(map, key) -> Map.get(map, key)
      Map.has_key?(map, atom_key) -> Map.get(map, atom_key)
      true -> nil
    end
  end

  defp data_key(key) when is_binary(key), do: key
end
