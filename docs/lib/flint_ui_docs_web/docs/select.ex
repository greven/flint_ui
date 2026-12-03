defmodule FlintUIDocsWeb.Docs.Select do
  @moduledoc false

  use FlintUIDocsWeb.Docs.Page, component: :select

  alias FlintUIDocsWeb.Components
  alias FlintUIDocsWeb.Docs.Snippet

  @impl true
  def base_docs, do: :all

  @impl true
  def sections do
    [
      %{
        tab: :styled,
        section: :usage,
        id: :basic,
        title: "Usage",
        controls: [
          %{key: :size, type: :select, default: "md", label: "Size"},
          %{key: :radius, type: :select, default: "md", label: "Radius"},
          %{key: :searchable, type: :boolean, default: true, label: "Searchable"},
          %{key: :clearable, type: :boolean, default: true, label: "Clearable"}
        ]
      },
      %{tab: :styled, section: :usage, id: :searchable, title: "Searchable"},
      %{tab: :styled, section: :usage, id: :search_mode, title: "Search Placement"},
      %{tab: :styled, section: :usage, id: :server_search, title: "Server Search"},
      %{tab: :styled, section: :usage, id: :multiple, title: "Multiple"},
      %{tab: :styled, section: :usage, id: :tag_overflow, title: "Tag Overflow"},
      %{tab: :styled, section: :usage, id: :tag, title: "Custom Tags"},
      %{tab: :styled, section: :usage, id: :header_footer, title: "Header and Footer"},
      %{tab: :styled, section: :usage, id: :option, title: "Custom Options"},
      %{tab: :styled, section: :usage, id: :toggle, title: "Custom Toggle"},
      %{tab: :styled, section: :usage, id: :field, title: "Form Fields and Errors"},
      %{tab: :styled, section: :usage, id: :disabled, title: "Disabled and Clearable"},
      %{tab: :styled, section: :usage, id: :native, title: "Select or Native Select"},
      %{
        tab: :styled,
        section: :examples,
        id: :form,
        title: "A Complete Form",
        group_title: "Examples"
      }
    ]
  end

  @impl true
  def render_section(%{section: :usage, id: :basic} = assigns) do
    assigns = Map.put(assigns, :options, options())

    ~H"""
    <.prose content="`select` is the custom select for option content a native `<select>` cannot render, client-side
      filtering, and tags or comma-separated values for multiple selections. It keeps the ARIA combobox pattern: the
      input keeps focus, options are never focusable, and the active option is announced through
      `aria-activedescendant`." />

    <.prose content="`options` is a list of maps or keyword lists. `value` is required; `label` defaults to the value,
      `description` renders a second line and joins filtering, `keywords` joins filtering, and `disabled` skips an
      option. `placeholder` shows while nothing is selected, and `hint` or `errors` follow the same contract as the
      other fields." />

    <.preview :let={props} {assigns} code={&code_basic/1}>
      <div class="fl-w-full fl-max-w-sm">
        <Components.select
          id="select-basic-country"
          name="country"
          label="Country"
          hint="Where you pay tax."
          placeholder="Select a country"
          options={@options}
          value="pt"
          size={props.size}
          radius={props.radius}
          searchable={props.searchable}
          clearable={props.clearable}
        />
      </div>
    </.preview>
    """
  end

  def render_section(%{section: :usage, id: :searchable} = assigns) do
    assigns = Map.put(assigns, :options, options())

    ~H"""
    <.prose content="`searchable` filters options against their label, value, description, and keywords. Matching ignores
      case and diacritics, so `sao` finds `São`. Filtering is client-side by default and does not round-trip, which keeps a
      local list responsive. Set `on_search` to let a LiveView own filtering instead; see Server Search. With the default
      `search_mode` of `inline`, the trigger input becomes the editable search field; see Search Placement for the popup
      alternative." />

    <.prose content="`search_threshold` waits for a minimum query length before filtering starts. Below the threshold the
      full list stays visible; the default `0` filters as soon as the user types." />

    <.prose content="Without `searchable`, the input is read-only and printable characters run native select-style
      typeahead. The selected value stays visible while the popup is closed." />

    <.preview
      {assigns}
      code={~S|<.select
      id="timezone"
      name="timezone"
      label="Country"
      options={@countries}
      placeholder="Search countries"
      searchable
    />|}
    >
      <div class="fl-w-full fl-max-w-sm">
        <Components.select
          id="select-searchable-timezone"
          name="timezone"
          label="Country"
          options={@options}
          placeholder="Search countries"
          searchable
          clearable
        />
      </div>
    </.preview>
    """
  end

  def render_section(%{section: :usage, id: :search_mode} = assigns) do
    assigns = Map.put(assigns, :options, options())

    ~H"""
    <.prose content="`search_mode` chooses where the filter lives when `searchable` is set. `inline`, the default, edits the combobox input in the trigger. It is the standard autocomplete/combobox experience: focus stays in one place and the selected value is replaced by the query while the list is open." />

    <.prose content="`popup` keeps the selected state visible in the trigger and moves the search field to the top of the popup. Focus moves into that field when the list opens and returns to the trigger when it closes. This is useful for tag-heavy multiple selects, where the search field would otherwise compete with the tags for space." />

    <.prose content="The popup field is a searchbox linked to the same listbox. It renders as a borderless row with a leading search icon, so the highlighted option carries the visual focus while arrow keys navigate the list. It is named by `search_label`; the trigger keeps the field label and the current selection." />

    <.preview
      {assigns}
      code={~S|<.select
      id="countries"
      name="countries"
      label="Countries"
      options={@countries}
      value={["pt", "br"]}
      multiple
      display="tags"
      searchable
      search_mode="popup"
      search_label="Search countries"
      search_placeholder="Search countries…"
      clearable
    />|}
    >
      <div class="fl-w-full fl-max-w-sm">
        <Components.select
          id="select-search-mode-popup-countries"
          name="countries"
          label="Countries"
          options={@options}
          value={["pt", "br"]}
          multiple
          display="tags"
          searchable
          search_mode="popup"
          search_label="Search countries"
          search_placeholder="Search countries…"
          clearable
        />
      </div>
    </.preview>
    """
  end

  def render_section(%{section: :usage, id: :server_search} = assigns) do
    ~H"""
    <.prose content="Set `on_search` to let a LiveView own filtering. The component stops matching options locally, debounces input with `search_debounce`, and pushes `%{id, query, values}` to the configured event. The server reassigns `options` and the popup patches in place while preserving focus and the open state." />

    <.prose content="`on_search` requires `searchable`. Queries shorter than `search_threshold` send an empty query so the server can restore the unfiltered list. The search query is kept when the popup closes, keeping the server results and the search field in sync." />

    <.preview
      {assigns}
      codes={[heex: server_search_heex(), elixir: server_search_handler()]}
    >
      <div class="fl-w-full fl-max-w-sm">
        {live_render(@socket, FlintUIDocsWeb.Docs.SelectServerSearchLive,
          id: "select-server-search-demo",
          container: {:div, class: "fl-w-full"}
        )}
      </div>
    </.preview>

    <.prose content="The demo is a real LiveView round-trip against an in-memory country list. A short delay keeps the loading row visible; replace the task with your own lookup. The code panel shows the async handler, including the guard against out-of-order results." />

    <.prose content="For a synchronous lookup, assign the results directly in the same handler. The select does not care how the assigns change, only that `options` is current when it renders." />

    <.prose content="Handle the error branch by setting `loading` to false and rendering the retry or error copy through `:empty` or `empty_message`. While `loading` is set, the options are hidden, the listbox is marked `aria-busy`, and the loading row is announced. Replace the default spinner and message with the `:loading_indicator` slot. The empty state also uses a live region and supports the `%{query}` placeholder in `empty_message`." />
    """
  end

  def render_section(%{section: :usage, id: :multiple} = assigns) do
    assigns = Map.put(assigns, :options, options())

    ~H"""
    <.prose content={
      ~S{`multiple` keeps the popup open while the user toggles options and submits each value as a repeated
      hidden input with a `[]` suffix. Selected labels render as a comma-separated list by default. When nothing
      is selected, no hidden input is rendered, matching a native `<select multiple>`; use
      `params["countries"] || []` on the server.}
    } />

    <.preview
      {assigns}
      code={~S|<.select
      id="countries"
      name="countries"
      label="Countries"
      options={@countries}
      value={["pt", "br"]}
      placeholder="Add countries"
      multiple
      searchable
      clearable
    />|}
    >
      <div class="fl-w-full fl-max-w-sm">
        <Components.select
          id="select-multiple-countries"
          name="countries"
          label="Countries"
          options={@options}
          value={["pt", "br"]}
          placeholder="Add countries"
          multiple
          searchable
          clearable
        />
      </div>
    </.preview>

    <.prose content={
      ~S{Set `display="tags"` to render each value as a removable tag instead. Tags are the right choice when
      the selected values are short and users need to remove one at a time; the comma-separated text keeps the
      control calm when the labels are the important part.}
    } />

    <.preview
      {assigns}
      preview_id={"#{@preview_id}-tags"}
      code={~S|<.select
      id="countries"
      name="countries"
      label="Countries"
      options={@countries}
      value={["pt", "br"]}
      placeholder="Add countries"
      multiple
      display="tags"
      max={3}
      searchable
      clearable
    />|}
    >
      <div class="fl-w-full fl-max-w-sm">
        <Components.select
          id="select-multiple-tags"
          name="countries"
          label="Countries"
          options={@options}
          value={["pt", "br"]}
          placeholder="Add countries"
          multiple
          display="tags"
          max={3}
          searchable
          clearable
        />
      </div>
    </.preview>

    <.prose content="`max` caps how many values can be selected. Once the cap is reached, the remaining options are
      marked unavailable until a value is removed. It is ignored for a single select." />

    <.prose content="With tags, `Backspace` in an empty search input removes the last tag. The tag remove buttons
      are native buttons with their own accessible names, so pointer and keyboard users share one removal path.
      Without tags, remove values with the clear button or the option list." />
    """
  end

  def render_section(%{section: :usage, id: :tag_overflow} = assigns) do
    assigns = Map.put(assigns, :options, options())

    ~H"""
    <.prose content="Tags wrap by default. Set `tag_overflow` to `collapse` to keep one row and replace the tags that do not fit with a `+n` tag. The hidden values stay selected and remain available in the option list; the count names them for assistive technology." />

    <.prose content="Collapse mode measures the rendered tags against the control width and re-runs when the control resizes. The search input keeps a small minimum width so the combobox can still receive focus and a query. It is ignored outside `multiple` with `display` set to `tags`." />

    <.preview
      {assigns}
      code={~S|<.select
      id="countries"
      name="countries"
      label="Countries"
      options={@countries}
      value={["pt", "us", "br", "jp"]}
      multiple
      display="tags"
      tag_overflow="collapse"
      searchable
      clearable
    />|}
    >
      <div class="fl-w-full fl-max-w-sm">
        <Components.select
          id="select-tag-overflow-countries"
          name="countries"
          label="Countries"
          options={@options}
          value={["pt", "us", "br", "jp"]}
          multiple
          display="tags"
          tag_overflow="collapse"
          searchable
          clearable
        />
      </div>
    </.preview>
    """
  end

  def render_section(%{section: :usage, id: :tag} = assigns) do
    assigns = Map.put(assigns, :options, options())

    ~H"""
    <.prose content="The `:tag` slot replaces the inner content of each tag when `display` is `tags`. The base
      still owns the tag wrapper, the remove button, and its accessible name, so the slot only supplies the visual body." />

    <.prose content="The hook clones the slot content for values selected after mount. Keep it presentational: avoid
      interactive elements, LiveView bindings, and duplicate DOM ids." />

    <.preview
      {assigns}
      code={~S|<.select
      id="countries"
      name="countries"
      label="Countries"
      options={@countries}
      value={["pt", "br"]}
      placeholder="Add countries"
      multiple
      display="tags"
      searchable
      clearable
    >
      <:tag :let={option}>
        <span class="fl-inline-flex fl-items-center fl-gap-xs">
          <.icon name="lucide-globe" class="fl-size-sm fl-text-muted" />
          {option.label}
        </span>
      </:tag>
    </.select>|}
    >
      <div class="fl-w-full fl-max-w-sm">
        <Components.select
          id="select-tags-custom"
          name="countries"
          label="Countries"
          options={@options}
          value={["pt", "br"]}
          placeholder="Add countries"
          multiple
          display="tags"
          searchable
          clearable
        >
          <:tag :let={option}>
            <span class="fl-inline-flex fl-items-center fl-gap-xs">
              <Components.icon name="lucide-globe" class="fl-size-sm fl-text-muted" />
              {option.label}
            </span>
          </:tag>
        </Components.select>
      </div>
    </.preview>
    """
  end

  def render_section(%{section: :usage, id: :header_footer} = assigns) do
    assigns = Map.put(assigns, :options, options())

    ~H"""
    <.prose content="The `:header` and `:footer` slots render inside the popup but outside the scrollable listbox. A separator divides each region from the options, so the chrome stays visible while the list scrolls. Use them for context, bulk actions, or a result count." />

    <.preview
      {assigns}
      code={~S|<.select
      id="countries"
      name="countries"
      label="Countries"
      options={@countries}
      value={["pt", "br"]}
      multiple
      searchable
      clearable
    >
      <:header>
        <span class="fl-text-xs fl-text-muted">Country list</span>
      </:header>
      <:footer>
        <span class="fl-text-xs fl-text-muted">2 of 5 selected</span>
      </:footer>
    </.select>|}
    >
      <div class="fl-w-full fl-max-w-sm">
        <Components.select
          id="select-header-footer-countries"
          name="countries"
          label="Countries"
          options={@options}
          value={["pt", "br"]}
          multiple
          searchable
          clearable
        >
          <:header>
            <span class="fl-text-xs fl-text-muted">Country list</span>
          </:header>
          <:footer>
            <span class="fl-text-xs fl-text-muted">2 of 5 selected</span>
          </:footer>
        </Components.select>
      </div>
    </.preview>
    """
  end

  def render_section(%{section: :usage, id: :option} = assigns) do
    assigns = Map.put(assigns, :options, options())

    ~H"""
    <.prose content="The `:option` slot replaces the inner content of every option. The base still owns the option
      wrapper, roles, selection, keyboard, and pointer behavior, so a custom renderer only supplies the visual body.
      Keep it non-interactive: options are not focusable, and a nested button or link would break the combobox." />

    <.preview {assigns} code={&code_option/1}>
      <div class="fl-w-full fl-max-w-sm">
        <Components.select
          id="select-option-country"
          name="country"
          label="Country"
          options={@options}
          value="pt"
          searchable
          clearable
        >
          <:option :let={option}>
            <span class="fl-inline-flex fl-items-center fl-gap-sm">
              <Components.icon name="lucide-globe" class="fl-size-lg fl-text-muted" />
              <span>
                {option.label}
                <span :if={option.description} class="fl-block fl-text-xs fl-text-muted">
                  {option.description}
                </span>
              </span>
            </span>
          </:option>
          <:empty>No countries match that search.</:empty>
        </Components.select>
      </div>
    </.preview>
    """
  end

  def render_section(%{section: :usage, id: :toggle} = assigns) do
    assigns = Map.put(assigns, :options, options())

    ~H"""
    <.prose content="The `:toggle` slot replaces the visible control. The base keeps the combobox input, focus, ARIA, keyboard, popup, and hidden form inputs; the slot owns the border, padding, hover, focus, indicator, and any clear affordance." />

    <.prose content="The slot renders once per option, plus a placeholder item. Only the selected item is displayed; the hook moves `data-selected` as the selection changes, so the toggle stays in sync without a server round-trip. The block receives the option's `label`, `value`, `description`, `keywords`, `selected`, and `option_disabled`, plus the field-level `values`, `selected_options`, `placeholder`, `multiple`, `disabled`, `clear`, and `indicator`." />

    <.prose content="Render `toggle.clear` or `toggle.indicator` from the slot when you want the default clear button or chevron behavior." />

    <.prose content="Inline search needs the visible combobox input, so a custom toggle is for non-searchable selects or `search_mode=&quot;popup&quot;`. Combining the slot with inline search raises." />

    <.preview {assigns} code={code_toggle()}>
      <div class="fl-w-full fl-max-w-sm">
        <Components.select
          id="select-toggle-country"
          name="country"
          label="Country"
          options={@options}
          value="pt"
        >
          <:toggle :let={toggle}>
            <div class="fl-flex fl-items-center fl-gap-sm fl-px-md fl-py-sm fl-border fl-border-default fl-rounded-md fl-bg-surface fl-cursor-pointer">
              <Components.icon name="lucide-globe" class="fl-size-lg fl-text-muted" />
              <span class="fl-flex-1 fl-truncate fl-text-sm">
                {toggle.label || toggle.placeholder}
              </span>
              <Components.icon name="lucide-chevrons-up-down" class="fl-size-sm fl-text-dimmed" />
            </div>
          </:toggle>
        </Components.select>
      </div>
    </.preview>
    """
  end

  def render_section(%{section: :usage, id: :field} = assigns) do
    assigns = Map.put(assigns, :options, options())

    ~H"""
    <.prose content="Pass a `Phoenix.HTML.FormField` to derive `id`, `name`, `value`, and errors. Errors only show
      after the field has been used. The label points at the combobox with `for`, and hint and errors are linked
      with `aria-describedby`." />

    <.preview
      {assigns}
      code={~S|<.select
      id="country"
      name="country"
      label="Country"
      options={@countries}
      errors={["is not supported in your region"]}
    />|}
    >
      <div class="fl-w-full fl-max-w-sm">
        <Components.select
          id="select-field-country"
          name="country"
          label="Country"
          hint="We use this to calculate tax."
          options={@options}
          errors={["is not supported in your region"]}
        />
      </div>
    </.preview>

    <.prose content="Use `required` to expose `aria-required`. The component does not add a native `required` to the
      hidden inputs; server-side validation remains the source of truth." />
    """
  end

  def render_section(%{section: :usage, id: :disabled} = assigns) do
    assigns = Map.put(assigns, :options, options())

    ~H"""
    <.prose content="`disabled` disables the input and the hidden inputs and removes the popup from interaction.
      `clearable` adds a clear button that appears only while a value is selected; clearing a multiple select removes
      every selected value." />

    <.preview
      {assigns}
      code={
        ~S|<.select id="country" name="country" label="Country" options={@countries} value="pt" disabled />
    <.select id="countries" name="countries" label="Countries" options={@countries} multiple clearable />|
      }
    >
      <div class="fl-grid-cols-1 fl-w-full fl-max-w-sm fl-gap-xl">
        <Components.select
          id="select-disabled-plan"
          name="plan"
          label="Plan"
          options={@options}
          value="pt"
          disabled
        />

        <Components.select
          id="select-clearable-roles"
          name="roles"
          label="Roles"
          options={@options}
          multiple
          clearable
        />
      </div>
    </.preview>
    """
  end

  def render_section(%{section: :usage, id: :native} = assigns) do
    ~H"""
    <.prose content={
      ~S{Use `input type="select"` for a native menu when the options are simple, when the form must
      work without JavaScript, or when the platform picker is the right experience on touch devices. The native
      control keeps its popup, keyboard behavior, and form semantics for free.}
    } />

    <.prose content="Use this component when you need custom option content, filtering, tags, or a popup that
      matches the rest of the system. The custom select needs its JavaScript hook; the native select does not." />

    <.prose content="The two share the field contract: `field`, `label`, `hint`, `errors`, `disabled`, `required`,
      and `name`. See the [input page](/components/input) for the native select." />
    """
  end

  def render_section(%{section: :examples, id: :form} = assigns) do
    assigns = Map.put(assigns, :options, options())

    ~H"""
    <.prose content="A complete form binds two fields. `phx-change` belongs on the form; the select dispatches a
      form change through its combobox input, so the server receives the current hidden values." />

    <.preview
      {assigns}
      code={~S|<.form for={@form} phx-change="validate">
      <.select field={@form[:country]} label="Country" options={@countries} searchable clearable />
      <.select field={@form[:countries]} label="Countries" options={@countries} multiple searchable clearable />
    </.form>|}
    >
      <form class="fl-w-full fl-max-w-sm fl-stack fl-gap-lg">
        <Components.select
          id="select-form-country"
          name="profile[country]"
          label="Country"
          options={@options}
          value="pt"
          searchable
          clearable
        />
        <Components.select
          id="select-form-countries"
          name="profile[countries]"
          label="Countries"
          options={@options}
          value={["pt"]}
          multiple
          searchable
          clearable
        />
      </form>
    </.preview>
    """
  end

  @impl true
  def parts_demo(assigns) do
    ~H"""
    <div class="fl-w-full fl-max-w-sm">
      <Components.select
        id={"#{@parts_id}-country"}
        name={"#{@parts_id}-country"}
        label="Country"
        hint="Where you pay tax."
        placeholder="Select a country"
        options={options()}
        value="pt"
        searchable
        clearable
      />
    </div>
    """
  end

  defp options do
    [
      %{value: "pt", label: "Portugal", description: "Lisbon", keywords: ["lisboa"]},
      %{value: "us", label: "United States", description: "Americas"},
      %{value: "br", label: "Brazil", description: "São Paulo", keywords: ["sao paulo"]},
      %{value: "jp", label: "Japan", description: "Tokyo"},
      %{value: "aq", label: "Antarctica", description: "South Pole", disabled: true}
    ]
  end

  defp code_toggle do
    ~S"""
    <.select
      id="country"
      name="country"
      label="Country"
      options={@countries}
      value="pt"
    >
      <:toggle :let={toggle}>
        <div class="fl-flex fl-items-center fl-gap-sm fl-px-md fl-py-sm fl-border fl-border-default fl-rounded-md fl-bg-surface fl-cursor-pointer">
          <.icon name="lucide-globe" class="fl-size-lg fl-text-muted" />
          <span class="fl-flex-1 fl-truncate fl-text-sm">
            {toggle.label || toggle.placeholder}
          </span>
          <.icon name="lucide-chevrons-up-down" class="fl-size-sm fl-text-dimmed" />
        </div>
      </:toggle>
    </.select>
    """
  end

  defp server_search_heex do
    ~S|<.select
      id="country"
      name="country"
      label="Country"
      options={@countries}
      placeholder="Search countries"
      searchable
      on_search="search_countries"
      search_debounce={300}
      loading={@loading}
      empty_message="No countries found for %{query}."
    />|
  end

  defp server_search_handler do
    ~S|def handle_event("search_countries", %{"query" => query}, socket) do
      socket = assign(socket, query: query, loading: true)

      {:noreply,
       start_async(socket, {:search_countries, query}, fn ->
         Countries.search(query)
       end)}
    end

    def handle_async({:search_countries, query}, {:ok, countries}, socket) do
      if socket.assigns.query == query do
        {:noreply, assign(socket, countries: countries, loading: false)}
      else
        {:noreply, socket}
      end
    end

    def handle_async({:search_countries, _query}, {:exit, _reason}, socket) do
      {:noreply, assign(socket, loading: false)}
    end|
  end

  defp code_basic(props) do
    Snippet.component(
      ".select",
      [
        ~s(id="country"),
        ~s(name="country"),
        ~s(label="Country"),
        ~s(hint="Where you pay tax."),
        ~s(placeholder="Select a country"),
        ~s(options={@countries}),
        ~s(value="pt"),
        Snippet.attr("size", props.size, "md"),
        Snippet.attr("radius", props.radius, "md"),
        Snippet.flag("searchable", props.searchable),
        Snippet.flag("clearable", props.clearable)
      ]
    )
  end

  defp code_option(_props) do
    Snippet.tag(
      ".select",
      [
        ~s(id="country"),
        ~s(name="country"),
        ~s(label="Country"),
        ~s(options={@countries}),
        ~s(searchable),
        ~s(clearable)
      ],
      """
      <:option :let={option}>
        <span class="fl-inline-flex fl-items-center fl-gap-sm">
          <.icon name="lucide-globe" class="fl-size-lg fl-text-muted" />
          {option.label}
        </span>
      </:option>
      <:empty>No countries match that search.</:empty>
      """
    )
  end
end
