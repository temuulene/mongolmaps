# mongolmaps 0.3.0

## Changes in behaviour

* `mn_leaflet()` now defaults to keyless `"Esri.WorldGrayCanvas"` basemap tiles
  instead of `"CartoDB.Positron"`.
* Using `bins` with `midpoint` is now an error instead of silently ignoring
  `midpoint`, and values outside explicit cut points now give a warning.
* `mn_cache_clear()` rejects unknown layers.

## New features

* `mn_leaflet()` gains `palette` and `legend_title` arguments and accepts
  `tiles = NULL` for a tile-free background. It also draws point and line
  layers, not only polygons.
* `mn_roads()`, `mn_railways()` and `mn_airports()` gain `lang`, and all
  OpenStreetMap layers follow `getOption("mongolmaps.lang")`, as documented.
* `mn_join()`, `mn_match()` and `mn_erase_water()` are faster, with the same
  results. Codes no longer go through name matching, name lookups use an index,
  and only units that contain water are cut.
* Reworked all English and Mongolian guides with clearer examples, readable
  legends, complete district charts and an interactive khoroo map.

## Bug fixes in maps

* `mn_map()`, `mn_leaflet()` and the inset maps now accept a column name as a
  string (`fill = "area_km2"`) and a colour or `label` flag held in a variable.
  These drew every unit in one colour or labelled every unit "TRUE" or "FALSE".
* `mn_map()` draws point and line layers in their `fill` colours instead of
  white.
* `mn_map()` and `mn_leaflet()` give a clear error for empty layers, and
  `mn_leaflet()` for layers that mix geometry types.
* `mn_leaflet()` draws columns with only missing values, or with infinite
  values, instead of stopping.
* Legends for `bins` print cut points in full (`12345`, not `1.23e+04`), and
  automatic bins (`bins = <number>`) no longer add empty open-ended classes at
  both ends of the legend.
* Inset maps keep the level order of factor fills.
* Fixed shifted raster pixels across empty rows or columns, including terrain
  maps of detached Ulaanbaatar districts. Empty cells remain transparent.

## Bug fixes in joins, names and layers

* `mn_aimags(region = "Khangai")` returns the region's aimags. The name was
  taken for the soum Khangai, which gave an empty map.
* `mn_bags()` keeps the aimag limit when several aimags and a soum are given,
  and checks `path` before reading.
* `mn_cache_list()` names the layer of unpacked archive files, and
  `mn_cache_verify()` returns unnamed columns.
* `mn_erase_water()` and clipping with `within` handle geometry collections
  and features that only touch the border.
* `mn_join()` works when `data` has both a column that clashes with the
  boundaries and one with the same name plus `.data`.
* `mn_join()` no longer drops khoroos or bags numbered 1 to 5 when `within`
  names a district or soum; these numbers were taken for region codes.
* `mn_join()` no longer fills Ulaanbaatar from the region row when `within`
  leaves Ulaanbaatar out. The region row now also stands in for a missing
  capital row when the table has no numeric columns, and the audit keeps how
  that row was matched.
* `mn_match()` keeps missing values apart from the text `"NA"`.
* `mn_provenance()` and `mn_citation()` no longer attach `khoroo-map`
  attribution to soum-only maps that exclude Ulaanbaatar districts, and
  `mn_leaflet()` now falls back to `pcode`/`type` attribution (matching
  `mn_map()`) when provenance attributes are stripped by `rbind()` or
  `dplyr::bind_rows()`.
* Remote 90 m elevation and 10 m land cover reads no longer stop when the
  connectivity probe fails on networks where HTTPS still works.
* Errors from internal checks now name the function you called.

# mongolmaps 0.2.0

* Raster summaries now use fractional cell coverage by default; empty coverage
  returns NA. Median extraction explicitly requires exact = FALSE. Population
  export reprojection preserves the retained native-grid total and records its
  normalization; native-grid extraction remains recommended for analysis.
* Joins respect global geographic scope during matching and level detection.
  Ulaanbaatar region/capital records are reconciled within statistical strata,
  with explicit value columns, conflict policies and inspectable row decisions.
* Added strict joins, duplicate-key controls, detailed name matching and
  `mn_join_audit()`.
* Bag imports dissolve multipart records, measure areas, check whole-polygon
  nesting and refresh after file changes. Registered bags also work as clipping
  targets and appear as available in the code dictionary.
* Added `mn_provenance()`, `mn_vintages()` and boundary-version validation.
  The catalog reports the available snapshot honestly; no historical geometry
  has been added. Thematic captions and leaflet credits use source metadata.
* Cache downloads are verified and replaced with rollback on publication
  failure. Failed protected-area refreshes retain valid cached data. Archive
  extraction is checked; old revisions are retained until explicitly cleared.
* Added `mn_assets()`, WorldPop asset prefetch/clearing and
  `mn_cache_verify()`. Partial cloud-tile coverage errors by default.
* Added `mn_inset_ub()`, `mn_map_ub()`, shared map limits/breaks, binned and
  diverging polygon scales, `mn_ub_grid` and `mn_erase_water()`. Insets preserve
  analytical coordinates, and large raster maps limit display work before
  reprojection.
* Added an audited-workflows guide and corrected boundary source, CRS and
  generalized land-cover descriptions. The minimum dplyr version is 1.1.1.

* `mn_join()` fills missing Ulaanbaatar values from NSO region code 5 when
  capital code 511 is empty or absent. Conflicting values prefer the capital
  row by default with a warning; `ub_policy` makes the decision explicit.
* The package has a hex logo.

# mongolmaps 0.1.0

* First CRAN release.
* Boundaries at every open level, with a shared set of columns: `mn_country()`,
  `mn_regions()`, `mn_aimags()`, `mn_soums()` (including Ulaanbaatar
  districts), `mn_ub()`, `mn_ub_districts()` and `mn_khoroos()`, all built on
  `mn_admin()`. Simplified boundaries ship with the package;
  `resolution = "high"` downloads full-resolution ones once.
* Bag level ready for NSO data: `mn_bags()` and `mn_read_bags()` read and
  check a bag boundary file, and codes and names of all bags are built in.
* Names and codes: `mn_match()` resolves English spellings, Cyrillic, NSO
  codes, ISO 3166-2 codes and P-codes; `mn_codes()` lists every unit;
  `mn_translit()` romanises Mongolian Cyrillic (MNS 5217 or NSO style).
* `mn_join()` joins data to boundaries in one step, detecting the level and
  dropping totals from NSO tables.
* Mapping: `mn_map()` and `theme_mn()` for ggplot2, `mn_leaflet()` for
  interactive maps, `mn_label_points()`, `mn_crs()` and the `mn_aimag_grid`
  layout for geofacet.
* Thematic layers: `mn_settlements()`, `mn_neighbours()`, `mn_rivers()` and
  `mn_lakes()` (major features bundled, all OpenStreetMap features with
  `detail = "all"`), and `mn_roads()`, `mn_railways()`, `mn_airports()` and
  `mn_places()` from OpenStreetMap, downloaded once and cached.
* Rasters (with terra): `mn_elevation()` and `mn_hillshade()` (Copernicus DEM,
  1 km national or 90 m by area), `mn_landcover()` (ESA WorldCover, 1 km or
  10 m), `mn_population()` (WorldPop 2015-2030, 1 km or 100 m) and
  `mn_zonal()` to summarise them over any map units. `mn_map()` draws
  rasters as well as polygons.
* `mn_protected_areas()` downloads the World Database on Protected Areas.
* Data sources and cache: `mn_sources()`, `mn_citation()`, `mn_download()`
  (layer ids or groups such as `"osm"`),
  `mn_cache_dir()`, `mn_cache_list()` and `mn_cache_clear()`.
* Example data: `mn_example_population`.
