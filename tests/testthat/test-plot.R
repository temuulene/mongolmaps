skip_if_not_installed("ggplot2")

test_that("mn_map() draws the aimags by default in Albers", {
  p <- mn_map()
  expect_s3_class(p, "ggplot")
  expect_equal(p$coordinates$crs, mn_crs("albers"))
  expect_match(p$labels$caption, "COD-AB")
})

test_that("mn_map() picks UTM for Ulaanbaatar", {
  p <- mn_map(mn_khoroos(district = "Bayangol"))
  expect_equal(p$coordinates$crs, sf::st_crs(32648))
  expect_match(p$labels$caption, "khoroo-map")
})

test_that("mn_map() maps numbers and categories to fill scales", {
  p <- mn_map(mn_aimags(), fill = area_km2)
  expect_s3_class(p$scales$get_scales("fill"), "ScaleContinuous")
  p <- mn_map(mn_aimags(), fill = region_pcode)
  expect_s3_class(p$scales$get_scales("fill"), "ScaleDiscrete")
  p <- mn_map(mn_aimags(), fill = "steelblue")
  expect_null(p$scales$get_scales("fill"))
})

test_that("mn_map() adds labels and context layers", {
  p <- mn_map(mn_aimags(), label = TRUE, context = TRUE, caption = "Custom")
  geoms <- purrr::map_chr(p$layers, \(l) class(l$geom)[1])
  expect_equal(sum(geoms %in% c("GeomLabel", "GeomLabelRepel")), 1)
  expect_gte(length(p$layers), 5)
  expect_equal(p$labels$caption, "Custom")
  kh <- mn_map(mn_khoroos(district = "Baganuur"), label = TRUE)
  labels <- ggplot2::layer_data(kh, 2)$label
  expect_setequal(labels, as.character(1:5))
  custom <- mn_map(mn_aimags(), label = pcode, caption = FALSE)
  expect_true("MN84" %in% ggplot2::layer_data(custom, 2)$label)
  expect_null(custom$labels$caption)
})

test_that("mn_map() validates `x`", {
  expect_snapshot(mn_map(data.frame(a = 1)), error = TRUE)
})

test_that("mn_label_points() uses precomputed points and falls back", {
  pts <- mn_label_points(mn_aimags())
  expect_true(all(sf::st_geometry_type(pts) == "POINT"))
  expect_equal(nrow(pts), 22)
  plain <- sf::st_sf(id = 1, geometry = sf::st_geometry(mn_country()))
  expect_equal(nrow(mn_label_points(plain)), 1)
  expect_snapshot(mn_label_points(1), error = TRUE)
})

test_that("theme_mn() is a ggplot2 theme", {
  expect_s3_class(theme_mn(), "theme")
})

test_that("mn_map() snapshots look right", {
  skip_on_cran()
  skip_if_not_installed("vdiffr")
  # ggrepel places labels using font metrics that differ between platforms, so
  # the picture test uses the deterministic labels drawn without ggrepel.
  labelled <- local({
    local_mocked_bindings(is_installed = function(pkg, ...) !identical(pkg, "ggrepel"), .package = "rlang")
    mn_map(mn_aimags(), label = TRUE, caption = FALSE)
  })
  vdiffr::expect_doppelganger("aimags labelled", labelled)
  vdiffr::expect_doppelganger("khoroos of bayangol", mn_map(mn_khoroos(district = "Bayangol"), fill = area_km2, caption = FALSE))
  vdiffr::expect_doppelganger("regions with context", mn_map(mn_regions(), fill = name, context = TRUE, caption = FALSE))
})

test_that("mn_map() credits Natural Earth when context is drawn", {
  expect_match(mn_map(mn_aimags(), context = TRUE)$labels$caption, "Natural Earth")
})

test_that("mn_map() omits khoroo-map caption on soum-only maps", {
  cap <- mn_map(mn_soums(aimag = "Khovd"))$labels$caption
  expect_match(cap, "COD-AB")
  expect_no_match(cap, "khoroo-map")
})

test_that("number labels work without the scales package", {
  local_mocked_bindings(is_installed = function(...) FALSE, .package = "rlang")
  expect_equal(.mm_number_labels(1234567), "1,234,567")
})

test_that("labels fall back to geom_sf_label() without ggrepel", {
  local_mocked_bindings(is_installed = function(pkg, ...) pkg != "ggrepel", .package = "rlang")
  p <- mn_map(mn_aimags(), label = TRUE)
  expect_s3_class(p$layers[[2]]$geom, "GeomLabel")
  expect_equal(nrow(ggplot2::layer_data(p, 2)), 22)
})

test_that("raster maps keep regular spacing across empty rows and columns", {
  skip_if_not_installed("terra")
  r <- terra::rast(
    nrows = 5, ncols = 8, xmin = 0, xmax = 8000, ymin = 0, ymax = 5000,
    crs = mn_crs("albers")$wkt
  )
  values <- matrix(seq_len(40), nrow = 5, ncol = 8)
  values[, 3:5] <- NA_real_
  values[3, ] <- NA_real_
  terra::values(r) <- as.vector(t(values))

  p <- mn_map(r, caption = FALSE)
  expect_no_warning(ggplot2::ggplotGrob(p))
  cells <- ggplot2::layer_data(p, 2)
  expect_equal(unique(cells$xmax - cells$xmin), 1000)
  expect_equal(unique(cells$ymax - cells$ymin), 1000)
  expect_equal(terra::values(r, mat = FALSE), as.vector(t(values)))

  names(r) <- "hillshade"
  shade <- ggplot2::layer_data(mn_map(r, caption = FALSE), 2)
  expect_true(all(shade$fill[is.na(as.vector(t(values)))] == "transparent"))
})

test_that("mn_map() accepts column names and colours as strings or variables", {
  aimags <- mn_aimags()
  bare <- ggplot2::layer_data(mn_map(aimags, fill = area_km2))$fill
  as_string <- mn_map(aimags, fill = "area_km2")
  expect_equal(ggplot2::layer_data(as_string)$fill, bare)
  expect_equal(as_string$labels$fill, "area_km2")
  column <- "area_km2"
  expect_equal(ggplot2::layer_data(mn_map(aimags, fill = column))$fill, bare)

  colour <- "steelblue"
  p <- mn_map(aimags, fill = colour)
  expect_equal(unique(ggplot2::layer_data(p)$fill), "steelblue")
  expect_null(p$scales$get_scales("fill"))
  none <- NULL
  expect_null(mn_map(aimags, fill = none)$scales$get_scales("fill"))
  # A one-row map still maps its column
  one <- aimags[1, ]
  expect_s3_class(mn_map(one, fill = name_en)$scales$get_scales("fill"), "ScaleDiscrete")
  expect_s3_class(mn_map(one, fill = one$name_en)$scales$get_scales("fill"), "ScaleDiscrete")
  place <- one$name_en
  expect_s3_class(mn_map(one, fill = place)$scales$get_scales("fill"), "ScaleDiscrete")
  expect_equal(ggplot2::layer_data(mn_map(one, fill = colour))$fill, "steelblue")
  expect_equal(unique(ggplot2::layer_data(mn_map(aimags, fill = NA))$fill), "grey85")
})

test_that("mn_map() reads `label` from a variable", {
  aimags <- mn_aimags()
  off <- FALSE
  on <- TRUE
  expect_length(mn_map(aimags, label = off)$layers, 1)
  expect_setequal(ggplot2::layer_data(mn_map(aimags, label = on), 2)$label, aimags$name_en)
  expect_setequal(ggplot2::layer_data(mn_map(aimags, label = "pcode"), 2)$label, aimags$pcode)
  expect_error(mn_map(aimags, label = c("a", "b", "c")))
})

test_that("mn_map() draws filled points and lines in their colours", {
  points <- ggplot2::layer_data(mn_map(mn_settlements(), fill = type))
  expect_equal(unique(points$shape), 21)
  expect_length(unique(points$fill), 3)
  lines <- ggplot2::layer_data(mn_map(mn_rivers(), fill = scalerank))
  expect_false("white" %in% lines$colour)
  expect_equal(lines$colour, lines$fill)
  expect_equal(unique(ggplot2::layer_data(mn_map(mn_rivers(), fill = "navy"))$colour), "navy")
  expect_equal(unique(ggplot2::layer_data(mn_map(mn_settlements(), fill = "navy"))$fill), "navy")
})

test_that("mn_map() reports empty maps", {
  expect_error(mn_map(mn_aimags()[0, ]), "no rows", class = "mongolmaps_input_error")
})

test_that("binned legends print cut points in full and flag values outside them", {
  x <- mn_aimags()
  x$value <- seq(1000, by = 100000, length.out = nrow(x))
  p <- mn_map(x, fill = value, bins = c(0, 12345, 1234567, Inf))
  expect_equal(levels(p$layers[[1]]$data$..fill_bin), c("[0,12345]", "(12345,1234567]", "(1234567,Inf]"))
  expect_warning(mn_map(x, fill = value, bins = c(0, 12345, 1234567)), class = "mongolmaps_outside_bins")
  x$value[1] <- Inf
  expect_no_warning(mn_map(x, fill = value, bins = 4))
  # Computed cut points stay short
  shown <- function(cuts) levels(cut(cuts, cuts, dig.lab = .mm_cut_digits(cuts)))
  expect_equal(shown(c(0, 1 / 3, 2 / 3, 1)), c("(0,0.3333]", "(0.3333,0.6667]", "(0.6667,1]"))
  expect_equal(shown(c(0, 1e7 / 3, 5e6)), c("(0,3333333]", "(3333333,5000000]"))
  expect_equal(.mm_cut_digits(c(-Inf, 0, Inf)), 3)
})

test_that("mn_label_points() accepts a factor level column", {
  x <- mn_aimags()
  x$level <- factor(x$level)
  expect_equal(sf::st_geometry(mn_label_points(x)), sf::st_geometry(mn_label_points(mn_aimags())))
})
