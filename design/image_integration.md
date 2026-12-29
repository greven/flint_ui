# Responsive images with FlintUI.Image and the `image` package (planned guide)

## Status

Planned guide content, not yet published. Written as the future
`guides/` page (for example `guides/images.md`, registered in
`guides/manifest.exs` when the docs design settles — the manifest test
asserts the exact navigation, so do not add the file before registering
it). Kept in `design/` until then.

## The split

FlintUI renders; the pipeline optimizes. `FlintUI.Base.Image` /
`FlintUI.Styled.Image` take plain HTML image attributes — `src`, `srcset`,
`sizes`, `width`, `height`, `placeholder_src`, and `:source` slots — and
add loading states, a blur placeholder, and an error fallback. Generating
those attributes is a server-side job, and the [`image`](https://hex.pm/packages/image)
package (vix/libvips) is the natural tool for it. FlintUI does not depend
on it: the integration is by convention, because the component's attribute
contract is exactly what an image pipeline outputs.

## The pipeline

For each uploaded image, generate and store:

1. **Responsive variants** — one file per width step, in each format you
   serve. With `image`:

   ```elixir
   {:ok, img} = Image.open(upload_path)

   for width <- [480, 768, 1200, 1600] do
     {:ok, thumb} = Image.thumbnail(img, width)
     :ok = Image.write(thumb, "#{base}-#{width}.avif", quality: 60)
     :ok = Image.write(thumb, "#{base}-#{width}.webp", quality: 80)
     :ok = Image.write(thumb, "#{base}-#{width}.jpg", quality: 85)
   end
   ```

   `Image.thumbnail/3` fits the image inside the given width (pass
   `{width, height}` to fill a box, or combine with `Image.center_crop/4`
   for fixed-ratio crops). `Image.write/3` picks the encoder from the
   target extension.

2. **A tiny placeholder** — a low-resolution variant for `placeholder_src`:

   ```elixir
   {:ok, tiny} = Image.thumbnail(img, 24)
   {:ok, blur_jpeg} = Image.write(tiny, :memory, suffix: ".jpg", quality: 40)
   placeholder_src = "data:image/jpeg;base64," <> Base.encode64(blur_jpeg)
   ```

   A data URI avoids an extra request; a stored file works too. The
   alternative is `Image.Blurhash.encode/2`, decoding the hash client-side
   — heavier, but tiny to store. The component only needs the resulting
   URL or data URI.

3. **Metadata** — persist next to the attachment: the intrinsic
   `width`/`height` of the original (these become the component's required
   `width`/`height`), the variant widths, and the placeholder.

## Mapping pipeline output to the component

| Pipeline output | Component input |
| --- | --- |
| Largest/best variant URL | `src` |
| Original intrinsic dimensions | `width`, `height` (required) |
| Per-width variant URLs | `srcset` (via `rest`) + `sizes` |
| Per-format variant sets | `:source` slots (`type`, `srcset`, `sizes`) |
| Tiny placeholder URL or data URI | `placeholder_src` |
| — | `:fallback` slot for the error state |

## Render example

```heex
<.image
  src={@image.jpg_1600}
  alt={@image.alt}
  width={@image.width}
  height={@image.height}
  placeholder_src={@image.placeholder_src}
  srcset="#{@image.jpg_480} 480w, #{@image.jpg_768} 768w, #{@image.jpg_1200} 1200w, #{@image.jpg_1600} 1600w"
  sizes="(max-width: 768px) 100vw, 768px"
  loading="lazy"
>
  <:source
    type="image/avif"
    srcset="#{@image.avif_480} 480w, #{@image.avif_768} 768w, #{@image.avif_1200} 1200w, #{@image.avif_1600} 1600w"
    sizes="(max-width: 768px) 100vw, 768px"
  />
  <:source
    type="image/webp"
    srcset="#{@image.webp_480} 480w, #{@image.webp_768} 768w, #{@image.webp_1200} 1200w, #{@image.webp_1600} 1600w"
    sizes="(max-width: 768px) 100vw, 768px"
  />
  <:fallback>
    <span>Image unavailable</span>
  </:fallback>
</.image>
```

## Guidance to include in the published guide

- `width`/`height` are the original's intrinsic dimensions; the browser
  uses them to reserve the box and derive the aspect ratio, which is what
  prevents layout shift.
- `sizes` must match the layout: it tells the browser which variant to
  pick before loading. Get it wrong and the srcset does nothing.
- `loading="lazy"` for below-the-fold images; keep the LCP image eager
  (`fetchpriority="high"` via `rest`) and consider preloading it.
- The styled `fit` prop only matters when CSS sizes the image differently
  from its intrinsic ratio (fixed-height cards, cover crops).
- Everything here is optional: a plain `<.image src={url} alt={alt}
  width={w} height={h} />` with no pipeline is a valid usage.
