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

  @manifest [
    %{id: "jack", name: "Jack Shephard", seat: "23A", status: "Alive", color: "success"},
    %{id: "kate", name: "Kate Austen", seat: "27C", status: "Alive", color: "success"},
    %{id: "locke", name: "John Locke", seat: "24D", status: "Missing", color: "warning"},
    %{id: "charlie", name: "Charlie Pace", seat: "29B", status: "Deceased", color: "danger"},
    %{id: "hugo", name: "Hugo Reyes", seat: "42F", status: "Alive", color: "success"}
  ]

  @impl true
  def mount(_params, _session, socket) do
    socket =
      socket
      |> assign(
        page_title: "Themes",
        icon_set: "lucide",
        icon_sets: @icon_sets,
        manifest: @manifest,
        manifest_page: 1
      )
      |> allow_upload(:island_map,
        accept: ~w(.png .jpg .jpeg .pdf .svg),
        max_entries: 1,
        max_file_size: 5_000_000,
        auto_upload: true
      )

    {:ok, socket}
  end

  @impl true
  def handle_event("themes_icon_set", %{"value" => icon_set}, socket)
      when icon_set in ["lucide", "heroicons", "phosphor"] do
    {:noreply, assign(socket, :icon_set, icon_set)}
  end

  def handle_event("themes_icon_set", _params, socket), do: {:noreply, socket}

  def handle_event("themes_manifest_page", %{"page" => page}, socket) do
    {:noreply, assign(socket, :manifest_page, String.to_integer(page))}
  end

  def handle_event("themes_upload_validate", _params, socket), do: {:noreply, socket}

  def handle_event("themes_upload_save", _params, socket) do
    _ =
      consume_uploaded_entries(socket, :island_map, fn %{path: path}, entry ->
        {:ok, {entry.client_name, path}}
      end)

    {:noreply, socket}
  end

  defp icon(key, set), do: FlintUI.Icons.resolve(key, set)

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

          <div id="kitchen-sink" class="fl-grid fl-grid-cols-4">
            <%!-- Column 1 --%>
            <div class="fl-flex fl-flex-col fl-gap-lg">
              <%!-- <.card id="themes-island" variant="solid" body="seamless" padded={false} spacing="sm">
                <:section>
                  <img
                    src="https://images.unsplash.com/photo-1511497584788-876760111969?auto=format&fit=crop&w=800&q=80"
                    alt="A forested island at sunset"
                    class="fl-block fl-w-full fl-aspect-video fl-object-cover"
                    loading="lazy"
                    decoding="async"
                  />
                </:section>
                <:section>
                  <div class="fl-flex fl-flex-col fl-gap-sm fl-px-md">
                    <.heading as="h3" size="sm">The Island</.heading>
                    <.text size="sm" color="muted">
                      Six stations, one button, and a pressing need for a rescue boat.
                    </.text>
                    <div class="fl-grid fl-grid-cols-3 fl-gap-sm">
                      <div class="fl-flex fl-flex-col">
                        <.number value={108} size="xl" />
                        <span class="fl-text-xs fl-text-muted fl-uppercase">minutes</span>
                      </div>
                      <div class="fl-flex fl-flex-col">
                        <.number value={48} size="xl" />
                        <span class="fl-text-xs fl-text-muted fl-uppercase">survivors</span>
                      </div>
                      <div class="fl-flex fl-flex-col">
                        <.number value={6} size="xl" />
                        <span class="fl-text-xs fl-text-muted fl-uppercase">stations</span>
                      </div>
                    </div>
                    <.cluster justify="between" gap="sm">
                      <.avatar_group label="Some of the survivors" size="sm" overlap="sm" ring>
                        <.avatar alt="Jack Shephard" color="primary" />
                        <.avatar alt="Kate Austen" color="warning" />
                        <.avatar alt="John Locke" color="success" />
                        <.avatar text="+45" alt="45 more survivors" color="neutral" />
                      </.avatar_group>
                      <.badge variant="soft" color="warning" pill>Day 44</.badge>
                    </.cluster>
                  </div>
                </:section>
              </.card> --%>

              <.card variant="solid" footer_layout="stack">
                <.field_group legend="Payment Method" description="Post-Quantum secured!">
                  <.input name="name" label="Name" placeholder="Jack Shephard">
                    <:inner_prefix><.icon name={icon(:user, @icon_set)} /></:inner_prefix>
                  </.input>
                  <.input
                    name="car"
                    label="Card Number"
                    placeholder="4 8 15 16 23 42"
                    help="Enter your lost card number"
                  >
                    <:inner_prefix><.icon name={icon(:card, @icon_set)} /></:inner_prefix>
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
                    name={icon(:key, @icon_set)}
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

              <%!-- <.card variant="solid">
                <:title>Find Your Way</:title>
                <:description>Island hierarchy, in links.</:description>

                <.stack gap="sm">
                  <.breadcrumbs label="Station trail">
                    <.breadcrumbs_item href="/themes">Island</.breadcrumbs_item>
                    <.breadcrumbs_item href="#themes-station-log">DHARMA</.breadcrumbs_item>
                    <.breadcrumbs_item current>The Swan</.breadcrumbs_item>
                  </.breadcrumbs>

                  <.navlist label="DHARMA stations" rail>
                    <.navlist_group
                      label="Active stations"
                      icon={icon(:key, @icon_set)}
                      collapsible={false}
                    >
                      <.navlist_item
                        href="#themes-station-log"
                        active
                        icon={icon(:key, @icon_set)}
                      >
                        The Swan
                      </.navlist_item>
                      <.navlist_item href="#themes-station-log" icon={icon(:inbox, @icon_set)}>
                        The Pearl
                      </.navlist_item>
                      <.navlist_item href="#themes-station-log" icon={icon(:reload, @icon_set)}>
                        The Orchid
                      </.navlist_item>
                    </.navlist_group>
                  </.navlist>
                </.stack>
              </.card> --%>
              <%!--
              <.card variant="solid">
                <:title>The Numbers</:title>
                <:description>4, 8, 15, 16, 23, 42. Do not use them in a lottery.</:description>

                <div class="fl-flex fl-flex-col fl-items-center fl-gap-sm">
                  <.progress_ring
                    value={42}
                    max={108}
                    show_status
                    size="lg"
                    color="warning"
                    label="Minutes remaining on the Swan countdown"
                  />
                  <.cluster gap="xs" justify="center">
                    <.kbd>4</.kbd>
                    <.kbd>8</.kbd>
                    <.kbd>15</.kbd>
                    <.kbd>16</.kbd>
                    <.kbd>23</.kbd>
                    <.kbd>42</.kbd>
                  </.cluster>
                  <.cluster gap="sm" justify="center">
                    <.copy_button
                      value="4815162342"
                      text="Copy numbers"
                      size="sm"
                      variant="surface"
                      tooltip
                    />
                    <span class="fl-text-xs fl-text-muted">or press</span>
                    <.kbd size="sm">Enter</.kbd>
                  </.cluster>
                </div>
              </.card> --%>

              <%!-- <.card variant="solid">
                <:title>Loading the Hatch</:title>
                <:description>Give it a minute. Or 108.</:description>

                <.stack gap="sm">
                  <.cluster gap="sm">
                    <.loading
                      variant="dots-bounce"
                      color="primary"
                      label="Loading the manifest"
                    />
                    <.loading_text text="Decrypting the manifest" variant="shimmer" />
                  </.cluster>
                  <.skeleton class="fl-h-4 fl-w-full" />
                  <.skeleton class="fl-h-4 fl-w-40" />
                  <.skeleton
                    class="fl-h-24 fl-w-full fl-rounded-lg"
                    pattern="hatched"
                    animation="none"
                  />
                </.stack>
              </.card> --%>
            </div>

            <%!-- Column 2 --%>
            <div class="fl-flex fl-flex-col fl-gap-lg">
              <.card variant="solid">
                <.empty
                  icon={icon(:inbox, @icon_set)}
                  title="Inbox Zero"
                  description="You've done it Champion, you have won at life!"
                  size="sm"
                >
                  <:actions>
                    <.button variant="surface" size="sm" icon={icon(:reload, @icon_set)}>
                      Refresh
                    </.button>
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

              <%!-- <.card variant="solid">
                <:title>Survivors</:title>
                <:description>Seat 23B, and everyone who made it out.</:description>

                <.cluster gap="sm">
                  <.avatar_group label="Some survivors" size="sm" overlap="sm" ring>
                    <.avatar alt="Jack Shephard" color="primary" />
                    <.avatar alt="Kate Austen" color="warning" />
                    <.avatar alt="John Locke" color="success" />
                    <.avatar text="+45" alt="45 more survivors" color="neutral" />
                  </.avatar_group>
                  <.badge variant="soft" color="success" pill>48 alive</.badge>
                </.cluster>

                <.list>
                  <:item title="Jack Shephard">
                    Doctor · <span class="fl-text-success">Alive</span>
                  </:item>
                  <:item title="John Locke">
                    Walked again · <span class="fl-text-warning">Missing</span>
                  </:item>
                  <:item title="Charlie Pace">
                    Bassist · <span class="fl-text-danger">Deceased</span>
                  </:item>
                </.list>
              </.card> --%>

              <%!-- <.card id="themes-station-log" variant="solid">
                <:title>Station Log</:title>
                <:description>Three stations, one island.</:description>

                <.tabs
                  id="themes-stations-tabs"
                  value="swan"
                  label="DHARMA stations"
                  variant="segmented"
                  size="sm"
                >
                  <:tab value="swan">Swan</:tab>
                  <:tab value="pearl">Pearl</:tab>
                  <:tab value="orchid">Orchid</:tab>

                  <:panel value="swan">
                    <p class="fl-text-sm fl-text-muted">
                      The Hatch. Push the button every 108 minutes, or the sky turns purple.
                    </p>
                  </:panel>
                  <:panel value="pearl">
                    <p class="fl-text-sm fl-text-muted">
                      The observation station. Someone has been watching the watchers.
                    </p>
                  </:panel>
                  <:panel value="orchid">
                    <p class="fl-text-sm fl-text-muted">
                      The greenhouse. It does not grow plants; it moves time and rabbits.
                    </p>
                  </:panel>
                </.tabs>
              </.card> --%>

              <%!-- <.card variant="solid">
                <:title>Island FAQ</:title>
                <:description>The questions nobody wants answered.</:description>

                <.accordion id="themes-island-faq">
                  <.accordion_item id="themes-faq-island" label="Who built the stations?" expanded>
                    <:panel>
                      The DHARMA Initiative, back when the island was still a research project.
                    </:panel>
                  </.accordion_item>
                  <.accordion_item id="themes-faq-smoke" label="What is the smoke monster?">
                    <:panel>
                      The security system, probably. Do not ask it for directions.
                    </:panel>
                  </.accordion_item>
                  <.accordion_item id="themes-faq-rescue" label="Will they ever be rescued?">
                    <:panel>
                      Not before one more flashback and at least one more hatch.
                    </:panel>
                  </.accordion_item>
                </.accordion>
              </.card> --%>
              <%!--
              <.card variant="solid">
                <:title>Hatch Controls</:title>
                <:description>Everything is a button. Push one.</:description>

                <.stack gap="sm">
                  <.cluster gap="sm">
                    <.dropdown label="Station actions" placement="bottom" align="start">
                      <.dropdown_header>DHARMA</.dropdown_header>
                      <.dropdown_item>Trace the signal</.dropdown_item>
                      <.dropdown_item>Lock the hatch</.dropdown_item>
                      <.dropdown_separator />
                      <.dropdown_item intent="danger">Initiate purge</.dropdown_item>
                    </.dropdown>

                    <.indicator label="3" color="warning" size="sm">
                      <.button
                        variant="surface"
                        size="sm"
                        icon={icon(:inbox, @icon_set)}
                        aria-label="Messages, 3 unread"
                      >
                        Messages
                      </.button>
                    </.indicator>

                    <.tooltip text="The button must be pushed every 108 minutes." placement="top">
                      <.button
                        variant="surface"
                        size="sm"
                        square
                        icon={icon(:info, @icon_set)}
                        aria-label="Countdown help"
                      />
                    </.tooltip>
                  </.cluster>

                  <.popover id="themes-numbers-popover" placement="top">
                    <.button variant="surface" size="sm">Why the numbers?</.button>
                    <:content>
                      <div class="fl-flex fl-flex-col fl-gap-xs">
                        <strong class="fl-text-highlighted">The Valenzetti Equation</strong>
                        <p class="fl-text-sm fl-text-muted">
                          Six numbers that predict the end of the world. They also make a terrible
                          lottery ticket.
                        </p>
                      </div>
                    </:content>
                  </.popover>

                  <.cluster gap="sm">
                    <.button
                      variant="solid"
                      color="primary"
                      phx-click={FlintUI.open_modal("themes-hatch-modal")}
                    >
                      Open the hatch
                    </.button>
                    <.button
                      variant="surface"
                      phx-click={FlintUI.open_drawer("themes-station-drawer")}
                    >
                      Station drawer
                    </.button>
                    <.button
                      variant="ghost"
                      phx-click={FlintUI.show_toast("themes-pushed-toast")}
                    >
                      Sound the toast
                    </.button>
                  </.cluster>
                </.stack>
              </.card> --%>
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

              <%!-- <.card variant="solid">
                <:title>Rations</:title>
                <:description>Stretch it until the rescue boat arrives.</:description>

                <.stack gap="md">
                  <.progress_group label="Supplies" max={100} show_status size="md">
                    <:segment label="Water" value={68} color="info" />
                    <:segment label="Food" value={41} color="warning" />
                    <:segment label="Medicine" value={12} color="danger" />
                  </.progress_group>

                  <.progress label="Fresh water" value={62} color="info" show_status striped />

                  <.slider
                    id="themes-tail-share"
                    name="themes_tail_share"
                    label="Share with the Tail Section"
                    min="0"
                    max="100"
                    value="35"
                    show_tooltip
                  />
                </.stack>
              </.card> --%>

              <%!-- <.card variant="solid">
                <:title>Return to the Island</:title>
                <:description>Pick the day the plane goes back.</:description>

                <.field_group legend="Flight 316" description="A one-way trip, probably.">
                  <.date_picker
                    id="themes-return-date"
                    name="themes_return_date"
                    label="Return date"
                    value={~D[2008-01-24]}
                    min={~D[2008-01-01]}
                    clearable
                  />
                  <.known_date
                    id="themes-crash-date"
                    name="themes_crash_date"
                    label="Date of the original crash"
                    value={~D[2004-09-22]}
                    help="For example 22 9 2004"
                  />
                </.field_group>
              </.card> --%>

              <%!-- <.card variant="solid">
                <:title>Previously on Lost</:title>
                <:description>Every event that mattered, in order.</:description>

                <.scroll_area
                  id="themes-timeline-scroll"
                  class="fl-w-full"
                  style="block-size: 18rem"
                  aria_label="Island timeline"
                  fade
                >
                  <.timeline size="sm">
                    <.timeline_item state="completed" icon={icon(:success, @icon_set)}>
                      <:opposite>Day 1</:opposite>
                      <:title>Oceanic 815 breaks apart</:title>
                      <:description>
                        The plane crashed on an island that was not on any map.
                      </:description>
                    </.timeline_item>
                    <.timeline_item state="completed" icon={icon(:key, @icon_set)}>
                      <:opposite>Day 44</:opposite>
                      <:title>The hatch is opened</:title>
                      <:description>Locke steps into the light. The countdown starts.</:description>
                    </.timeline_item>
                    <.timeline_item state="current" icon={icon(:warning, @icon_set)}>
                      <:opposite>Day 108</:opposite>
                      <:title>The button must be pushed</:title>
                      <:description>
                        It has been
                        <.relative_time
                          at={~U[2004-09-22 08:00:00Z]}
                          now={~U[2004-10-08 08:00:00Z]}
                        /> since the crash.
                      </:description>
                    </.timeline_item>
                  </.timeline>
                </.scroll_area>
              </.card> --%>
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
                    id="transfer-funds-from"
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
                    id="transfer-funds-to"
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

              <%!-- <.card variant="solid">
                <:title>The Candidate</:title>
                <:description>Someone has to go back.</:description>

                <.stack gap="md">
                  <.radio_group name="themes_candidate" label="Who goes back?" value="jack">
                    <:radio
                      value="jack"
                      label="Jack Shephard"
                      description="The doctor who fixes everything."
                    />
                    <:radio
                      value="kate"
                      label="Kate Austen"
                      description="She has already been back once."
                    />
                    <:radio
                      value="hugo"
                      label="Hugo Reyes"
                      description="He won the lottery with the numbers."
                    />
                  </.radio_group>

                  <.checkbox
                    name="themes_convinced"
                    label="I believe we have to go back"
                    description="No matter what it costs."
                    checked
                  />

                  <.separator />

                  <.toggle_group name="themes_transport" label="How do we travel?" value="boat">
                    <:toggle value="plane" label="Plane" />
                    <:toggle value="boat" label="Boat" />
                    <:toggle value="freighter" label="Freighter" />
                  </.toggle_group>
                </.stack>
              </.card> --%>

              <%!-- <.card variant="solid">
                <:title>Island Alerts</:title>
                <:description>What the survivors need to know.</:description>

                <.stack gap="sm">
                  <.alert intent="info" title="The Others are on the move" show_close>
                    They were spotted near the Tempest.
                  </.alert>
                  <.alert
                    intent="warning"
                    variant="outline"
                    title="The hatch needs a fresh code"
                    show_close
                  >
                    Enter the numbers before the timer runs out.
                    <:actions>
                      <.button size="sm" variant="subtle" color="warning">Sound the alarm</.button>
                    </:actions>
                  </.alert>
                  <.alert intent="danger" variant="solid" title="Smoke monster sighting">
                    Stay out of the jungle after dark.
                  </.alert>
                </.stack>
              </.card> --%>

              <%!-- <.card variant="solid">
                <:title>Manifest</:title>
                <:description>Oceanic Flight 815, passenger by passenger.</:description>

                <.table
                  id="themes-manifest"
                  rows={@manifest}
                  row_id={&"themes-passenger-#{&1.id}"}
                  caption="Oceanic Flight 815 manifest"
                  size="sm"
                  variant="simple"
                  striped
                  stack
                >
                  <:col :let={passenger} label="Passenger" scope="row">
                    {passenger.name}
                  </:col>
                  <:col :let={passenger} label="Seat">{passenger.seat}</:col>
                  <:col :let={passenger} label="Status">
                    <.badge variant="dot" color={passenger.color} pill>
                      {passenger.status}
                    </.badge>
                  </:col>
                </.table>

                <.pagination
                  id="themes-manifest-pagination"
                  page={@manifest_page}
                  page_count={5}
                  on_change="themes_manifest_page"
                  label="Manifest pages"
                  size="sm"
                  justify="end"
                />
              </.card> --%>

              <%!-- <.card variant="solid">
                <:title>Supply Drop</:title>
                <:description>Send the map and a message to the mainland.</:description>

                <.form
                  for={%{}}
                  as={:themes_drop}
                  id="themes-drop-form"
                  phx-change="themes_upload_validate"
                  phx-submit="themes_upload_save"
                >
                  <.field_group legend="Drop details" description="One file, up to 5 MB.">
                    <.file_upload
                      id="themes-island-map"
                      upload={@uploads.island_map}
                      label="Island map"
                    />
                    <.textarea
                      id="themes-message"
                      name="message"
                      label="Message"
                      placeholder="We have to go back."
                      rows="3"
                    />
                  </.field_group>

                  <div class="fl-mt-md fl-flex fl-justify-end">
                    <.button type="submit" variant="solid" color="primary">Send</.button>
                  </div>
                </.form>
              </.card> --%>
            </div>
          </div>

          <%!-- <.modal id="themes-hatch-modal">
            <:title>Push the button?</:title>
            <:description>The Swan will flood if the timer reaches zero.</:description>

            <p class="fl-text-sm fl-text-muted">
              Pressing the button resets the countdown to 108 minutes. There is no undo.
            </p>

            <:footer>
              <.button phx-click={FlintUI.close_modal("themes-hatch-modal")}>Not yet</.button>
              <.button
                variant="solid"
                color="primary"
                phx-click={FlintUI.close_modal("themes-hatch-modal")}
              >
                Push it
              </.button>
            </:footer>
          </.modal> --%>

          <%!-- <.drawer id="themes-station-drawer" side="end" size="sm" inset>
            <:title>The Swan</:title>
            <:description>Station 3 · The Hatch</:description>

            <.stack gap="sm">
              <.badge variant="soft" color="warning" pill>Quarantine</.badge>
              <.text size="sm" color="muted">
                The station's purpose is to study the island's electromagnetic properties.
              </.text>
            </.stack>

            <:footer>
              <.button phx-click={FlintUI.close_drawer("themes-station-drawer")}>Close</.button>
            </:footer>
          </.drawer> --%>

          <%!-- <.toaster id="themes-toaster" position="bottom-end">
            <:template id="themes-pushed-toast">
              <.toast
                id="themes-pushed-toast-item"
                intent="success"
                title="The button was pushed"
                duration={3_000}
              >
                The countdown is back to 108 minutes.
              </.toast>
            </:template>
          </.toaster> --%>
        </div>
      </main>
    </.container>
    """
  end
end
