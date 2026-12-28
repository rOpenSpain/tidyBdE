# BdE color palettes

These palettes are manually defined based on BdE publications. Each
palette contains six colors.

## Usage

``` r
bde_tidy_palettes(
  n = 6,
  palette = c("bde_vivid_pal", "bde_rose_pal", "bde_qual_pal"),
  alpha = NULL,
  rev = FALSE
)
```

## Arguments

- n:

  The number of colors to return, from `1` to `6`. Larger values return
  all six colors with a warning.

- palette:

  A palette name: `"bde_vivid_pal"`, `"bde_rose_pal"` or
  `"bde_qual_pal"`.

- alpha:

  Alpha transparency level in the range `[0, 1]`, where `0` is
  transparent and `1` is opaque. If `alpha = NULL`, the function does
  not append opacity codes (`"FF"`) to individual color hex codes. See
  [`ggplot2::alpha()`](https://scales.r-lib.org/reference/alpha.html).

- rev:

  Logical. If `TRUE`, reverse the color order.

## Value

A [character](https://rdrr.io/r/base/character.html) vector of hex color
codes.

## See also

Plotting functions:
[`scales_bde`](https://ropenspain.github.io/tidyBdE/reference/scales_bde.md),
[`theme_tidybde()`](https://ropenspain.github.io/tidyBdE/reference/theme_tidybde.md)

## Examples

``` r
# Show the BdE vivid palette.
scales::show_col(bde_tidy_palettes(palette = "bde_vivid_pal"),
  labels = FALSE
)


# Show the BdE rose palette.
scales::show_col(bde_tidy_palettes(palette = "bde_rose_pal"),
  labels = FALSE
)


# Show the BdE qualitative palette.
scales::show_col(bde_tidy_palettes(palette = "bde_qual_pal"),
  labels = FALSE
)
```
