defmodule ExLinear do
  @moduledoc """
  Entry points for the Linear GraphQL client.
  """

  alias ExLinear.Client

  @spec client(String.t() | nil, keyword()) :: Client.t()
  def client(token \\ nil, opts \\ []), do: Client.new(token, opts)
end
