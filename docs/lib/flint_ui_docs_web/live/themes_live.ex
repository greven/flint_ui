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

  @icon_sets [
    %{value: "lucide", label: "Lucide"},
    %{value: "heroicons", label: "Heroicons"},
    %{value: "phosphor", label: "Phosphor"}
  ]

  @impl true
  def mount(_params, _session, socket) do
    {:ok, assign(socket, page_title: "Themes", icon_set: "lucide", icon_sets: @icon_sets)}
  end

  @impl true
  def handle_event("themes_icon_set", %{"value" => icon_set}, socket)
      when icon_set in ["lucide", "heroicons", "phosphor"] do
    {:noreply, assign(socket, :icon_set, icon_set)}
  end

  def handle_event("themes_icon_set", _params, socket), do: {:noreply, socket}

  @impl true
  def render(assigns) do
    ~H"""
    <.container>
      <Layouts.site_header surface="transparent" outline={false} container={false} />
      <main>
        <div
          id="theme-preview"
          class="fl-h-full fl-border fl-border-subtle fl-rounded-xl"
          style="padding: var(--fl-spacing-lg);"
        >
          <div
            id="themes-icon-set-picker"
            class="fl-flex fl-justify-end"
            style="margin-block-end: var(--fl-spacing-lg);"
            phx-hook=".ThemesIconSet"
          >
            <.select
              id="themes-icon-set"
              name="icon_set"
              label="Icon set"
              options={@icon_sets}
              value={@icon_set}
              on_change="themes_icon_set"
            />
          </div>

          <script :type={Phoenix.LiveView.ColocatedHook} name=".ThemesIconSet">
            export default {
              mounted() {
                const stored = localStorage.getItem("phx:icon-set")
                if (stored) this.pushEvent("themes_icon_set", { value: stored })

                this.el.addEventListener("fl:select:change", (event) => {
                  const value = event.detail && event.detail.value
                  if (value) {
                    window.dispatchEvent(new CustomEvent("phx:set-icon-set", { detail: value }))
                  }
                })
              }
            }
          </script>

          <%!-- Column 1 --%>
          <div id="kitchen-sink" class="fl-grid fl-grid-cols-4">
            <div class="fl-flex fl-flex-col fl-gap-lg">
              <.card variant="solid" footer_layout="stack">
                <.field_group legend="Payment Method" description="Post-Quantum secured!">
                  <.input name="name" label="Name" placeholder="Jack Shephard">
                    <:inner_prefix><.icon name="fl-icon-user" /></:inner_prefix>
                  </.input>
                  <.input
                    name="car"
                    label="Card Number"
                    placeholder="4 8 15 16 23 42"
                    help="Enter your lost card number"
                  >
                    <:inner_prefix><.icon name="fl-icon-card" /></:inner_prefix>
                  </.input>
                </.field_group>

                <:footer_actions>
                  <.button>Cancel</.button>
                  <.button variant="solid">Submit</.button>
                </:footer_actions>
              </.card>

              <.card variant="solid" class="fl-flex fl-flex-col fl-items-center fl-text-center">
                <:header>
                  <.icon
                    name="fl-icon-key"
                    variant="soft"
                    shape="circle"
                    color="primary"
                    size="20"
                  />
                  <h3 class="fl-mt-md fl-text-md">Verify your account</h3>
                  <p class="fl-text-muted fl-text-sm">Enter the 6-digit code we sent you.</p>
                </:header>

                <.pin_input
                  id="very-secret-pin"
                  name="secret-code"
                  aria-label="Six-digit code"
                  value="481"
                  length={6}
                  size="sm"
                />
                <p class="fl-mt-md fl-text-sm fl-text-muted">
                  Didn't receive a code? <span class="fl-text-primary">Resend</span>.
                </p>
              </.card>
              <.card variant="solid"></.card>
            </div>

            <%!-- Column 2 --%>
            <div class="fl-flex fl-flex-col fl-gap-lg">
              <.card variant="solid">
                <.empty
                  icon="fl-icon-inbox"
                  title="Inbox Zero"
                  description="You've done it Champion, you have won at life!"
                  size="sm"
                >
                  <:actions>
                    <.button variant="surface" size="sm" icon="fl-icon-refresh">Refresh</.button>
                  </:actions>
                </.empty>
              </.card>

              <.card variant="solid" footer_layout="between">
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
                    description="Direct messages from users"
                    control_position="end"
                  />
                  <.separator />
                </.field_group>

                <:footer_actions>
                  <.button>Reset</.button>
                  <.button variant="solid" color="primary">Save</.button>
                </:footer_actions>
              </.card>
              <.card variant="solid"></.card>
            </div>

            <%!-- Column 3 --%>
            <div class="fl-flex fl-flex-col fl-gap-lg">
              <.card variant="solid" title_position="end">
                <:description>Getaway Expenses</:description>
                <:title><.number value={481} format="currency" currency="EUR" size="4xl" /></:title>

                <:header>
                  <.badge variant="dot" color="warning" pill>Pending</.badge>
                </:header>

                <:footer>
                  <p class="fl-text-muted fl-text-sm">
                    Expenses can only be claimed between
                    <.date
                      value={~D[2004-09-22]}
                      format="medium"
                      class="fl-text-default fl-font-medium"
                    /> and
                    <.date
                      value={~D[2009-02-18]}
                      format="medium"
                      class="fl-text-default fl-font-medium"
                    />.
                  </p>
                </:footer>

                <.item_group attached>
                  <.item variant="soft" outline={false}>
                    <div class="fl-flex fl-items-center fl-justify-between">
                      <span class="">Ajira Flight 316</span>
                      <.number
                        value={815}
                        size="sm"
                        format="currency"
                        currency="EUR"
                        class="fl-text-highlighted"
                      />
                    </div>
                  </.item>
                  <.item variant="soft" outline={false}>
                    <div class="fl-flex fl-items-center fl-justify-between">
                      <span class="">Locke's Coffin</span>
                      <.number
                        value={2342}
                        size="sm"
                        format="currency"
                        currency="EUR"
                        class="fl-text-highlighted"
                      />
                    </div>
                  </.item>
                  <.separator />
                  <.item variant="soft" outline={false}>
                    <div class="fl-flex fl-items-center fl-justify-between">
                      <span class="fl-font-medium fl-text-default">Total</span>
                      <span class="fl-font-medium fl-text-highlighted">Priceless</span>
                    </div>
                  </.item>
                </.item_group>
              </.card>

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
              <.card variant="solid">
                <:title>Transfer Money</:title>
                <:description>Transfer funds between accounts</:description>

                <.field_group>
                  <.number_input
                    id="transfer-funds"
                    name="amount"
                    value="1516.23"
                    label="Amount"
                    hint="Max. 10K"
                    min={0}
                    max={10_000}
                    select_on_focus
                    format="currency"
                    currency="EUR"
                    locale="pt-PT"
                    color="primary"
                  />
                  <.select
                    id="transnfer-funds-from"
                    label="From"
                    options={[
                      %{value: "jack", label: "Jack Shephard • 4815"},
                      %{value: "jin", label: "Jin-Soo Kwon • 1623"},
                      %{value: "locke", label: "John Locke • 4248"}
                    ]}
                    value="jack"
                    align_item_with_trigger
                  />

                  <.select
                    id="transnfer-funds-to"
                    label="To"
                    options={[
                      %{value: "kate", label: "Kate Austen • 1516"},
                      %{value: "sun", label: "Sun-Hwa Kwon • 2342"},
                      %{value: "sayid", label: "Sayid Jarrah • 8151"}
                    ]}
                    value="kate"
                    align_item_with_trigger
                  />

                  <div class="fl-w-full fl-flex fl-flex-row fl-justify-between">
                    <div class="fl-text-muted fl-text-sm">Transaction Fee</div>
                    <.number value="42" class="fl-text-sm" format="currency" currency="EUR" />
                  </div>
                </.field_group>
              </.card>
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
