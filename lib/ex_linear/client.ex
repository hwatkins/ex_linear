defmodule ExLinear.Client do
  @moduledoc """
  Core Linear GraphQL HTTP client.
  """

  alias ExLinear.Error

  @default_base_url "https://api.linear.app/graphql"
  @default_max_retries 1

  @type auth_type :: :api_key | :bearer
  @type requester :: (keyword() -> {:ok, map()} | {:error, term()})
  @type sleep_fn :: (non_neg_integer() -> any())

  @type t :: %__MODULE__{
          token: String.t() | nil,
          auth_type: auth_type(),
          base_url: String.t(),
          requester: requester(),
          sleep_fn: sleep_fn(),
          max_retries: non_neg_integer()
        }

  defstruct token: nil,
            auth_type: :api_key,
            base_url: @default_base_url,
            requester: &Req.request/1,
            sleep_fn: &Process.sleep/1,
            max_retries: @default_max_retries

  @spec new(String.t() | nil, keyword()) :: t()
  def new(token \\ nil, opts \\ []) do
    configured_token = Application.get_env(:ex_linear, :token)

    %__MODULE__{
      token: token || Keyword.get(opts, :token, configured_token),
      auth_type:
        Keyword.get(opts, :auth_type, Application.get_env(:ex_linear, :auth_type, :api_key)),
      base_url:
        Keyword.get(
          opts,
          :base_url,
          Application.get_env(:ex_linear, :base_url, @default_base_url)
        ),
      requester: Keyword.get(opts, :requester, &Req.request/1),
      sleep_fn: Keyword.get(opts, :sleep_fn, &Process.sleep/1),
      max_retries: Keyword.get(opts, :max_retries, @default_max_retries)
    }
  end

  @spec query(t(), String.t(), map()) :: {:ok, map() | nil} | {:error, Error.t()}
  def query(%__MODULE__{} = client, query_string, variables \\ %{})
      when is_binary(query_string) and is_map(variables) do
    do_graphql_request(client, query_string, variables)
  end

  @spec mutation(t(), String.t(), map()) :: {:ok, map() | nil} | {:error, Error.t()}
  def mutation(%__MODULE__{} = client, query_string, variables \\ %{})
      when is_binary(query_string) and is_map(variables) do
    do_graphql_request(client, query_string, variables)
  end

  defp do_graphql_request(client, query_string, variables) do
    with {:ok, token} <- require_token(client.token) do
      request_opts = [
        method: :post,
        url: client.base_url,
        json: %{query: query_string, variables: variables},
        headers: request_headers(client.auth_type, token)
      ]

      do_request(client, request_opts, 0)
    end
  end

  defp do_request(client, request_opts, attempt) do
    case client.requester.(request_opts) do
      {:ok, %{status: 429} = response} when attempt < client.max_retries ->
        client.sleep_fn.(retry_after_ms(response))
        do_request(client, request_opts, attempt + 1)

      {:ok, %{status: status, body: body}} when status in 200..299 ->
        decode_success(body)

      {:ok, %{status: status, body: body}} ->
        {:error, Error.http(status, decode_body(body))}

      {:error, reason} ->
        {:error, Error.request_failure(reason)}
    end
  end

  defp decode_success(body) do
    decoded = decode_body(body)

    cond do
      has_graphql_errors?(decoded) ->
        {:error, Error.graphql(graphql_errors(decoded))}

      is_map(decoded) and Map.has_key?(decoded, "data") ->
        {:ok, decoded["data"]}

      is_map(decoded) and Map.has_key?(decoded, :data) ->
        {:ok, decoded[:data]}

      true ->
        {:error, Error.request_failure({:unexpected_response, decoded})}
    end
  end

  defp request_headers(:api_key, token) do
    [
      {"content-type", "application/json"},
      {"accept", "application/json"},
      {"authorization", token}
    ]
  end

  defp request_headers(:bearer, token) do
    [
      {"content-type", "application/json"},
      {"accept", "application/json"},
      {"authorization", "Bearer #{token}"}
    ]
  end

  defp require_token(token) when is_binary(token) and token != "", do: {:ok, token}
  defp require_token(_), do: {:error, Error.request_failure(:missing_token)}

  defp has_graphql_errors?(%{"errors" => errors}) when is_list(errors) and errors != [], do: true
  defp has_graphql_errors?(%{errors: errors}) when is_list(errors) and errors != [], do: true
  defp has_graphql_errors?(_), do: false

  defp graphql_errors(%{"errors" => errors}) when is_list(errors), do: errors
  defp graphql_errors(%{errors: errors}) when is_list(errors), do: errors
  defp graphql_errors(_), do: []

  defp decode_body(body) when is_binary(body) do
    case Jason.decode(body) do
      {:ok, decoded} -> decoded
      _ -> body
    end
  end

  defp decode_body(body), do: body

  defp retry_after_ms(%{headers: headers}) when is_list(headers) do
    headers
    |> Enum.find_value(0, fn
      {"retry-after", value} -> parse_retry_after(value)
      {"Retry-After", value} -> parse_retry_after(value)
      _ -> nil
    end)
  end

  defp retry_after_ms(%{headers: headers}) when is_map(headers) do
    headers
    |> Map.get("retry-after", Map.get(headers, "Retry-After", 0))
    |> parse_retry_after()
  end

  defp retry_after_ms(_), do: 0

  defp parse_retry_after(value) when is_integer(value), do: value * 1000

  defp parse_retry_after(value) when is_binary(value) do
    case Integer.parse(value) do
      {seconds, ""} -> seconds * 1000
      _ -> 0
    end
  end

  defp parse_retry_after([value | _]), do: parse_retry_after(value)
  defp parse_retry_after(_), do: 0
end
