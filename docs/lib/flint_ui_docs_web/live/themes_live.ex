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
          class="fl-h-full fl-border fl-border-subtle fl-rounded-xl"
          style="padding: var(--fl-spacing-lg);"
        >
          <%!-- Column 1 --%>
          <div id="kitchen-sink" class="fl-grid fl-grid-cols-4">
            <div class="fl-flex fl-flex-col fl-gap-lg">
              <.card variant="solid" footer_layout="stack">
                <.field_group legend="Payment Method" description="Post-Quantum secured!">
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

              <.card variant="solid"></.card>
              <.card variant="solid"></.card>
            </div>

            <%!-- Column 2 --%>
            <div class="fl-flex fl-flex-col fl-gap-lg">
              <.card variant="solid">
                <.empty
                  icon="lucide-inbox"
                  title="Inbox Zero"
                  description="You've done Champion, you have won life!"
                  size="sm"
                >
                  <:actions>
                    <.button variant="surface" size="sm">Refresh</.button>
                  </:actions>
                </.empty>
              </.card>
              <.card variant="solid">
                <:title>Notification Preferences</:title>
                <:description>How you want to be notified</:description>
                <:header_actions><.close_button /></:header_actions>

                <.field_group>
                  <.switch
                    name="email"
                    label="Email"
                    description="Non-marketing emails from us"
                    control_position="end"
                    checked
                  />
                  <.switch
                    name="messages"
                    label="Messages"
                    description="Direct messages from other users users users users users!"
                    control_position="start"
                  />
                </.field_group>
              </.card>
              <.card variant="solid"></.card>
            </div>

            <%!-- Column 3 --%>
            <div class="fl-flex fl-flex-col fl-gap-lg">
              <.card variant="solid"></.card>
              <.card variant="solid">
                <:title>Upcoming</:title>
                <:description>Your Rent is Due!</:description>
                <div class="fl-flex fl-items-center fl-justify-center">
                  <.calendar size="fluid" value={Date.utc_today()} />
                </div>
              </.card>
              <.card variant="solid"></.card>
            </div>

            <%!-- Column 4 --%>
            <div class="fl-flex fl-flex-col fl-gap-lg">
              <.card variant="solid"></.card>
              <.card variant="solid"></.card>
              <.card variant="solid"></.card>
            </div>
          </div>
        </div>
      </main>
    </.container>
    """
  end
end
