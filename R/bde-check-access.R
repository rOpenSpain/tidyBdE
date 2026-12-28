#' Check access to BdE resources
#'
#' @description
#' Checks whether \R can download a bulk file from the BdE website. See
#' <https://www.bde.es/webbe/en/estadisticas/recursos/descargas-completas.html>.
#'
#' @details
#' The check is skipped on CRAN, where the function returns `FALSE`. If the
#' `NOT_CRAN` environment variable is unset, non-interactive sessions such as
#' `Rscript` are treated as CRAN. Set `NOT_CRAN=true` to run the check.
#'
#' @returns A [logical][base::logical] value indicating whether BdE resources
#'   are reachable.
#'
#' @keywords internal
#' @encoding UTF-8
#' @export
#'
#' @examples
#' \donttest{
#' bde_check_access()
#' }
bde_check_access <- function() {
  # Skip the access check on CRAN.
  if (on_cran()) {
    return(FALSE)
  }

  url <- bde_check_url()
  tmp <- tempfile()
  on.exit(unlink(tmp), add = TRUE)

  access <- tryCatch(
    download.file(url, destfile = tmp, quiet = TRUE, mode = "wb"),
    warning = function(e) {
      FALSE
    }
  )

  !isFALSE(access)
}

#' Check whether the current session is running on CRAN
#'
#' @returns A [logical][base::logical] value. If `NOT_CRAN` is unset,
#'   non-interactive sessions are treated as CRAN.
#'
#' @noRd
on_cran <- function() {
  env <- Sys.getenv("NOT_CRAN")
  if (identical(env, "")) {
    !interactive()
  } else {
    !isTRUE(as.logical(env))
  }
}

#' Return the URL used to check access to BdE resources
#'
#' @returns A [character][base::character] string with the URL.
#'
#' @noRd
bde_check_url <- function() {
  url <- paste0(
    "https://www.bde.es/webbe/es/estadisticas/",
    "compartido/datos/zip/be01.zip"
  )
  url
}
