defmodule FlintUIDocsWeb.PageController do
  use FlintUIDocsWeb, :controller

  def home(conn, _params), do: redirect_to_introduction(conn)

  def getting_started(conn, _params), do: redirect_to_introduction(conn)

  defp redirect_to_introduction(conn) do
    redirect(conn, to: ~p"/docs/getting-started/introduction")
  end
end
