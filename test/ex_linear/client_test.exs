defmodule ExLinear.ClientTest do
  use ExUnit.Case, async: true

  alias ExLinear.Client
  alias ExLinear.Error

  test "query/3 posts GraphQL payload and returns data" do
    parent = self()
    query = "query Viewer { viewer { id } }"

    requester = fn opts ->
      send(parent, {:request, opts})
      {:ok, %{status: 200, body: %{"data" => %{"viewer" => %{"id" => "user-1"}}}}}
    end

    client = Client.new("lin_api_test", requester: requester)

    assert {:ok, %{"viewer" => %{"id" => "user-1"}}} = Client.query(client, query)

    assert_received {:request, opts}
    assert opts[:method] == :post
    assert opts[:url] == "https://api.linear.app/graphql"
    assert opts[:json] == %{query: query, variables: %{}}
    assert Map.new(opts[:headers])["authorization"] == "lin_api_test"
  end

  test "mutation/3 supports bearer auth mode" do
    parent = self()
    mutation = "mutation ArchiveIssue($id: String!) { issueArchive(id: $id) { success } }"

    requester = fn opts ->
      send(parent, {:request, opts})
      {:ok, %{status: 200, body: %{"data" => %{"issueArchive" => %{"success" => true}}}}}
    end

    client = Client.new("oauth_token", auth_type: :bearer, requester: requester)

    assert {:ok, %{"issueArchive" => %{"success" => true}}} =
             Client.mutation(client, mutation, %{"id" => "ISS-123"})

    assert_received {:request, opts}
    assert Map.new(opts[:headers])["authorization"] == "Bearer oauth_token"
  end

  test "query/3 normalizes GraphQL errors" do
    requester = fn _opts ->
      {:ok,
       %{
         status: 200,
         body: %{
           "errors" => [
             %{
               "message" => "Forbidden",
               "path" => ["issue"],
               "extensions" => %{"code" => "FORBIDDEN"}
             }
           ]
         }
       }}
    end

    client = Client.new("lin_api_test", requester: requester)

    assert {:error, %Error{} = error} = Client.query(client, "query { issue(id: \"1\") { id } }")
    assert error.type == :graphql
    assert error.message == "Forbidden"
    assert error.path == ["issue"]
    assert error.extensions == %{"code" => "FORBIDDEN"}
  end

  test "query/3 maps non-2xx to http errors" do
    requester = fn _opts -> {:ok, %{status: 500, body: %{"error" => "boom"}}} end
    client = Client.new("lin_api_test", requester: requester)

    assert {:error, %Error{} = error} = Client.query(client, "query { viewer { id } }")
    assert error.type == :http
    assert error.status == 500
    assert error.body == %{"error" => "boom"}
  end

  test "query/3 retries once for 429 with Retry-After header" do
    parent = self()

    requester = fn _opts ->
      attempt = Process.get(:client_retry_attempt, 0)
      Process.put(:client_retry_attempt, attempt + 1)

      if attempt == 0 do
        {:ok, %{status: 429, headers: [{"retry-after", "2"}], body: %{"error" => "rate_limited"}}}
      else
        {:ok, %{status: 200, body: %{"data" => %{"viewer" => %{"id" => "user-1"}}}}}
      end
    end

    sleep_fn = fn ms -> send(parent, {:slept, ms}) end
    client = Client.new("lin_api_test", requester: requester, sleep_fn: sleep_fn, max_retries: 1)

    assert {:ok, %{"viewer" => %{"id" => "user-1"}}} =
             Client.query(client, "query { viewer { id } }")

    assert_received {:slept, 2000}
  end

  test "query/3 maps requester failures to request_failure errors" do
    requester = fn _opts -> {:error, :econnrefused} end
    client = Client.new("lin_api_test", requester: requester)

    assert {:error, %Error{} = error} = Client.query(client, "query { viewer { id } }")
    assert error.type == :request_failure
    assert error.reason == :econnrefused
  end
end
