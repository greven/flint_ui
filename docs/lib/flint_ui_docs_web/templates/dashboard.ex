defmodule FlintUIDocsWeb.Templates.Dashboard do
  @moduledoc false

  use Phoenix.Component

  import FlintUIDocsWeb.Components

  @template_path Path.expand("dashboard/dashboard.html.heex", __DIR__)
  @styles_path Path.expand("../../../assets/css/templates/dashboard.css", __DIR__)

  @external_resource @template_path
  @external_resource @styles_path

  @source File.read!(@template_path)
  @styles File.read!(@styles_path)

  embed_templates("dashboard/*")

  # `embed_templates/1` compiles the template in a separate pass, so the lexical
  # tracker does not see the Components import. Keep one reference so the
  # import stays live under `--warnings-as-errors`.
  @doc false
  def __components__, do: &shell/1

  @doc "The template markup, as shown in the code panel."
  def source, do: @source

  @doc "The template stylesheet, as shown in the code panel."
  def css, do: @styles
end
