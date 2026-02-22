defmodule ExLinear.IssuesTest do
  use ExUnit.Case, async: true

  alias ExLinear.Client
  alias ExLinear.Issue
  alias ExLinear.Issues

  test "list/3 paginates issues for team and forwards filters" do
    requester = fn opts ->
      query = get_in(opts, [:json, :query])
      variables = get_in(opts, [:json, :variables]) || %{}
      assert Map.get(variables, "teamId") == "team-1"

      filter = Map.get(variables, "filter")
      assert is_map(filter)
      assert get_in(filter, ["priority", "eq"]) == 1

      case {String.contains?(query, "query Issues"), Map.get(variables, "after")} do
        {true, nil} ->
          {:ok,
           %{
             status: 200,
             body: %{
               "data" => %{
                 "issues" => %{
                   "nodes" => [
                     %{
                       "id" => "issue-1",
                       "identifier" => "ENG-1",
                       "title" => "First issue",
                       "priority" => 1,
                       "state" => %{"id" => "ws-1", "name" => "Todo"},
                       "team" => %{"id" => "team-1", "name" => "Platform"}
                     }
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
                 "issues" => %{
                   "nodes" => [
                     %{"id" => "issue-2", "identifier" => "ENG-2", "title" => "Second issue"}
                   ],
                   "pageInfo" => %{"hasNextPage" => false, "endCursor" => nil}
                 }
               }
             }
           }}
      end
    end

    client = Client.new("lin_api_test", requester: requester)

    assert {:ok, [%Issue{id: "issue-1"}, %Issue{id: "issue-2"}]} =
             Issues.list(client, "team-1", priority: 1)
  end

  test "get/2 decodes a single issue" do
    requester = fn opts ->
      assert String.contains?(get_in(opts, [:json, :query]), "query Issue")
      assert get_in(opts, [:json, :variables]) == %{"id" => "issue-1"}

      {:ok,
       %{
         status: 200,
         body: %{
           "data" => %{
             "issue" => %{"id" => "issue-1", "identifier" => "ENG-1", "title" => "First issue"}
           }
         }
       }}
    end

    client = Client.new("lin_api_test", requester: requester)

    assert {:ok, %Issue{} = issue} = Issues.get(client, "issue-1")
    assert issue.id == "issue-1"
    assert issue.identifier == "ENG-1"
  end

  test "create/2 sends mutation input and returns created issue" do
    requester = fn opts ->
      assert String.contains?(get_in(opts, [:json, :query]), "mutation IssueCreate")

      assert get_in(opts, [:json, :variables, "input"]) == %{
               "title" => "New issue",
               "teamId" => "team-1"
             }

      {:ok,
       %{
         status: 200,
         body: %{
           "data" => %{
             "issueCreate" => %{
               "success" => true,
               "issue" => %{"id" => "issue-3", "identifier" => "ENG-3", "title" => "New issue"}
             }
           }
         }
       }}
    end

    client = Client.new("lin_api_test", requester: requester)

    assert {:ok, %Issue{id: "issue-3"}} =
             Issues.create(client, %{title: "New issue", team_id: "team-1"})
  end

  test "update/3 sends issueUpdate mutation and returns updated issue" do
    requester = fn opts ->
      assert String.contains?(get_in(opts, [:json, :query]), "mutation IssueUpdate")

      assert get_in(opts, [:json, :variables, "id"]) == "issue-1"
      assert get_in(opts, [:json, :variables, "input"]) == %{"stateId" => "ws-2"}

      {:ok,
       %{
         status: 200,
         body: %{
           "data" => %{
             "issueUpdate" => %{
               "success" => true,
               "issue" => %{"id" => "issue-1", "identifier" => "ENG-1", "title" => "First issue"}
             }
           }
         }
       }}
    end

    client = Client.new("lin_api_test", requester: requester)

    assert {:ok, %Issue{id: "issue-1"}} =
             Issues.update(client, "issue-1", %{state_id: "ws-2"})
  end

  test "archive/2 sends issueArchive mutation and returns updated issue" do
    requester = fn opts ->
      assert String.contains?(get_in(opts, [:json, :query]), "mutation IssueArchive")
      assert get_in(opts, [:json, :variables, "id"]) == "issue-1"

      {:ok,
       %{
         status: 200,
         body: %{
           "data" => %{
             "issueArchive" => %{
               "success" => true,
               "issue" => %{"id" => "issue-1", "identifier" => "ENG-1", "title" => "First issue"}
             }
           }
         }
       }}
    end

    client = Client.new("lin_api_test", requester: requester)

    assert {:ok, %Issue{id: "issue-1"}} = Issues.archive(client, "issue-1")
  end

  test "search/2 returns issues for query string" do
    requester = fn opts ->
      assert String.contains?(get_in(opts, [:json, :query]), "query SearchIssues")
      assert get_in(opts, [:json, :variables, "query"]) == "database"

      {:ok,
       %{
         status: 200,
         body: %{
           "data" => %{
             "issueSearch" => %{
               "nodes" => [
                 %{"id" => "issue-8", "identifier" => "ENG-8", "title" => "Fix DB lock"}
               ],
               "pageInfo" => %{"hasNextPage" => false, "endCursor" => nil}
             }
           }
         }
       }}
    end

    client = Client.new("lin_api_test", requester: requester)

    assert {:ok, [%Issue{id: "issue-8"}]} = Issues.search(client, "database")
  end
end
