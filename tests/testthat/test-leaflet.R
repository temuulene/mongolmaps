skip_if_not_installed("leaflet")

test_that("mn_leaflet() returns a leaflet widget", {
  m <- mn_leaflet()
  expect_s3_class(m, "leaflet")
  expect_s3_class(m, "htmlwidget")
})

test_that("mn_leaflet() colours by a column and adds a legend", {
  m <- mn_leaflet(mn_khoroos(district = "Bayangol"), fill = area_km2)
  methods <- purrr::map_chr(m$x$calls, "method")
  expect_true("addLegend" %in% methods)
  m <- mn_leaflet(mn_aimags(), fill = region_pcode, popup = name_mn, lang = "mn")
  expect_true("addLegend" %in% purrr::map_chr(m$x$calls, "method"))
  m <- mn_leaflet(mn_aimags(), fill = "tomato")
  expect_false("addLegend" %in% purrr::map_chr(m$x$calls, "method"))
})

test_that("mn_leaflet() escapes HTML in pop-ups", {
  expect_equal(.mm_html_escape("<b>&"), "&lt;b&gt;&amp;")
  pop <- .mm_default_popup(data.frame(name_en = "<x>", name_mn = "y", pcode = "MN1"), 5, "v")
  expect_match(pop, "&lt;x&gt;", fixed = TRUE)
})

test_that("mn_leaflet() validates `x`", {
  expect_snapshot(mn_leaflet("aimags"), error = TRUE)
})

test_that("mn_leaflet() draws points and lines", {
  skip_if_not_installed("leaflet")
  pts <- mn_leaflet(mn_settlements())
  expect_true("addCircleMarkers" %in% vapply(pts$x$calls, `[[`, "", "method"))
  lines <- mn_leaflet(mn_rivers())
  expect_true("addPolylines" %in% vapply(lines$x$calls, `[[`, "", "method"))
  expect_error(mn_leaflet(mn_aimags()[0, ]), class = "mongolmaps_input_error")
  mixed <- rbind(
    sf::st_sf(geometry = sf::st_geometry(mn_aimags()[1, ])),
    sf::st_sf(geometry = sf::st_geometry(mn_settlements()[1, ]))
  )
  expect_error(mn_leaflet(mixed), class = "mongolmaps_input_error")
})

test_that("mn_leaflet() defaults to Esri.WorldGrayCanvas and allows tiles = NULL", {
  m <- mn_leaflet()
  tile_calls <- Filter(function(c) identical(c$method, "addProviderTiles"), m$x$calls)
  expect_length(tile_calls, 1)
  expect_equal(tile_calls[[1]]$args[[1]], "Esri.WorldGrayCanvas")

  bare <- mn_leaflet(tiles = NULL)
  bare_tiles <- Filter(function(c) identical(c$method, "addProviderTiles"), bare$x$calls)
  expect_length(bare_tiles, 0)

  expect_error(mn_leaflet(tiles = ""), class = "mongolmaps_input_error")
  expect_error(mn_leaflet(tiles = 1), class = "mongolmaps_input_error")
})

test_that("mn_leaflet() supports custom palette and legend_title", {
  k <- mn_khoroos(district = "Bayangol")
  m_vec <- mn_leaflet(k, fill = area_km2, palette = c("#2166ac", "#f7f7f7", "#b2182b"), legend_title = "Area (km2)")
  leg_calls <- Filter(function(c) identical(c$method, "addLegend"), m_vec$x$calls)
  expect_length(leg_calls, 1)
  expect_equal(leg_calls[[1]]$args[[1]]$title, "Area (km2)")

  max_area <- max(k$area_km2, na.rm = TRUE)
  pal_fn <- leaflet::colorNumeric("RdBu", domain = c(-max_area, max_area))
  m_fn <- mn_leaflet(k, fill = area_km2, palette = pal_fn)
  expect_true("addLegend" %in% purrr::map_chr(m_fn$x$calls, "method"))

  expect_error(mn_leaflet(k, fill = area_km2, palette = NULL), class = "mongolmaps_input_error")
  expect_error(mn_leaflet(k, fill = area_km2, legend_title = c("a", "b")), class = "mongolmaps_input_error")
})

test_that("mn_leaflet() omits khoroo-map attribution on soum-only maps", {
  soums <- mn_soums(aimag = "Khovd")
  m <- mn_leaflet(soums)
  ctrl <- Filter(function(c) identical(c$method, "addControl"), m$x$calls)
  expect_length(ctrl, 1)
  expect_match(ctrl[[1]]$args[[1]], "COD-AB")
  expect_no_match(ctrl[[1]]$args[[1]], "khoroo-map")
})

test_that("mn_leaflet() keeps fallback attribution after rbind() or bind_rows()", {
  combined <- dplyr::bind_rows(mn_soums(aimag = "Khovd"), mn_ub_districts())
  m_ub <- mn_leaflet(combined)
  ctrl_ub <- Filter(function(c) identical(c$method, "addControl"), m_ub$x$calls)
  expect_length(ctrl_ub, 1)
  expect_match(ctrl_ub[[1]]$args[[1]], "COD-AB")
  expect_match(ctrl_ub[[1]]$args[[1]], "khoroo-map")

  rural <- rbind(mn_soums(aimag = "Khovd"), mn_soums(aimag = "Uvs"))
  m_rural <- mn_leaflet(rural)
  ctrl_rural <- Filter(function(c) identical(c$method, "addControl"), m_rural$x$calls)
  expect_length(ctrl_rural, 1)
  expect_match(ctrl_rural[[1]]$args[[1]], "COD-AB")
  expect_no_match(ctrl_rural[[1]]$args[[1]], "khoroo-map")

  plain <- sf::st_sf(name = "box", geometry = sf::st_geometry(mn_country()))
  m_plain <- mn_leaflet(plain)
  ctrl_plain <- Filter(function(c) identical(c$method, "addControl"), m_plain$x$calls)
  expect_length(ctrl_plain, 0)
})

test_that("mn_leaflet() accepts column names and colours as strings or variables", {
  aimags <- mn_aimags()
  drawn <- function(m) Filter(function(c) identical(c$method, "addPolygons"), m$x$calls)[[1]]$args
  bare <- drawn(mn_leaflet(aimags, fill = area_km2, popup = name_mn))
  as_string <- drawn(mn_leaflet(aimags, fill = "area_km2", popup = "name_mn"))
  expect_equal(as_string, bare)
  colour <- "tomato"
  m <- mn_leaflet(aimags, fill = colour)
  expect_equal(unique(drawn(m)[[4]]$fillColor), "tomato")
  expect_false("addLegend" %in% purrr::map_chr(m$x$calls, "method"))
})

test_that("mn_leaflet() draws missing and infinite values in grey", {
  x <- mn_aimags()
  drawn <- function(m) Filter(function(c) identical(c$method, "addPolygons"), m$x$calls)[[1]]$args[[4]]$fillColor
  x$value <- NA_real_
  m <- mn_leaflet(x, fill = value)
  expect_equal(unique(drawn(m)), "#d9d9d9")
  expect_false("addLegend" %in% purrr::map_chr(m$x$calls, "method"))
  x$value <- NA_character_
  expect_equal(unique(drawn(mn_leaflet(x, fill = value))), "#d9d9d9")
  x$value <- c(Inf, seq_len(nrow(x) - 1))
  m <- mn_leaflet(x, fill = value)
  expect_equal(toupper(drawn(m)[1]), "#D9D9D9")
  expect_length(unique(drawn(m)), nrow(x))

  # A palette function supplied by the user decides for itself
  pal <- leaflet::colorBin("Blues", bins = c(0, 10, Inf), na.color = "#ff0000")
  expect_equal(drawn(mn_leaflet(x, fill = value, palette = pal)), pal(x$value))
  x$value <- NA_real_
  m <- mn_leaflet(x, fill = value, palette = pal)
  expect_equal(unique(drawn(m)), pal(NA))
  expect_true("addLegend" %in% purrr::map_chr(m$x$calls, "method"))
})
