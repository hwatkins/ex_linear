defmodule ExLinear.WorkflowStatesTest do
  use ExUnit.Case, async: true

  alias ExLinear.Client
  alias ExLinear.WorkflowState
  alias ExLinear.WorkflowStates

  test "list/2 paginates and decodes workflow states for a team" do
    requester = fn opts ->
      query = get_in(opts, [:json, :query])
      variables = get_in(opts, [:json, :variables]) || %{}
      assert Map.get(variables, "teamId") == "team-1"

      case {String.contains?(query, "query WorkflowStates"), Map.get(variables, "after")} do
        {true, nil} ->
          {:ok,
           %{
             status: 200,
             body: %{
               "data" => %{
                 "workflowStates" => %{
                   "nodes" => [
                     %{
                       "id" => "ws-1",
                       "name" => "Todo",
                       "type" => "unstarted",
                       "position" => 1000.0,
                       "extra" => "x"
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
                 "workflowStates" => %{
                   "nodes" => [%{"id" => "ws-2", "name" => "In Progress", "type" => "started"}],
                   "pageInfo" => %{"hasNextPage" => false, "endCursor" => nil}
                 }
               }
             }
           }}
      end
    end

    client = Client.new("lin_api_test", requester: requester)

    assert {:ok, [%WorkflowState{} = state_1, %WorkflowState{} = state_2]} =
             WorkflowStates.list(client, "team-1")

    assert state_1.id == "ws-1"
    assert state_1.name == "Todo"
    assert state_1.type == "unstarted"
    assert state_1.__info__["extra"] == "x"
    assert state_2.id == "ws-2"
  end
end
