# frozen_string_literal: true

require 'nokogiri'
require 'open-uri'
require 'addressable/template'
require 'json'
require 'gpx'
require 'dotenv/load'

LIST_URL          = 'https://www.magicpass.ch/en/stations'
GEOCODE_TEMPLATE  = 'https://geocode.maps.co/search/{?query*}'
OUTPUT_GPX        = './Magic Pass.gpx'
OUTPUT_PREVIEW    = './Magic Pass.preview.geojson'

STATION_CSS       = '.rounded-aio-block.overflow-hidden.group.border.relative'
COUNTY_CSS        = '.text-gray-500.text-xs.block.break-words'
STATUS_CSS        = '.opening-state'
SNOW_CSS          = '.flex.gap-x-6.items-center .font-bold'

STATUS_ICONS = {
  Open:      { icon: 'z-ico13' },
  Closed:    { icon: 'z-ico02' },
  Partially: { icon: 'z-ico20' }
}.freeze

# Minimal color map for GitHub’s map renderer (points only)
STATUS_COLORS = {
  Open:      '#00cc66', # green
  Closed:    '#cc3333', # red
  Partially: '#ffcc00'  # yellow
}.freeze

API_KEY = ENV['API_KEY']

gpx_file = GPX::GPXFile.new
geojson_features = []

# -------- scrape --------
list_page    = Nokogiri::HTML(URI.open(LIST_URL))
station_divs = list_page.css(STATION_CSS)

places = station_divs.map do |station|
  {
    name:   station['title'].to_s.strip,
    county: station.at_css(COUNTY_CSS)&.text.to_s.strip,
    state:  station.at_css(STATUS_CSS)&.text.to_s.strip,
    snow:   station.css(SNOW_CSS)[1]&.text&.strip
  }
end

# -------- geocode helpers --------
# All Magic Pass stations are in CH / FR / IT, roughly between Lake Geneva and
# Central Switzerland. Results outside this box are wrong matches (e.g. a
# "Les Rochers" in Canada), so we ask the API to stay inside it and also
# double-check every result ourselves.
COUNTRY_CODES = 'ch,fr,it'
BBOX = { lat_min: 45.3, lat_max: 47.9, lon_min: 5.4, lon_max: 10.6 }.freeze

# Station names that are brand names rather than places. The value is tried
# as the first query; the regular fallback chain still runs after it.
QUERY_OVERRIDES = {
  'Jura-sur-Léman (Transfrontalier)' => 'La Dôle',    # La Dôle (CH) / Tuffes (F) area
  'Les Mosses-La Lécherette'         => 'Col des Mosses', # plain "Les Mosses" hits a hamlet above Montreux
  'Bergbahnen Gstaad'                => 'Gstaad',
  'Espace Dent-Blanche (La Forclaz)' => 'La Forclaz, Evolène', # not La Forclaz near Thonon (F)
  'Les Rochers - de - Naye'          => 'Rochers de Naye', # geocode.maps.co returns "Les Rochers" near Pontarlier
  'Schwanden'                        => 'Schwanden, Sigriswil' # above Lake Thun, next to Wilerallmi
}.freeze

def geocode(name, county)
  clean = name.gsub(/\s+-\s+/, '-') # "Les Rochers - de - Naye" -> "Les Rochers-de-Naye"
  queries = [QUERY_OVERRIDES[name], "#{county}, #{clean}", clean].compact
  if (m = clean.match(/(.*)[\(-](.*)[\)-](.*)/))
    queries.concat(m.captures.map(&:strip))
  end
  # Prefer a result in the station's canton/country, even if it comes from a
  # later query; only fall back to an in-area result from elsewhere.
  fallback = nil
  queries.uniq.each do |q|
    results = geocode_string(q)
    match = results.find { |r| matches_county?(r, county) }
    return match if match
    fallback ||= results.first
  end
  fallback
end

def in_bbox?(result)
  lat = result['lat'].to_f
  lon = result['lon'].to_f
  lat.between?(BBOX[:lat_min], BBOX[:lat_max]) && lon.between?(BBOX[:lon_min], BBOX[:lon_max])
end

# Canton/country names as they appear in the API's display_name.
COUNTY_ALIASES = { 'Italy' => 'Italia' }.freeze

def matches_county?(result, county)
  tokens = county.to_s.split('/').map(&:strip).reject(&:empty?)
  tokens.any? { |t| result['display_name'].to_s.include?(COUNTY_ALIASES.fetch(t, t)) }
end

# Returns all in-area results for the query (possibly empty).
def geocode_string(query_string)
  return [] if query_string.strip.empty?
  sleep 1 # be gentle
  template = Addressable::Template.new(GEOCODE_TEMPLATE)
  uri = template.expand(query: {
    q: query_string,
    countrycodes: COUNTRY_CODES,
    viewbox: [BBOX[:lon_min], BBOX[:lat_max], BBOX[:lon_max], BBOX[:lat_min]].join(','),
    bounded: 1,
    api_key: API_KEY
  })
  JSON.parse(URI.open(uri).read).select { |r| in_bbox?(r) }
rescue StandardError => e
  warn "Error geocoding '#{query_string}': #{e.message}"
  []
end

# -------- build GPX + GeoJSON --------
places.each do |place|
  data = geocode(place[:name], place[:county])
  if data
    state_key     = place[:state].to_s.strip.to_sym
    icon_info     = STATUS_ICONS[state_key] || { icon: 'unknown' }
    marker_color  = STATUS_COLORS[state_key] || '#808080'

    lat = data['lat'].to_f
    lon = data['lon'].to_f

    # GPX waypoint
    gpx_file.waypoints << GPX::Waypoint.new(
      name: "#{place[:name]}, ❄️ #{place[:snow]}",
      sym:  icon_info[:icon],
      lat:  lat,
      lon:  lon,
      desc: data['display_name']
    )

    # GeoJSON point (only marker-color; no emojis, no polygons)
    geojson_features << {
      type: 'Feature',
      geometry: { type: 'Point', coordinates: [lon, lat] },
      properties: {
        name: place[:name],
        county: place[:county],
        status: place[:state],
        snow: place[:snow],
        'marker-color' => marker_color
      }
    }

    puts "✓ #{place[:name]} (#{place[:state]})"
  else
    puts "✗ #{place[:name]} (geocode failed)"
  end
end

# -------- write outputs --------
gpx_file.write(OUTPUT_GPX)
File.write(
  OUTPUT_PREVIEW,
  JSON.dump({ type: 'FeatureCollection', features: geojson_features })
)

puts "Wrote GPX:     #{OUTPUT_GPX}"
puts "Wrote preview: #{OUTPUT_PREVIEW}"