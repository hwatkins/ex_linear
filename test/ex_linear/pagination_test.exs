defmodule ExLinear.PaginationTest do
  use ExUnit.Case, async: true

  alias ExLinear.Pagination

  test "all_pages/2 accumulates nodes across cursors" do
    fetch_page = fn
      nil ->
        {:ok,
         %{
           nodes: [%{"id" => "1"}, %{"id" => "2"}],
           page_info: %{has_next_page: true, end_cursor: "cursor-1"}
         }}

      "cursor-1" ->
        {:ok, %{nodes: [%{"id" => "3"}], page_info: %{has_next_page: false, end_cursor: nil}}}
    end

    assert {:ok, [%{"id" => "1"}, %{"id" => "2"}, %{"id" => "3"}]} =
             Pagination.all_pages(fetch_page)
  end

  test "all_pages/2 stops on fetch errors" do
    fetch_page = fn
      nil ->
        {:ok,
         %{nodes: [%{"id" => "1"}], page_info: %{has_next_page: true, end_cursor: "cursor-1"}}}

      "cursor-1" ->
        {:error, :rate_limited}
    end

    assert {:error, :rate_limited} = Pagination.all_pages(fetch_page)
  end
end
