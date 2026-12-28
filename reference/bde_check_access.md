# Check access to BdE resources

Checks whether R can download a bulk file from the BdE website. See
<https://www.bde.es/webbe/en/estadisticas/recursos/descargas-completas.html>.

## Usage

``` r
bde_check_access()
```

## Value

A [logical](https://rdrr.io/r/base/logical.html) value indicating
whether BdE resources are reachable.

## Details

The check is skipped on CRAN, where the function returns `FALSE`. If the
`NOT_CRAN` environment variable is unset, non-interactive sessions such
as `Rscript` are treated as CRAN. Set `NOT_CRAN=true` to run the check.

## Examples

``` r
# \donttest{
bde_check_access()
#> [1] TRUE
# }
```
