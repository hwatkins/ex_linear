defmodule ExLinear.TeamsTest do
  use ExUnit.Case, async: true

  alias ExLinear.Client
  alias ExLinear.Team
  alias ExLinear.Teams

  test "list/2 paginates and decodes teams" do
    requester = fn opts ->
      query = get_in(opts, [:json, :query])
      variables = get_in(opts, [:json, :variables]) || %{}

      case {String.contains?(query, "query Teams"), Map.get(variables, "after")} do
        {true, nil} ->
          {:ok,
           %{
             status: 200,
             body: %{
               "data" => %{
                 "teams" => %{
                   "nodes" => [
                     %{"id" => "t-1", "name" => "Platform", "key" => "PLAT", "extra" => "x"}
                   ],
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
                 "teams" => %{
                   "nodes" => [%{"id" => "t-2", "name" => "Core", "key" => "CORE"}],
                   "pageInfo" => %{"hasNextPage" => false, "endCursor" => nil}
                 }
               }
             }
           }}
      end
    end

    client = Client.new("lin_api_test", requester: requester)

    assert {:ok, [%Team{} = team_1, %Team{} = team_2]} = Teams.list(client)
    assert team_1.id == "t-1"
    assert team_1.name == "Platform"
    assert team_1.key == "PLAT"
    assert team_1.__info__["extra"] == "x"
    assert team_2.id == "t-2"
  end

  test "get/2 decodes a single team" do
    requester = fn opts ->
      assert String.contains?(get_in(opts, [:json, :query]), "query Team")
      assert get_in(opts, [:json, :variables]) == %{"id" => "t-1"}

      {:ok,
       %{
         status: 200,
         body: %{"data" => %{"team" => %{"id" => "t-1", "name" => "Platform", "key" => "PLAT"}}}
       }}
    end

    client = Client.new("lin_api_test", requester: requester)

    assert {:ok, %Team{} = team} = Teams.get(client, "t-1")
    assert team.id == "t-1"
    assert team.name == "Platform"
    assert team.key == "PLAT"
  end
end
