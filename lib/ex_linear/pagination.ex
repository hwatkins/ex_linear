defmodule ExLinear.Pagination do
  @moduledoc """
  Helpers for cursor-based pagination (`nodes` + `pageInfo`) in Linear GraphQL responses.
  """

  @type page :: %{
          required(:nodes) => [term()],
          required(:page_info) => %{
            required(:has_next_page) => boolean(),
            required(:end_cursor) => String.t() | nil
          }
        }

  @spec all_pages((String.t() | nil -> {:ok, page()} | {:error, term()}), keyword()) ::
          {:ok, [term()]} | {:error, term()}
  def all_pages(fetch_page, opts \\ []) when is_function(fetch_page, 1) and is_list(opts) do
    max_pages = Keyword.get(opts, :max_pages, :infinity)
    do_all_pages(fetch_page, nil, [], 0, max_pages)
  end

  defp do_all_pages(_fetch_page, _cursor, acc, pages_seen, max_pages)
       when is_integer(max_pages) and max_pages >= 0 and pages_seen >= max_pages do
    {:ok, Enum.reverse(acc)}
  end

  defp do_all_pages(fetch_page, cursor, acc, pages_seen, max_pages) do
    case fetch_page.(cursor) do
      {:ok, %{nodes: nodes, page_info: %{has_next_page: true, end_cursor: next_cursor}}}
      when is_list(nodes) and is_binary(next_cursor) ->
        do_all_pages(
          fetch_page,
          next_cursor,
          Enum.reverse(nodes) ++ acc,
          pages_seen + 1,
          max_pages
        )

      {:ok, %{nodes: nodes, page_info: %{has_next_page: false}}} when is_list(nodes) ->
        {:ok, Enum.reverse(Enum.reverse(nodes) ++ acc)}

      {:ok, invalid_page} ->
        {:error, {:invalid_page_shape, invalid_page}}

      {:error, reason} ->
        {:error, reason}
    end
  end
end
