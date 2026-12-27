defmodule FlintUIDocsWeb.Nav do
  @moduledoc """
  Source of truth for the docs navigation.
  """

  @doc """
  Returns the top-level sections in display order.
  """
  def sections do
    []
  end

  @doc """
  Returns the breadcrumb trail for a page as `[%{label: label, path: path}]`.

  Every crumb points at a LiveView route, not a section-root redirect, so
  clicking one keeps the current LiveView session alive.
  """
  def breadcrumbs(section_id, page_id \\ nil)

  def breadcrumbs(:templates, nil), do: []

  def breadcrumbs(:templates, _page_id) do
    []
  end

  def breadcrumbs(_section_id, _page_id) do
    []
  end
end
