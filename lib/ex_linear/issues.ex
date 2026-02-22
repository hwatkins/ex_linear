defmodule ExLinear.Issues do
  @moduledoc """
  Issues resource wrappers.
  """

  alias ExLinear.Client
  alias ExLinear.Issue
  alias ExLinear.Pagination

  @list_query """
  query Issues($teamId: String!, $first: Int!, $after: String) {
    issues(
      first: $first
      after: $after
      filter: { team: { id: { eq: $teamId } } }
    ) {
      nodes {
        id
        identifier
        title
        description
        priority
        state {
          id
          name
        }
        team {
          id
          name
        }
      }
      pageInfo {
        hasNextPage
        endCursor
      }
    }
  }
  """

  @list_filtered_query """
  query Issues($teamId: String!, $first: Int!, $after: String, $filter: IssueFilter) {
    issues(
      first: $first
      after: $after
      filter: {
        team: { id: { eq: $teamId } }
        and: [$filter]
      }
    ) {
      nodes {
        id
        identifier
        title
        description
        priority
        state {
          id
          name
        }
        team {
          id
          name
        }
      }
      pageInfo {
        hasNextPage
        endCursor
      }
    }
  }
  """

  @get_query """
  query Issue($id: String!) {
    issue(id: $id) {
      id
      identifier
      title
      description
      priority
      state {
        id
        name
      }
      team {
        id
        name
      }
    }
  }
  """

  @create_mutation """
  mutation IssueCreate($input: IssueCreateInput!) {
    issueCreate(input: $input) {
      success
      issue {
        id
        identifier
        title
        description
        priority
        state {
          id
          name
        }
        team {
          id
          name
        }
      }
    }
  }
  """

  @update_mutation """
  mutation IssueUpdate($id: String!, $input: IssueUpdateInput!) {
    issueUpdate(id: $id, input: $input) {
      success
      issue {
        id
        identifier
        title
        description
        priority
        state {
          id
          name
        }
        team {
          id
          name
        }
      }
    }
  }
  """

  @archive_mutation """
  mutation IssueArchive($id: String!) {
    issueArchive(id: $id) {
      success
      issue {
        id
        identifier
        title
        description
        priority
        state {
          id
          name
        }
        team {
          id
          name
        }
      }
    }
  }
  """

  @search_query """
  query SearchIssues($query: String!, $first: Int!, $after: String) {
    issueSearch(query: $query, first: $first, after: $after) {
      nodes {
        id
        identifier
        title
        description
        priority
        state {
          id
          name
        }
        team {
          id
          name
        }
      }
      pageInfo {
        hasNextPage
        endCursor
      }
    }
  }
  """

  @spec list(Client.t(), String.t(), keyword()) :: {:ok, [Issue.t()]} | {:error, term()}
  def list(%Client{} = client, team_id, opts \\ []) when is_binary(team_id) and is_list(opts) do
    first = Keyword.get(opts, :first, 50)
    filter = opts |> Keyword.drop([:first]) |> build_filter()

    fetch_page = fn after_cursor ->
      base_variables = %{"teamId" => team_id, "first" => first, "after" => after_cursor}

      {query, variables} =
        if map_size(filter) == 0 do
          {@list_query, base_variables}
        else
          {@list_filtered_query, Map.put(base_variables, "filter", filter)}
        end

      with {:ok, data} <- Client.query(client, query, variables),
           do: to_page(data, "issues", &Issue.from_map/1)
    end

    Pagination.all_pages(fetch_page)
  end

  @spec get(Client.t(), String.t()) :: {:ok, Issue.t() | nil} | {:error, term()}
  def get(%Client{} = client, issue_id) when is_binary(issue_id) do
    with {:ok, data} <- Client.query(client, @get_query, %{"id" => issue_id}) do
      {:ok, data |> fetch_key(data_key("issue")) |> maybe_decode(&Issue.from_map/1)}
    end
  end

  @spec create(Client.t(), map()) :: {:ok, Issue.t() | nil} | {:error, term()}
  def create(%Client{} = client, input) when is_map(input) do
    variables = %{"input" => to_graphql_map(input)}

    with {:ok, data} <- Client.mutation(client, @create_mutation, variables) do
      {:ok, decode_mutation_issue(data, "issueCreate")}
    end
  end

  @spec update(Client.t(), String.t(), map()) :: {:ok, Issue.t() | nil} | {:error, term()}
  def update(%Client{} = client, issue_id, input) when is_binary(issue_id) and is_map(input) do
    variables = %{"id" => issue_id, "input" => to_graphql_map(input)}

    with {:ok, data} <- Client.mutation(client, @update_mutation, variables) do
      {:ok, decode_mutation_issue(data, "issueUpdate")}
    end
  end

  @spec archive(Client.t(), String.t()) :: {:ok, Issue.t() | nil} | {:error, term()}
  def archive(%Client{} = client, issue_id) when is_binary(issue_id) do
    with {:ok, data} <- Client.mutation(client, @archive_mutation, %{"id" => issue_id}) do
      {:ok, decode_mutation_issue(data, "issueArchive")}
    end
  end

  @spec search(Client.t(), String.t(), keyword()) :: {:ok, [Issue.t()]} | {:error, term()}
  def search(%Client{} = client, query_string, opts \\ [])
      when is_binary(query_string) and is_list(opts) do
    first = Keyword.get(opts, :first, 50)

    fetch_page = fn after_cursor ->
      variables = %{"query" => query_string, "first" => first, "after" => after_cursor}

      with {:ok, data} <- Client.query(client, @search_query, variables),
           do: to_page(data, "issueSearch", &Issue.from_map/1)
    end

    Pagination.all_pages(fetch_page)
  end

  defp decode_mutation_issue(data, root_key) when is_map(data) and is_binary(root_key) do
    data
    |> fetch_key(data_key(root_key))
    |> fetch_nested(data_key("issue"))
    |> maybe_decode(&Issue.from_map/1)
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

  defp build_filter(opts) when is_list(opts) do
    Enum.reduce(opts, %{}, fn {key, value}, acc ->
      normalized_value =
        case value do
          %{} = nested_map -> to_graphql_map(nested_map)
          list when is_list(list) -> Enum.map(list, &to_graphql_value/1)
          _ -> %{"eq" => value}
        end

      Map.put(acc, camelize_key(key), normalized_value)
    end)
  end

  defp to_graphql_map(map) when is_map(map) do
    Enum.reduce(map, %{}, fn {key, value}, acc ->
      Map.put(acc, camelize_key(key), to_graphql_value(value))
    end)
  end

  defp to_graphql_value(value) when is_map(value), do: to_graphql_map(value)
  defp to_graphql_value(value) when is_list(value), do: Enum.map(value, &to_graphql_value/1)
  defp to_graphql_value(value), do: value

  defp camelize_key(key) when is_atom(key), do: key |> Atom.to_string() |> camelize_key()

  defp camelize_key(key) when is_binary(key) do
    case String.split(key, "_") do
      [single] -> single
      [head | tail] -> head <> Enum.map_join(tail, &String.capitalize/1)
      _ -> key
    end
  end

  defp fetch_nested(nil, _key), do: nil
  defp fetch_nested(map, key) when is_map(map), do: fetch_key(map, key)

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
