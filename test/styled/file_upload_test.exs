defmodule FlintUI.Styled.FileUploadTest do
  use FlintUI.StyledCase, async: true

  alias Phoenix.LiveView.{UploadConfig, UploadEntry}

  setup_all do
    wrapper =
      compile_wrapper!(:file_upload, ~S'''
      def basic(assigns) do
        ~H"""
        <.file_upload
          upload={@upload}
          label="Files"
          description="PNG or JPG."
          size={@size}
          radius={@radius}
          class={@class}
        />
        """
      end

      def slots(assigns) do
        ~H"""
        <.file_upload upload={@upload} label="Files">
          <:icon><span id="slot-icon">+</span></:icon>
          <:entry :let={file}>
            <span id={"slot-entry-" <> file.entry.ref}>{file.name}</span>
          </:entry>
        </.file_upload>
        """
      end
      ''')

    %{wrapper: wrapper, upload: upload()}
  end

  defp upload do
    %UploadConfig{
      name: :files,
      ref: "phx-upload-files",
      max_entries: 1,
      max_file_size: 5_242_880,
      accept: ".png,.jpg",
      auto_upload?: false,
      entries: [
        %UploadEntry{
          ref: "0",
          upload_ref: "phx-upload-files",
          upload_config: :files,
          uuid: "uuid-0",
          valid?: true,
          done?: false,
          progress: 20,
          client_name: "photo.png",
          client_size: 1_000,
          client_type: "image/png"
        }
      ],
      errors: []
    }
  end

  defp defaults(overrides \\ %{}) do
    Map.merge(
      %{size: "md", radius: "md", class: nil},
      Map.new(overrides)
    )
  end

  test "maps size, radius, and field hooks onto the root", %{wrapper: wrapper, upload: upload} do
    document = render(wrapper, :basic, Map.put(defaults(), :upload, upload))

    assert attr(document, :file_upload, "data-element") == ["file_upload"]
    assert attr(document, :file_upload, "data-file_upload") == [""]
    assert attr(document, :file_upload, "data-field") == [""]
    assert attr(document, :file_upload, "data-size") == ["md"]
    assert attr(document, :file_upload, "data-radius") == ["md"]
  end

  test "renders size and radius values on the root", %{wrapper: wrapper, upload: upload} do
    document =
      render(wrapper, :basic, defaults(size: "lg", radius: "xl") |> Map.put(:upload, upload))

    assert attr(document, :file_upload, "data-size") == ["lg"]
    assert attr(document, :file_upload, "data-radius") == ["xl"]
  end

  test "forwards the icon and entry slots", %{wrapper: wrapper, upload: upload} do
    document = render(wrapper, :slots, %{upload: upload})

    assert LazyHTML.text(LazyHTML.query(document, "#slot-icon")) == "+"
    assert LazyHTML.text(LazyHTML.query(document, "#slot-entry-0")) == "photo.png"
  end
end
