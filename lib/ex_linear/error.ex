defmodule ExLinear.Error do
  @moduledoc """
  Structured error returned by `ExLinear.Client`.
  """

  @enforce_keys [:type, :message]
  defstruct [
    :type,
    :message,
    :status,
    :path,
    :extensions,
    :errors,
    :body,
    :reason
  ]

  @type type :: :graphql | :http | :request_failure

  @type t :: %__MODULE__{
          type: type(),
          message: String.t(),
          status: pos_integer() | nil,
          path: [String.t() | atom() | integer()] | nil,
          extensions: map() | nil,
          errors: [map()] | nil,
          body: term() | nil,
          reason: term() | nil
        }

  @spec graphql([map()]) :: t()
  def graphql(errors) when is_list(errors) do
    primary = List.first(errors) || %{}

    %__MODULE__{
      type: :graphql,
      message: message_from_graphql(primary),
      path: path_from_graphql(primary),
      extensions: extensions_from_graphql(primary),
      errors: errors
    }
  end

  @spec http(pos_integer(), term()) :: t()
  def http(status, body) when is_integer(status) do
    %__MODULE__{
      type: :http,
      status: status,
      message: message_from_http(status, body),
      body: body
    }
  end

  @spec request_failure(term()) :: t()
  def request_failure(reason) do
    %__MODULE__{
      type: :request_failure,
      message: "request_failed",
      reason: reason
    }
  end

  defp message_from_graphql(%{"message" => message}) when is_binary(message), do: message
  defp message_from_graphql(%{message: message}) when is_binary(message), do: message
  defp message_from_graphql(_), do: "graphql_error"

  defp path_from_graphql(%{"path" => path}) when is_list(path), do: path
  defp path_from_graphql(%{path: path}) when is_list(path), do: path
  defp path_from_graphql(_), do: nil

  defp extensions_from_graphql(%{"extensions" => extensions}) when is_map(extensions),
    do: extensions

  defp extensions_from_graphql(%{extensions: extensions}) when is_map(extensions), do: extensions
  defp extensions_from_graphql(_), do: nil

  defp message_from_http(status, %{"message" => message}) when is_binary(message),
    do: "http_#{status}: #{message}"

  defp message_from_http(status, %{message: message}) when is_binary(message),
    do: "http_#{status}: #{message}"

  defp message_from_http(status, _), do: "http_#{status}"
end
