# Changelog

## [0.5.2] - 2026-12-01

### Fixed

- A geocoding result in the station's own canton/country now wins over results from elsewhere in the area, even if it comes from a later search term. geocode.maps.co had put Les Rochers-de-Naye near Pontarlier (F).
- Added search terms for Les Rochers-de-Naye (→ Rochers de Naye) and Espace Dent-Blanche (La Forclaz) (→ La Forclaz, Evolène; it was placed near Thonon, F).

## [0.5.1] - 2026-12-01

### Fixed

- Geocoding is now limited to CH/FR/IT within the Magic Pass area, and results outside it are rejected. Fixes Jura-sur-Léman (was in Romania), Les Rochers-de-Naye (Canada) and San Domenico (Abruzzo instead of Varzo).
- Better search terms for stations whose names aren't place names: Jura-sur-Léman → La Dôle, Les Mosses-La Lécherette → Col des Mosses, Bergbahnen Gstaad → Gstaad, Schwanden → Schwanden (Sigriswil). All 95 stations are now placed.

## [0.5.0] - 2026-12-01

### Added

- Weekly automated refresh via GitHub Actions (Sundays 19:00 Europe/Zurich), committing the updated GPX.
- `Magic Pass.preview.geojson` with status-coloured markers, rendered as a map in the README.

### Changed

- Bumped all dependencies to latest: nokogiri 1.19, addressable 2.10, gpx 1.2.2, dotenv 3.2, csv 3.3.7, Bundler 4.1.
- Gemfile constraints loosened to minor-level (`~> x.y`) so patch/minor updates need no Gemfile edits.

### Removed

- Legacy `Magic Pass.geojson` (no longer produced).

### Fixed

- Scheduled CI runs failing since 2026-11-08: `ubuntu-latest` (26.04) only ships the latest Ruby patch per series, so CI now uses Ruby `3.4` instead of the exact 3.4.1 pin.

## [0.4.2] - 2024-01-14

### Added

- Snow levels are now with cute snowflake emoji.

### Fixed

- Script is now more resilient by being able to work with dashes in place name (as well as with brackets).

## [0.4.1] - 2023-12-30

### Fixed

- Snow situation is now directly in point name.

## [0.4.0] - 2023-12-30

### Fixed

- Geolocation provider now requires API_KEY.
- Correctly implemented waiting for API throttling.

### Added

- GPX description now contains current snow conditions.

## [0.3.0] - 2023-06-23

### Added

- The logging output now shows three emojis to tell the state of given place:
   - 🚪 - closed
   - 🪂 - open
   - 🤷 - partially open

## [0.2.1] - 2023-05-25

### Fixed

- Rubygem `gpx` is now not pinned to GitHub URL, but [to v1.1.0](https://github.com/dougfales/gpx/issues/48#event-9285426721)

## [0.2.0] - 2023-05-20

### Added

- Add symbols to distinguish **currently** open vs closed places.
  - Symbols are chosen against standard [Locus](https://www.locusmap.app/) icons.
  - Closed is red cross.
  - Open is green circle.
  - Partially open is yellow triangle.
- Script now shows which places were correctly geocoded and which not.

### Fixed

- Some places with complex names were not correctly geocoded.

## [0.1.0] - 2023-05-10

### Added

- Initial implementation.