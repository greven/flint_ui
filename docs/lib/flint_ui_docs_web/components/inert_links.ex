defmodule FlintUIDocsWeb.InertLinks do
  @moduledoc false

  # Renders preview content inside a wrapper that blocks link navigation. The
  # templates use real destinations in their source, but the docs preview must
  # not navigate away from the page.
  use Phoenix.Component

  attr :id, :string, required: true
  slot :inner_block, required: true

  def inert_links(assigns) do
    ~H"""
    <div id={@id} phx-hook=".InertLinks" class="fl-contents">
      {render_slot(@inner_block)}
      <script :type={Phoenix.LiveView.ColocatedHook} name=".InertLinks">
        export default {
          mounted() {
            this.onClick = (event) => {
              if (!event.target.closest("a")) return
              event.preventDefault()
              event.stopPropagation()
            }
            this.el.addEventListener("click", this.onClick, true)
          },
          destroyed() {
            this.el.removeEventListener("click", this.onClick, true)
          }
        }
      </script>
    </div>
    """
  end
end
