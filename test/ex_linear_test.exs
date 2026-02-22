defmodule ExLinearTest do
  use ExUnit.Case

  test "client/2 builds client struct" do
    client = ExLinear.client("lin_api_test")

    assert %ExLinear.Client{} = client
    assert client.token == "lin_api_test"
  end
end
