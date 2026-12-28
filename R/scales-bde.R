#' BdE color scales
#'
#' @description
#' These functions provide color scales for \CRANpkg{ggplot2}. Discrete scales
#' are named `scale_*_bde_d`. Continuous scales are named `scale_*_bde_c`.
#'
#' @param palette A BdE palette to apply. See [bde_tidy_palettes()] for details.
#' @param ... Additional arguments passed to [ggplot2::discrete_scale()] or
#'   [ggplot2::continuous_scale()].
#' @inheritParams bde_tidy_palettes alpha rev
#' @inheritParams ggplot2::continuous_scale guide
#'
#' @returns A \CRANpkg{ggplot2} [scale][ggplot2::Scale] object.
#'
#' @seealso [ggplot2::discrete_scale()] and [ggplot2::continuous_scale()] for
#'   the underlying scale constructors.
#'
#' @family bde_plot
#'
#' @rdname scales_bde
#' @name scales_bde
#'
#' @export
#' @encoding UTF-8
#'
#' @examples
#' library(ggplot2)
#'
#' set.seed(596)
#' txsamp <- subset(
#'   txhousing,
#'   city %in% c(
#'     "Houston", "Fort Worth",
#'     "San Antonio", "Dallas", "Austin"
#'   )
#' )
#'
#' ggplot(txsamp, aes(x = sales, y = median)) +
#'   geom_point(aes(colour = city)) +
#'   scale_color_bde_d() +
#'   theme_minimal()
#'
#' ggplot(txsamp, aes(x = sales, y = median)) +
#'   geom_point(aes(colour = city)) +
#'   scale_color_bde_d("bde_qual_pal") +
#'   theme_minimal()
scale_color_bde_d <- function(
  palette = c("bde_vivid_pal", "bde_rose_pal", "bde_qual_pal"),
  alpha = NULL,
  rev = FALSE,
  ...
) {
  palette <- match_arg_pretty(palette)
  bde_scale_bde_d(
    aesthetics = "color",
    palette = palette,
    alpha = alpha,
    rev = rev,
    ...
  )
}

#' @rdname scales_bde
#' @usage NULL
#'
#' @export
#' @encoding UTF-8
scale_colour_bde_d <- scale_color_bde_d

#' @rdname scales_bde
#'
#' @export
#' @encoding UTF-8
scale_fill_bde_d <- function(
  palette = c("bde_vivid_pal", "bde_rose_pal", "bde_qual_pal"),
  alpha = NULL,
  rev = FALSE,
  ...
) {
  palette <- match_arg_pretty(palette)
  bde_scale_bde_d(
    aesthetics = "fill",
    palette = palette,
    alpha = alpha,
    rev = rev,
    ...
  )
}

#' @rdname scales_bde
#'
#' @export
#' @encoding UTF-8
scale_color_bde_c <- function(
  palette = c("bde_rose_pal", "bde_vivid_pal", "bde_qual_pal"),
  alpha = NULL,
  rev = FALSE,
  guide = "colorbar",
  ...
) {
  palette <- match_arg_pretty(palette)
  bde_scale_bde_c(
    aesthetics = "color",
    palette = palette,
    alpha = alpha,
    rev = rev,
    guide = guide,
    ...
  )
}

#' @rdname scales_bde
#' @usage NULL
#'
#' @export
#' @encoding UTF-8
scale_colour_bde_c <- scale_color_bde_c

#' @rdname scales_bde
#'
#' @export
#' @encoding UTF-8
scale_fill_bde_c <- function(
  palette = c("bde_rose_pal", "bde_vivid_pal", "bde_qual_pal"),
  alpha = NULL,
  rev = FALSE,
  guide = "colorbar",
  ...
) {
  palette <- match_arg_pretty(palette)
  bde_scale_bde_c(
    aesthetics = "fill",
    palette = palette,
    alpha = alpha,
    rev = rev,
    guide = guide,
    ...
  )
}

#' Build a discrete BdE scale
#'
#' @param aesthetics Scale aesthetics to map.
#' @param ... Additional arguments passed to [ggplot2::discrete_scale()].
#' @param .envir Environment in which to evaluate \CRANpkg{cli} expressions.
#' @inheritParams scales_bde palette
#' @inheritParams bde_tidy_palettes alpha rev
#'
#' @returns A \CRANpkg{ggplot2} [scale][ggplot2::Scale] object.
#'
#' @noRd
bde_scale_bde_d <- function(
  aesthetics,
  palette,
  alpha,
  rev,
  ...,
  .envir = parent.frame()
) {
  bde_hlp_abort_if_not(
    "{.arg alpha} must be a {.cls numeric} vector or {.code NULL}." = any(
      is.null(alpha),
      is.numeric(alpha)
    ),
    "{.arg alpha} must contain values between {.val {0}} and {.val {1}}." = any(
      is.null(alpha),
      all(alpha >= 0 & alpha <= 1)
    ),
    "{.arg rev} must be a {.cls logical} vector." = is.logical(rev),
    .envir = .envir
  )

  cols <- bde_tidy_palettes(palette = palette, alpha = alpha, rev = rev)
  ggplot2::discrete_scale(
    aesthetics = aesthetics,
    palette = scales::manual_pal(cols),
    ...
  )
}

#' Build a continuous BdE scale
#'
#' @param aesthetics Scale aesthetics to map.
#' @param ... Additional arguments passed to [ggplot2::continuous_scale()].
#' @param .envir Environment in which to evaluate \CRANpkg{cli} expressions.
#' @inheritParams scales_bde palette
#' @inheritParams bde_tidy_palettes alpha rev
#' @inheritParams ggplot2::continuous_scale guide
#'
#' @returns A \CRANpkg{ggplot2} [scale][ggplot2::Scale] object.
#'
#' @noRd
bde_scale_bde_c <- function(
  aesthetics,
  palette,
  alpha,
  rev,
  guide,
  ...,
  .envir = parent.frame()
) {
  bde_hlp_abort_if_not(
    "{.arg alpha} must be a {.cls numeric} vector or {.code NULL}." = any(
      is.null(alpha),
      is.numeric(alpha)
    ),
    "{.arg alpha} must contain values between {.val {0}} and {.val {1}}." = any(
      is.null(alpha),
      all(alpha >= 0 & alpha <= 1)
    ),
    "{.arg rev} must be a {.cls logical} vector." = is.logical(rev),
    "{.arg guide} must be a guide name, function or object." = any(
      is.character(guide),
      is.function(guide),
      inherits(guide, "Guide")
    ),
    .envir = .envir
  )

  # Build the guide because ggplot2 does not accept guide functions directly.
  if (is.function(guide) && !inherits(guide, "Guide")) {
    guide <- guide()
  }

  cols <- bde_scale_bde_c_cols(palette, alpha = alpha, rev = rev)
  ggplot2::continuous_scale(
    aesthetics = aesthetics,
    palette = scales::gradient_n_pal(cols),
    guide = guide,
    ...
  )
}

#' Return colors for continuous BdE scales
#'
#' Colors in `bde_rose_pal` are reordered to produce a continuous gradient.
#'
#' @inheritParams scales_bde palette
#' @inheritParams bde_tidy_palettes alpha rev
#'
#' @returns A [character][base::character] vector of hex color codes.
#'
#' @noRd
bde_scale_bde_c_cols <- function(palette, alpha, rev) {
  cols <- bde_tidy_palettes(6, palette, alpha = alpha)
  if (palette == "bde_rose_pal") {
    cols <- cols[c(1, 2, 3, 6, 5, 4)]
  }
  # Reverse after reordering to keep the gradient continuous.
  if (rev) {
    cols <- rev(cols)
  }
  cols
}
