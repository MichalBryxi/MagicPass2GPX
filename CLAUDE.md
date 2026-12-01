# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## What this is

A single Ruby script (`index.rb`) that scrapes the station list from https://www.magicpass.ch/en/stations, geocodes each station via the geocode.maps.co API, and writes:

- `Magic Pass.gpx`: one waypoint per station. The name includes the snow figure (`❄️ x/y km`), and `sym` holds an icon code for the open/closed/partial status.
- `Magic Pass.preview.geojson`: GeoJSON points with `marker-color` for GitHub's map renderer.

## Commands

```sh
bundle install
cp .env.example .env   # set API_KEY (geocode.maps.co key)
bundle exec ruby index.rb
```

`.ruby-version` pins Ruby 3.4.1 for local use (rbenv); CI uses the latest 3.4.x via `ruby-version: "3.4"` in the workflow, because new runner images only ship the latest patch release. There are no tests or linter.

A full run takes a few minutes. `geocode_string` sleeps 1 s per API call to respect throttling, and each station can try several queries.

## How it works

- **Scraping** depends on Tailwind-style CSS class selectors (`STATION_CSS`, `COUNTY_CSS`, `STATUS_CSS`, `SNOW_CSS` at the top of `index.rb`). When magicpass.ch changes its markup, these are what break; symptoms are an empty or partial output. The snow value is the *second* `.font-bold` match inside the station block.
- **Geocoding** (`geocode`): it tries `QUERY_OVERRIDES[name]` first, then `"county, name"`, then `name`, then, if the name contains brackets or dashes, each captured fragment. Requests are limited to CH/FR/IT and the `BBOX` around the Magic Pass area. Results are also filtered against `BBOX` in Ruby, because geocode.maps.co may not honour the Nominatim `viewbox`/`bounded` params. Within one response, a result whose `display_name` contains the station's canton or country wins. When a station lands in the wrong place, add a `QUERY_OVERRIDES` entry; the station's magicpass.ch page usually names the real village.
- **Testing geocoding without an API key**: geocode.maps.co is backed by Nominatim, so a full run can go to public Nominatim through a `-r` preload that rewrites `URI.open` URLs (adding `format=json` and a User-Agent). Do this in a copy of the repo so the tracked outputs aren't overwritten.
- **Status mapping**: the scraped status text (`Open` / `Closed` / `Partially`) is symbolized and looked up in `STATUS_ICONS` / `STATUS_COLORS`. Unknown statuses fall back to `unknown` / grey.

## CI / auto-refresh

`.github/workflows/run-and-commit.yml` runs every Sunday at 17:00 UTC and on manual dispatch. It:

1. writes `.env` from the `API_KEY` secret,
2. runs the script,
3. replaces the block between `<!-- BEGIN: AUTO-GEOJSON -->` and `<!-- END: AUTO-GEOJSON -->` in `README.md` with the preview GeoJSON (inline Python),
4. commits everything as `chore: refresh outputs & README [skip ci] <date>` and pushes to `main` with rebase and retry.

Implications:
- Don't edit the README's AUTO-GEOJSON block by hand, and keep both marker comments intact.
- Most commits on `main` are these bot refreshes. Pull before working, because the GPX, GeoJSON and README change weekly.
- Changing output filenames requires updating `PREVIEW_PATH` in the workflow and the README link.

`CHANGELOG.md` uses Keep a Changelog style for user-visible changes.
