defmodule FlintUIDocsWeb.ThemesLive do
  @moduledoc false

  use FlintUIDocsWeb, :live_view

  # defp options do
  #   [
  #     %{value: "pt", label: "Portugal", keywords: ["lisboa"]},
  #     %{value: "es", label: "Spain"},
  #     %{value: "br", label: "Brazil", keywords: ["sao paulo"]},
  #     %{value: "us", label: "United States"},
  #     %{value: "jp", label: "Japan"},
  #     %{value: "aq", label: "Antarctica", disabled: true}
  #   ]
  # end

  # <.select
  # label="Country"
  # options={options()}
  # value="pt"
  # align_item_with_trigger
  # />

  @impl true
  def mount(_params, _session, socket) do
    {:ok, assign(socket, page_title: "Themes")}
  end

  @impl true
  def render(assigns) do
    ~H"""
    <.container>
      <Layouts.site_header surface="transparent" outline={false} container={false} />
      <main>
        <div
          class="fl-h-full fl-border fl-border-default fl-rounded-lg"
          style="padding: var(--fl-gutter);"
        >
          <%!-- Column 1 --%>
          <div id="kitchen-sink" class="fl-grid fl-grid-cols-4">
            <div class="fl-flex fl-flex-col fl-gap-xl">
              <.card variant="solid" shadow={false} body="separated-footer">
                <:title>Payment Method</:title>
                <:description>Post-Quantum secured!</:description>

                <.field_group>
                  <.input name="name" label="Name" placeholder="Jack Shephard">
                    <:inner_prefix><.icon name="lucide-user" /></:inner_prefix>
                  </.input>
                  <.input
                    name="car"
                    label="Card Number"
                    placeholder="4 8 15 16 23 42"
                    help="Enter your lost card number"
                  >
                    <:inner_prefix><.icon name="lucide-credit-card" /></:inner_prefix>
                  </.input>
                </.field_group>

                <:footer_actions>
                  <.button>Cancel</.button>
                  <.button variant="solid">Submit</.button>
                </:footer_actions>
              </.card>

              <.card variant="solid" shadow={false}></.card>
              <.card variant="solid" shadow={false}></.card>
            </div>

            <%!-- Column 2 --%>
            <div class="fl-flex fl-flex-col fl-gap-xl">
              <.card variant="solid" shadow={false}></.card>
              <.card variant="solid" shadow={false}></.card>
              <.card variant="solid" shadow={false}></.card>
            </div>

            <%!-- Column 3 --%>
            <div class="fl-flex fl-flex-col fl-gap-xl">
              <.card variant="solid" shadow={false} class="fl-flex fl-items-center fl-justify-center">
                <.calendar bordered />
              </.card>
              <.card variant="solid" shadow={false}></.card>
              <.card variant="solid" shadow={false}></.card>
            </div>

            <%!-- Column 4 --%>
            <div class="fl-flex fl-flex-col fl-gap-xl">
              <.card variant="solid" shadow={false}></.card>
              <.card variant="solid" shadow={false}></.card>
              <.card variant="solid" shadow={false}></.card>
            </div>
          </div>
        </div>
      </main>
    </.container>
    """
  end
end
