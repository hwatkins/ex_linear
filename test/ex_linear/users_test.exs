defmodule ExLinear.UsersTest do
  use ExUnit.Case, async: true

  alias ExLinear.Client
  alias ExLinear.User
  alias ExLinear.Users

  test "me/1 decodes viewer" do
    requester = fn opts ->
      assert String.contains?(get_in(opts, [:json, :query]), "query Viewer")

      {:ok,
       %{
         status: 200,
         body: %{
           "data" => %{
             "viewer" => %{
               "id" => "u-1",
               "name" => "Alex",
               "email" => "alex@example.com",
               "active" => true
             }
           }
         }
       }}
    end

    client = Client.new("lin_api_test", requester: requester)

    assert {:ok, %User{} = user} = Users.me(client)
    assert user.id == "u-1"
    assert user.email == "alex@example.com"
    assert user.active
  end

  test "list/2 paginates users" do
    requester = fn opts ->
      query = get_in(opts, [:json, :query])
      variables = get_in(opts, [:json, :variables]) || %{}

      case {String.contains?(query, "query Users"), Map.get(variables, "after")} do
        {true, nil} ->
          {:ok,
           %{
             status: 200,
             body: %{
               "data" => %{
                 "users" => %{
                   "nodes" => [%{"id" => "u-1", "name" => "Alex", "email" => "alex@example.com"}],
                   "pageInfo" => %{"hasNextPage" => true, "endCursor" => "cursor-1"}
                 }
               }
             }
           }}

        {true, "cursor-1"} ->
          {:ok,
           %{
             status: 200,
             body: %{
               "data" => %{
                 "users" => %{
                   "nodes" => [%{"id" => "u-2", "name" => "Pat", "email" => "pat@example.com"}],
                   "pageInfo" => %{"hasNextPage" => false, "endCursor" => nil}
                 }
               }
             }
           }}
      end
    end

    client = Client.new("lin_api_test", requester: requester)

    assert {:ok, [%User{id: "u-1"}, %User{id: "u-2"}]} = Users.list(client)
  end

  test "get/2 decodes a user" do
    requester = fn opts ->
      assert String.contains?(get_in(opts, [:json, :query]), "query User")
      assert get_in(opts, [:json, :variables]) == %{"id" => "u-1"}

      {:ok, %{status: 200, body: %{"data" => %{"user" => %{"id" => "u-1", "name" => "Alex"}}}}}
    end

    client = Client.new("lin_api_test", requester: requester)

    assert {:ok, %User{} = user} = Users.get(client, "u-1")
    assert user.id == "u-1"
    assert user.name == "Alex"
  end
end
