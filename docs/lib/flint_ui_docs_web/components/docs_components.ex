defmodule FlintUIDocsWeb.DocsComponents do
  @moduledoc false

  use FlintUIDocsWeb, :html

  @doc false

  attr :show_icon, :boolean, default: true

  def brand_mock(assigns) do
    ~H"""
    <span class="fl-cluster fl-items-center fl-gap-sm fl-font-semibold">
      <.icon :if={@show_icon} name="ph-cube-duotone" class="fl-text-toned fl-size-5" />
      <span>BoxInc<span class="fl-text-primary">.</span></span>
    </span>
    """
  end
end
