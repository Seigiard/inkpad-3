# 0019 Use Kaft as the only third-party reader

Accepted 2027-01-01. Supersedes the fallback in [0001](0001-separate-readers.md).

Keep Kaft in its existing directory with its own settings and updater restrictions. Remove standalone KOReader, its desktop entry and its file associations. Keep the firmware handlers and the [private rollback copy](../recovery.md#undo-the-standalone-koreader-removal).

Kaft 1.2.6 skips the cover plugin unless the `plugins_disabled` table in `applications/kaft/settings.reader.lua` contains `["coverimage"] = false`. Preserve the other entries. Set these top-level fields in the same file.

```lua
["cover_image_enabled"] = true,
["cover_image_format"] = "bmp",
["cover_image_path"] = "/mnt/ext1/system/logo/offlogo/cover.bmp",
["cover_image_grayscale"] = true,
["cover_image_background"] = "white",
```

The previous exporter wrote JPEG bytes under a BMP name. Select BMP explicitly. On opening a book the plugin exports the cover and requests a firmware startup image through `iv2sh WriteStartupLogo`. Both firmware logo preferences remain at `@logo_none`. Verify the file format and the visible boot result separately. Sleep uses the firmware lock overlay.
