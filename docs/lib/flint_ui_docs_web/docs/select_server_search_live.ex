defmodule FlintUIDocsWeb.Docs.SelectServerSearchLive do
  @moduledoc false

  use FlintUIDocsWeb, :live_view

  alias FlintUIDocsWeb.Components

  @countries [
    %{value: "ar", label: "Argentina", description: "Buenos Aires"},
    %{value: "au", label: "Australia", description: "Oceania"},
    %{value: "at", label: "Austria", description: "Vienna"},
    %{value: "br", label: "Brazil", description: "São Paulo", keywords: ["sao paulo"]},
    %{value: "ca", label: "Canada", description: "North America"},
    %{value: "cl", label: "Chile", description: "Santiago"},
    %{value: "cn", label: "China", description: "Beijing"},
    %{value: "co", label: "Colombia", description: "Bogotá", keywords: ["bogota"]},
    %{value: "hr", label: "Croatia", description: "Zagreb"},
    %{value: "cz", label: "Czechia", description: "Prague"},
    %{value: "dk", label: "Denmark", description: "Copenhagen"},
    %{value: "eg", label: "Egypt", description: "Cairo"},
    %{value: "fi", label: "Finland", description: "Helsinki"},
    %{value: "fr", label: "France", description: "Paris"},
    %{value: "de", label: "Germany", description: "Berlin"},
    %{value: "gr", label: "Greece", description: "Athens"},
    %{value: "in", label: "India", description: "New Delhi"},
    %{value: "id", label: "Indonesia", description: "Jakarta"},
    %{value: "ie", label: "Ireland", description: "Dublin"},
    %{value: "it", label: "Italy", description: "Rome"},
    %{value: "jp", label: "Japan", description: "Tokyo"},
    %{value: "ke", label: "Kenya", description: "Nairobi"},
    %{value: "mx", label: "Mexico", description: "Mexico City"},
    %{value: "ma", label: "Morocco", description: "Rabat"},
    %{value: "nl", label: "Netherlands", description: "Amsterdam"},
    %{value: "nz", label: "New Zealand", description: "Oceania"},
    %{value: "ng", label: "Nigeria", description: "Abuja"},
    %{value: "no", label: "Norway", description: "Oslo"},
    %{value: "pt", label: "Portugal", description: "Lisbon", keywords: ["lisboa"]},
    %{value: "za", label: "South Africa", description: "Pretoria"},
    %{value: "kr", label: "South Korea", description: "Seoul"},
    %{value: "es", label: "Spain", description: "Madrid"},
    %{value: "se", label: "Sweden", description: "Stockholm"},
    %{value: "ch", label: "Switzerland", description: "Bern"},
    %{value: "th", label: "Thailand", description: "Bangkok"},
    %{value: "tr", label: "Türkiye", description: "Ankara", keywords: ["turkey"]},
    %{value: "ae", label: "United Arab Emirates", description: "Abu Dhabi"},
    %{value: "gb", label: "United Kingdom", description: "London"},
    %{value: "us", label: "United States", description: "Washington, D.C."},
    %{value: "vn", label: "Vietnam", description: "Hanoi"}
  ]

  @impl true
  def mount(_params, _session, socket) do
    {:ok, assign(socket, countries: @countries, loading: false, query: nil)}
  end

  @impl true
  def handle_event("search_countries", %{"query" => query}, socket) do
    socket = assign(socket, query: query, loading: true)

    {:noreply,
     start_async(socket, {:search_countries, query}, fn ->
       # A little latency makes the loading row visible in the docs. Replace
       # this task with the real lookup; the event contract stays the same.
       Process.sleep(350)
       search(query)
     end)}
  end

  @impl true
  def handle_async({:search_countries, query}, {:ok, countries}, socket) do
    if socket.assigns.query == query do
      {:noreply, assign(socket, countries: countries, loading: false)}
    else
      {:noreply, socket}
    end
  end

  def handle_async({:search_countries, _query}, {:exit, _reason}, socket) do
    {:noreply, assign(socket, loading: false)}
  end

  @impl true
  def render(assigns) do
    ~H"""
    <Components.select
      id="select-server-search-country"
      name="country"
      label="Country"
      options={@countries}
      placeholder="Search countries"
      searchable
      on_search="search_countries"
      search_debounce={300}
      loading={@loading}
      empty_message="No countries found for %{query}."
      clearable
    />
    """
  end

  defp search(""), do: @countries

  defp search(query) do
    query = query |> String.trim() |> String.downcase()

    Enum.filter(@countries, fn country ->
      [country.label, country.description | Map.get(country, :keywords, [])]
      |> Enum.any?(&String.contains?(String.downcase(&1), query))
    end)
  end
end
