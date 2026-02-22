defmodule ExLinear.Users do
  @moduledoc """
  Users resource wrappers.
  """

  alias ExLinear.Client
  alias ExLinear.Pagination
  alias ExLinear.User

  @viewer_query """
  query Viewer {
    viewer {
      id
      name
      email
      displayName
      active
    }
  }
  """

  @list_query """
  query Users($first: Int!, $after: String) {
    users(first: $first, after: $after) {
      nodes {
        id
        name
        email
        displayName
        active
      }
      pageInfo {
        hasNextPage
        endCursor
      }
    }
  }
  """

  @get_query """
  query User($id: String!) {
    user(id: $id) {
      id
      name
      email
      displayName
      active
    }
  }
  """

  @spec me(Client.t()) :: {:ok, User.t() | nil} | {:error, term()}
  def me(%Client{} = client) do
    with {:ok, data} <- Client.query(client, @viewer_query) do
      {:ok, data |> fetch_key(data_key("viewer")) |> maybe_decode(&User.from_map/1)}
    end
  end

  @spec list(Client.t(), keyword()) :: {:ok, [User.t()]} | {:error, term()}
  def list(%Client{} = client, opts \\ []) when is_list(opts) do
    first = Keyword.get(opts, :first, 50)

    fetch_page = fn after_cursor ->
      variables = %{"first" => first, "after" => after_cursor}

      with {:ok, data} <- Client.query(client, @list_query, variables),
           do: to_page(data, "users", &User.from_map/1)
    end

    Pagination.all_pages(fetch_page)
  end

  @spec get(Client.t(), String.t()) :: {:ok, User.t() | nil} | {:error, term()}
  def get(%Client{} = client, user_id) when is_binary(user_id) do
    with {:ok, data} <- Client.query(client, @get_query, %{"id" => user_id}) do
      {:ok, data |> fetch_key(data_key("user")) |> maybe_decode(&User.from_map/1)}
    end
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

  defp maybe_decode(nil, _decoder), do: nil
  defp maybe_decode(value, decoder) when is_function(decoder, 1), do: decoder.(value)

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
