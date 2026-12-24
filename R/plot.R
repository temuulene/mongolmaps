#' Quick maps of Mongolia with ggplot2
#'
#' Draws any map from this package, or a map joined to your data, with
#' sensible defaults: a projection suited to Mongolia, a colour-blind
#' friendly palette, grey for missing values, optional labels and
#' surroundings, and the data attribution as a caption. The result is a
#' normal ggplot, so you can add layers, scales and themes to it.
#'
#' @param x An `sf` object, typically from [mn_aimags()], [mn_soums()],
#'   [mn_khoroos()] or [mn_join()], or a `terra` raster such as
#'   [mn_elevation()], [mn_landcover()] or [mn_population()]. Defaults to
#'   the aimags.
#' @param fill Column to colour the map by (unquoted or as a string), or a
#'   single colour such as `"steelblue"`. Numbers get a continuous viridis scale;
#'   text and factors get a discrete one.
#' @param trans Transformation of a numeric `fill` scale, such as `"log10"`
#'   or `"sqrt"`. Useful when Ulaanbaatar dwarfs everything else.
#' @param label `TRUE` to label each unit with its name (khoroos with their
#'   number), or an unquoted column to label with.
#' @param context If `TRUE`, draws neighbouring countries, major rivers and
#'   lakes around the map.
#' @param crs Projection. `NULL` picks one: Albers equal-area for the
#'   country or large parts of it, UTM zone 48N for Ulaanbaatar and other
#'   small areas in central Mongolia. See [mn_crs()].
#' @param lang Language of labels when `label = TRUE`: `"en"`, `"mn"` or
#'   `"mns"`.
#' @param caption `TRUE` adds the data attribution from [mn_citation()];
#'   `FALSE` adds none; a string is used as is.
#' @param title Optional plot title.
#' @param label_size Text size of labels.
#' @param limits,breaks Shared fill scale limits and legend breaks. Useful for
#'   comparing years or inset panels.
#' @param bins For polygons, either a number of intervals or increasing numeric
#'   cut points. Values are binned before plotting; `trans` applies only to
#'   continuous scales.
#' @param midpoint For continuous polygon values, use a diverging scale around
#'   this value (for example zero for differences).
#' @param na_label Caption key for missing polygon values. `NULL` disables it.
#'
#' @return A `ggplot` object.
#' @family mapping helpers
#' @export
#' @examplesIf rlang::is_installed("ggplot2")
#' mn_map()
#' mn_map(mn_aimags(), fill = area_km2, label = TRUE)
#' mn_map(mn_khoroos(district = "Bayangol"), label = TRUE)
#'
#' pop <- mn_example_population[mn_example_population$Year == 2025, ]
#' pop_map <- mn_join(pop, "Region", level = "aimag")
#' mn_map(pop_map, fill = value, trans = "log10", title = "Population, 2025")
#' @examplesIf identical(Sys.getenv("NOT_CRAN"), "true") && curl::has_internet() && rlang::is_installed(c("ggplot2", "terra"))
#' mn_map(mn_landcover())
#' mn_map(mn_elevation()) + ggplot2::geom_sf(data = mn_aimags(), fill = NA, colour = "white")
mn_map <- function(x = NULL,
                   fill = NULL,
                   trans = "identity",
                   label = FALSE,
                   context = FALSE,
                   crs = NULL,
                   lang = NULL,
                   caption = TRUE,
                   title = NULL,
                   label_size = 2.6,
                   limits = NULL,
                   breaks = NULL,
                   bins = NULL,
                   midpoint = NULL,
                   na_label = "No data") {
  rlang::check_installed("ggplot2", reason = "to draw maps with `mn_map()`.")
  lang <- .mm_arg_lang(lang)
  x <- x %||% mn_aimags(lang = lang)
  if (inherits(x, "SpatRaster")) {
    if (!is.null(bins) || !is.null(midpoint)) .mm_abort("Raster maps do not support {.arg bins} or {.arg midpoint}.", "input")
    return(.mm_map_raster(x, trans = trans, crs = crs, caption = caption, title = title, limits = limits, breaks = breaks))
  }
  if (!inherits(x, "sf")) {
    .mm_abort("{.arg x} must be an {.cls sf} object or a {.cls SpatRaster}, not {.obj_type_friendly {x}}.", "input")
  }
  if (!nrow(x)) .mm_abort("{.arg x} has no rows to map.", "input")
  crs <- .mm_resolve_crs(crs) %||% .mm_auto_crs(x)
  x <- sf::st_transform(x, crs)

  fill_map <- .mm_resolve_mapping(rlang::enquo(fill), sf::st_drop_geometry(x))
  layers <- list()
  # Context layers are cropped to a frame around `x` rather than limited by
  # the coordinate system, so users can add their own layers freely.
  frame <- if (context) .mm_frame(x, pad = 0.04)
  crop <- function(layer) suppressWarnings(sf::st_crop(sf::st_transform(layer, crs), frame))
  if (context) {
    layers <- c(layers, list(
      ggplot2::geom_sf(data = crop(mn_neighbours()), fill = "grey92", colour = "white", linewidth = 0.3)
    ))
  }
  layers <- c(layers, .mm_fill_layers(x, fill_map, trans, limits, breaks, bins, midpoint))
  if (context) {
    layers <- c(layers, list(
      ggplot2::geom_sf(data = crop(mn_lakes()), fill = "#a6cee3", colour = NA),
      ggplot2::geom_sf(data = crop(mn_rivers()), colour = "#6baed6", linewidth = 0.3)
    ))
  }

  label_map <- .mm_resolve_mapping(rlang::enquo(label), sf::st_drop_geometry(x), flags = TRUE)
  if (label_map$kind == "column" || (label_map$kind == "value" && !isFALSE(label_map$value))) {
    layers <- c(layers, list(.mm_label_layer(x, label_map, lang, label_size)))
  }

  cap <- if (isTRUE(caption)) .mm_caption(x, context) else if (is.character(caption)) caption
  if (!isFALSE(caption) && !is.null(na_label) && fill_map$kind == "column") {
    if (anyNA(fill_map$value)) cap <- paste(c(cap, paste0("Grey: ", na_label)), collapse = "; ")
  }
  ggplot2::ggplot() +
    layers +
    ggplot2::coord_sf(crs = crs, datum = NA, expand = !context, default = TRUE) +
    ggplot2::labs(title = title, caption = cap, fill = if (fill_map$kind == "column") rlang::as_label(fill_map$quo)) +
    theme_mn()
}

.mm_frame <- function(x, pad) {
  bb <- sf::st_bbox(x)
  d <- pad * max(bb[["xmax"]] - bb[["xmin"]], bb[["ymax"]] - bb[["ymin"]])
  bb[c("xmin", "ymin")] <- bb[c("xmin", "ymin")] - d
  bb[c("xmax", "ymax")] <- bb[c("xmax", "ymax")] + d
  bb
}

#' A clean map theme
#'
#' A minimal ggplot2 theme for maps: no axes or grid, legend at the right,
#' small grey caption.
#'
#' @param base_size Base font size.
#' @param base_family Base font family.
#' @return A ggplot2 theme.
#' @family mapping helpers
#' @export
#' @examplesIf rlang::is_installed("ggplot2")
#' library(ggplot2)
#' ggplot(mn_aimags()) +
#'   geom_sf() +
#'   theme_mn()
theme_mn <- function(base_size = 11, base_family = "") {
  rlang::check_installed("ggplot2", reason = "to use `theme_mn()`.")
  ggplot2::theme_void(base_size = base_size, base_family = base_family) +
    ggplot2::theme(
      plot.title = ggplot2::element_text(face = "bold", size = ggplot2::rel(1.2), margin = ggplot2::margin(b = 6)),
      plot.title.position = "plot",
      plot.caption.position = "plot",
      plot.subtitle = ggplot2::element_text(colour = "grey30", margin = ggplot2::margin(b = 6)),
      plot.caption = ggplot2::element_text(colour = "grey50", size = ggplot2::rel(0.7), hjust = 1),
      legend.title = ggplot2::element_text(size = ggplot2::rel(0.85)),
      legend.text = ggplot2::element_text(size = ggplot2::rel(0.8)),
      plot.margin = ggplot2::margin(8, 8, 8, 8)
    )
}

#' Label points for map units
#'
#' Returns one point per unit, placed well inside its polygon (unlike a
#' centroid, which can fall outside curved shapes). Points for the maps in
#' this package are precomputed; other polygons use
#' [sf::st_point_on_surface()].
#'
#' @param x An `sf` object of polygons.
#' @return An `sf` object of points with the attributes of `x`.
#' @family mapping helpers
#' @export
#' @examples
#' mn_label_points(mn_aimags())
mn_label_points <- function(x) {
  if (!inherits(x, "sf")) {
    .mm_abort("{.arg x} must be an {.cls sf} object, not {.obj_type_friendly {x}}.", "input")
  }
  crs <- sf::st_crs(x)
  layer <- if ("level" %in% names(x)) {
    c(country = "country", region = "region", aimag = "aimag", soum = "soum", bag = "khoroo")[as.character(x$level)]
  } else {
    rep(NA_character_, nrow(x))
  }
  known <- if ("pcode" %in% names(x)) {
    match(paste(layer, x$pcode), paste(.mm_labels$layer, .mm_labels$pcode))
  } else {
    rep(NA_integer_, nrow(x))
  }
  geom <- sf::st_geometry(x)
  fallback <- suppressWarnings(sf::st_point_on_surface(geom[is.na(known)]))
  pt <- sf::st_sfc(rep(list(sf::st_point()), nrow(x)), crs = crs)
  if (any(!is.na(known))) {
    lab <- .mm_labels[known[!is.na(known)], ]
    ll <- sf::st_as_sf(lab, coords = c("x", "y"), crs = 4326)
    pt[!is.na(known)] <- sf::st_geometry(sf::st_transform(ll, crs))
  }
  if (any(is.na(known))) pt[is.na(known)] <- fallback
  # A known code may have been clipped or moved since its label was built.
  hit <- suppressWarnings(sf::st_intersects(pt, geom))
  outside <- !vapply(seq_along(hit), function(i) i %in% hit[[i]], logical(1))
  if (any(outside)) pt[outside] <- suppressWarnings(sf::st_point_on_surface(geom[outside]))
  sf::st_set_geometry(x, pt)
}

.mm_auto_crs <- function(x) {
  bb <- sf::st_bbox(sf::st_transform(x, 4326))
  small <- (bb[["xmax"]] - bb[["xmin"]]) < 3 && (bb[["ymax"]] - bb[["ymin"]]) < 3
  central <- bb[["xmin"]] > 101.5 && bb[["xmax"]] < 110.5
  if (small && central) mn_crs("utm") else mn_crs("albers")
}

.mm_fill_layers <- function(x, fill_map, trans = "identity", limits = NULL, breaks = NULL, bins = NULL, midpoint = NULL,
                            call = rlang::caller_env()) {
  border <- if (nrow(x) > 150) 0.1 else 0.25
  if (fill_map$kind == "none") {
    return(list(ggplot2::geom_sf(data = x, fill = "grey95", colour = "grey40", linewidth = border)))
  }
  types <- as.character(sf::st_geometry_type(x))
  is_line <- all(types %in% c("LINESTRING", "MULTILINESTRING"))
  is_point <- all(types %in% c("POINT", "MULTIPOINT"))
  if (fill_map$kind == "value") {
    colour <- as.character(fill_map$value)
    return(list(if (is_line) {
      ggplot2::geom_sf(data = x, colour = colour, linewidth = 0.4)
    } else if (is_point) {
      ggplot2::geom_sf(data = x, fill = colour, colour = "white", shape = 21, size = 2)
    } else {
      ggplot2::geom_sf(data = x, fill = colour, colour = "white", linewidth = border)
    }))
  }
  fill_q <- fill_map$quo
  values <- fill_map$value
  if (!is.null(bins)) {
    if (!is.numeric(values)) .mm_abort("Binning requires numeric fill values.", "input", call = call)
    if (!is.null(midpoint)) {
      .mm_abort("Use either {.arg bins} or {.arg midpoint}, not both.", "input", call = call)
    }
    cuts <- bins
    if (length(bins) == 1) {
      if (!rlang::is_scalar_integerish(bins) || bins < 2) .mm_abort("{.arg bins} must be at least 2.", "input", call = call)
      finite <- values[is.finite(values)]
      if (!length(finite)) .mm_abort("Cannot derive bins without finite values; supply cut points.", "input", call = call)
      # pretty() already spans the data, so open-ended outer bins would be empty.
      cuts <- pretty(range(finite), n = bins)
    }
    if (!is.numeric(cuts) || length(cuts) < 2 || anyNA(cuts) || is.unsorted(cuts, strictly = TRUE)) {
      .mm_abort("Bin cut points must be increasing numeric values.", "input", call = call)
    }
    x$..fill_bin <- cut(values, cuts, include.lowest = TRUE, ordered_result = TRUE, dig.lab = .mm_cut_digits(cuts))
    n_out <- sum(!is.na(values) & is.na(x$..fill_bin)) # nolint object_usage_linter. Used in the cli message.
    if (n_out && length(bins) > 1) {
      .mm_warn(
        c("{n_out} value{?s} {?lies/lie} outside {.arg bins} and {?is/are} drawn as missing.",
          "i" = "Extend the cut points, for example with {.code -Inf} or {.code Inf}."
        ),
        "outside_bins"
      )
    }
    fill_q <- rlang::new_quosure(quote(..fill_bin), rlang::empty_env())
    values <- x$..fill_bin
    limits <- levels(values)
  }
  if (is.numeric(values)) {
    args <- list(na.value = "grey85", labels = .mm_number_labels, transform = trans)
    if (!is.null(limits)) args$limits <- limits
    if (!is.null(breaks)) args$breaks <- breaks
    if (is.null(midpoint)) {
      scale <- do.call(ggplot2::scale_fill_viridis_c, args)
    } else {
      if (!is.numeric(midpoint) || length(midpoint) != 1 || !is.finite(midpoint)) {
        .mm_abort("{.arg midpoint} must be finite.", "input", call = call)
      }
      scale <- do.call(
        ggplot2::scale_fill_gradient2,
        c(args, list(low = "#2166ac", mid = "#f7f7f7", high = "#b2182b", midpoint = midpoint))
      )
    }
  } else {
    args <- list(na.value = "grey85", drop = FALSE)
    if (!is.null(limits)) args$limits <- limits
    if (!is.null(breaks)) args$breaks <- breaks
    scale <- do.call(ggplot2::scale_fill_viridis_d, args)
  }
  # Lines have no fill, and default point shapes ignore it.
  layer <- if (is_line) {
    ggplot2::geom_sf(data = x, ggplot2::aes(fill = !!fill_q, colour = ggplot2::after_scale(.data$fill)), linewidth = 0.4)
  } else if (is_point) {
    ggplot2::geom_sf(data = x, ggplot2::aes(fill = !!fill_q), colour = "white", shape = 21, size = 2)
  } else {
    ggplot2::geom_sf(data = x, ggplot2::aes(fill = !!fill_q), colour = "white", linewidth = border)
  }
  list(layer, scale)
}

# Digits that print cut points as given ("12345", not "1.23e+04"). Computed
# cuts such as 1/3 have no short form and are rounded to four digits, or to
# whole numbers when those are longer.
.mm_cut_digits <- function(cuts) {
  x <- abs(cuts[is.finite(cuts) & cuts != 0])
  if (!length(x)) {
    return(3L)
  }
  as_given <- vapply(1:10, function(d) all(abs(signif(x, d) - x) <= 1e-12 * x), logical(1))
  digits <- if (any(as_given)) which(as_given)[1] else 4L
  min(15L, max(3L, digits, floor(log10(max(x))) + 1L))
}

.mm_number_labels <- function(x) {
  if (rlang::is_installed("scales")) scales::label_comma()(x) else format(x, big.mark = ",", scientific = FALSE, trim = TRUE)
}

.mm_label_layer <- function(x, label_map, lang, size) {
  pts <- mn_label_points(x)
  pts$..label <- if (label_map$kind == "value" && isTRUE(label_map$value)) {
    is_khoroo <- "type" %in% names(pts) & pts$type %in% "khoroo"
    nm <- if (all(c("name_en", "name_mn", "name_mns") %in% names(pts))) .mm_name_for_lang(pts, lang) else pts$name
    ifelse(is_khoroo, as.character(pts$number), nm)
  } else {
    as.character(label_map$value)
  }
  # With ggrepel, labels are nudged apart where small units crowd together.
  if (rlang::is_installed("ggrepel")) {
    xy <- sf::st_coordinates(pts)
    pts$..x <- xy[, 1]
    pts$..y <- xy[, 2]
    return(ggrepel::geom_label_repel(
      data = sf::st_drop_geometry(pts), ggplot2::aes(x = .data$..x, y = .data$..y, label = .data$..label),
      size = size, colour = "grey10", fill = ggplot2::alpha("white", 0.75), linewidth = 0,
      label.padding = ggplot2::unit(0.12, "lines"), box.padding = ggplot2::unit(0.1, "lines"),
      min.segment.length = 0.3, segment.colour = "grey40", segment.size = 0.25, max.overlaps = Inf,
      seed = 1
    ))
  }
  ggplot2::geom_sf_label(
    data = pts, ggplot2::aes(label = .data$..label),
    size = size, colour = "grey10", fill = "white", alpha = 0.7, linewidth = 0,
    label.padding = ggplot2::unit(0.12, "lines")
  )
}

.mm_caption <- function(x, context) {
  p <- mn_provenance(x)
  if (nrow(p)) {
    cap <- unique(p$attribution)
    if (context) cap <- c(cap, mn_citation("naturalearth"))
    return(paste(unique(cap), collapse = "; "))
  }
  if (!"pcode" %in% names(x)) {
    return(NULL)
  }
  layers <- "admin"
  if ("type" %in% names(x) && any(x$type %in% c("khoroo", "district"))) layers <- c(layers, "khoroos")
  if (context) layers <- c(layers, "naturalearth")
  mn_citation(layers)
}

# Raster maps. The first layer is an invisible outline in the map projection,
# so layers users add later (which reset the coordinate system) stay in it.
.mm_map_raster <- function(r, trans, crs, caption, title, max_cells = 1e6, limits = NULL, breaks = NULL) {
  rlang::check_installed("terra", reason = "to map rasters.")
  provenance <- mn_provenance(r)
  r <- r[[1]]
  categorical <- terra::is.factor(r)
  # Bound display work before reprojection; never alter the analytical raster.
  if (terra::ncell(r) > max_cells) {
    fact <- ceiling(sqrt(terra::ncell(r) / max_cells))
    r <- terra::aggregate(r, fact = fact, fun = if (categorical) "modal" else "mean", na.rm = TRUE)
  }
  crs <- .mm_resolve_crs(crs) %||% if (terra::is.lonlat(r)) .mm_auto_crs(.mm_raster_outline(r)) else sf::st_crs(terra::crs(r))
  if (!identical(sf::st_crs(terra::crs(r)), crs)) {
    r <- terra::project(r, crs$wkt, method = if (categorical) "near" else "bilinear")
  }
  if (terra::ncell(r) > max_cells) {
    r <- terra::spatSample(r, max_cells, method = "regular", as.raster = TRUE)
  }
  layer <- names(r)
  # Keep empty rows and columns so geom_raster sees a complete regular grid.
  # Dropping them shifts pixels between detached areas such as UB districts.
  df <- terra::as.data.frame(r, xy = TRUE, na.rm = FALSE)
  names(df) <- c("x", "y", "value")
  # Projected cell centres carry floating-point noise; snap them to the grid.
  res <- terra::res(r)
  df$x <- round(df$x / res[[1]], 3) * res[[1]]
  df$y <- round(df$y / res[[2]], 3) * res[[2]]
  outline <- .mm_raster_outline(r)

  scale <- if (categorical) {
    leg <- .mm_landcover_legend
    cols <- terra::coltab(r)[[1]]
    lv <- terra::levels(r)[[1]]
    pal <- if (!is.null(cols) && nrow(cols)) {
      grDevices::rgb(cols$red, cols$green, cols$blue, maxColorValue = 255)[match(lv[[1]], cols$value)]
    } else {
      leg$colour[match(lv[[1]], leg$value)]
    }
    ggplot2::scale_fill_manual(values = stats::setNames(pal, lv[[2]]), na.value = "transparent", drop = TRUE, na.translate = FALSE)
  } else if (layer == "hillshade") {
    ggplot2::scale_fill_gradient(low = "grey10", high = "white", guide = "none", na.value = "transparent")
  } else {
    ggplot2::scale_fill_viridis_c(
      labels = .mm_number_labels, transform = trans, na.value = "transparent", limits = limits,
      breaks = breaks %||% ggplot2::waiver()
    )
  }
  cap <- if (isTRUE(caption)) {
    if (nrow(provenance)) paste(unique(provenance$attribution), collapse = "; ") else .mm_raster_caption(layer)
  } else if (is.character(caption)) {
    caption
  }
  ggplot2::ggplot() +
    ggplot2::geom_sf(data = outline, fill = NA, colour = NA) +
    ggplot2::geom_raster(data = df, ggplot2::aes(x = .data$x, y = .data$y, fill = .data$value), na.rm = TRUE) +
    scale +
    ggplot2::coord_sf(crs = crs, datum = NA, default = TRUE) +
    ggplot2::labs(title = title, caption = cap, fill = if (layer != "hillshade") layer) +
    theme_mn()
}

.mm_raster_outline <- function(r) {
  e <- as.vector(terra::ext(r))
  bb <- sf::st_bbox(c(xmin = e[["xmin"]], xmax = e[["xmax"]], ymin = e[["ymin"]], ymax = e[["ymax"]]), crs = sf::st_crs(terra::crs(r)))
  sf::st_sf(geometry = sf::st_as_sfc(bb))
}

.mm_raster_caption <- function(layer) {
  id <- if (layer %in% c("elevation", "hillshade")) {
    "copernicus_dem"
  } else if (layer == "landcover") {
    "worldcover"
  } else if (startsWith(layer, "population")) {
    "worldpop"
  }
  if (is.null(id)) NULL else mn_citation(c("admin", id))
}
