defmodule FlintUIDocsWeb.PageController do
  use FlintUIDocsWeb, :controller

  def home(conn, _params) do
    render(conn, :home)
  end
end
