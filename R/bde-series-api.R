#' Load BdE time series from the Statistics web service (API)
#'
#' @description
#' `r lifecycle::badge("experimental")`
#'
#' These functions retrieve BdE time series using the
#' ```{r, echo=FALSE, results='asis'}
#' cat(paste0(
#'   " [**Statistics web service (API)**]",
#'   "(https://www.bde.es/webbe/en/estadisticas/recursos/",
#'   "api-estadisticas-bde.html)."
#' ))
#' ```
#'
#' The API is a JSON web service that provides URL-based access to information
#' available in the Statistics section of the Banco de España website and the
#' BIEST application.
#'
#' The API defines two request types. [bde_series_api_latest()] uses the Latest
#' Data request to obtain the latest published observation for one or more
#' series. [bde_series_api_load()] uses the Series List request to obtain the
#' observations or metadata of one or more series for a given time range.
#'
#' @details
#' Allowed `time_range` values depend on the series frequency:
#'
#' - Daily frequency (`D`): `"3M"` (last 3 months), `"12M"` and `"36M"`.
#' - Monthly frequency (`M`): `"30M"`, `"60M"` and `"MAX"` (entire series).
#' - Quarterly frequency (`Q`): `"30M"`, `"60M"` and `"MAX"`.
#' - Annual frequency (`A`): `"60M"` and `"MAX"`.
#'
#' If `time_range` is not specified, the request returns the smallest range for
#' the series frequency. For example, monthly series return `"30M"`.
#'
#' @param series_code A character vector of API series codes from the
#'   `Nombre_de_la_serie` field of the corresponding catalog. These values are
#'   passed to the API `series_list` parameter. They are not the stable
#'   sequential numbers used by [bde_series_load()].
#' @param language A string specifying the output language: `"es"` for Spanish
#'   or `"en"` for English.
#' @param time_range An optional string specifying a year or API range code. It
#'   can be a year, such as `"2024"`, or one of `"3M"`, `"12M"`, `"30M"`,
#'   `"36M"`, `"60M"` or `"MAX"`. If `NULL`, the API returns the smallest range
#'   for the series frequency. Range codes are validated against the frequency
#'   returned by [bde_series_api_latest()]. See **Details**.
#'
#' @inheritParams bde_series series_label out_format extract_metadata
#' @inheritParams bde_catalogs verbose
#'
#' @returns
#' `bde_series_api_latest()` returns a [tibble][tibble::tbl_df] with the latest
#' published observation for each valid series. It includes fields returned by
#' the Latest Data request such as `serie`, `descripcionCorta`, `codFrecuencia`,
#' `decimales`, `simbolo`, `tendencia`, `fechaValor` and `valor`.
#'
#' `bde_series_api_load()` returns a [tibble][tibble::tbl_df]. When
#' `extract_metadata = FALSE`, API dates are parsed as [`Date`][as.Date()]
#' values. With `out_format = "wide"`, each series is in a separate column named
#' according to `series_label`. With `out_format = "long"`, the columns are
#' `Date`, `serie_name` and `serie_value`. When `extract_metadata = TRUE`, it
#' returns one row per valid series with fields returned by the Series List
#' request, including `fechaInicio`, `fechaFin` and metadata fields derived
#' from `informacion`.
#'
#' @inheritSection bde_series Series identifiers
#'
#' @family series
#'
#' @rdname bde_series_api
#' @name bde_series_api
#'
#' @export
#' @encoding UTF-8
#'
#' @examplesIf bde_check_access()
#' \donttest{
#' xr <- bde_catalog_load(catalog = "TC")
#'
#' # Extract the latest value.
#' library(dplyr)
#' xr |>
#'   slice_head(n = 3) |>
#'   pull(Nombre_de_la_serie) |>
#'   bde_series_api_latest(language = "en") |>
#'   glimpse()
#'
#' # Extract the last 12 months.
#' xr |>
#'   slice_head(n = 1) |>
#'   pull(Nombre_de_la_serie) |>
#'   bde_series_api_load(language = "en", time_range = "12M") |>
#'   glimpse()
#'
#' # Extract metadata.
#' xr |>
#'   slice_head(n = 1) |>
#'   pull(Nombre_de_la_serie) |>
#'   bde_series_api_load(
#'     language = "en", time_range = "12M",
#'     extract_metadata = TRUE
#'   ) |>
#'   glimpse()
#' }
bde_series_api_latest <- function(
  series_code,
  language = c("en", "es"),
  verbose = FALSE
) {
  if (missing(series_code)) {
    cli::cli_abort("{.arg series_code} cannot be missing.")
  }
  call <- match.call()[1L]
  language <- match_arg_pretty(language)

  series_code <- trimws(as.character(series_code))
  # Drop invalid series codes created by coercion.
  series_code <- series_code[!is.na(series_code)]
  series_code <- series_code[nzchar(series_code)]

  if (length(series_code) == 0) {
    return(dplyr::tibble())
  }

  base_url <- paste0(
    "https://app.bde.es/bierest/resources/srdatosapp/favoritas?",
    "idioma=",
    language,
    "&series=",
    paste0(series_code, collapse = ",")
  )

  base_url <- utils::URLencode(base_url)

  tmpjson <- tempfile("bdeapi_", fileext = ".json")
  on.exit(unlink(tmpjson), add = TRUE)
  result <- bde_hlp_download(base_url, tmpjson, verbose)
  if (isFALSE(result)) {
    s <- bde_hlp_return_null("Returning an empty tibble.")
    return(s)
  }

  api_res <- bde_hlp_api_read_response(tmpjson, series_code, call)

  n_series <- seq_along(series_code)

  ok_results <- vapply(
    n_series,
    function(i) {
      err_num <- api_res[[i]]$errNum

      if (!is.null(err_num)) {
        cli::cli_alert_warning(paste0(
          "The BdE API returned error code {.val {err_num}} for ",
          "{.arg series_code} {.val {series_code[i]}}, so the series was ",
          "omitted from the results."
        ))
        return(FALSE)
      }

      TRUE
    },
    FUN.VALUE = logical(1)
  )

  if (!any(ok_results)) {
    cli::cli_alert_warning(paste0(
      "The BdE API returned no valid results for ",
      "{.arg series_code} {.val {series_code}}."
    ))
    s <- bde_hlp_return_null("Returning an empty tibble.")
    return(s)
  }

  api_res <- api_res[ok_results]
  series_code <- series_code[ok_results]
  bde_hlp_api_require_fields(
    api_res,
    series_code,
    c("serie", "fechaValor"),
    call
  )
  bde_hlp_api_match_series(api_res, series_code, call)

  end <- lapply(api_res, function(x) {
    dplyr::as_tibble(x)
  })

  end <- dplyr::bind_rows(end)
  end$fechaValor <- as.Date(end$fechaValor)
  end <- bde_hlp_guess(end)
  end <- dplyr::as_tibble(end)
  end
}

#' @rdname bde_series_api
#'
#' @export
#' @encoding UTF-8
bde_series_api_load <- function(
  series_code,
  series_label = NULL,
  out_format = "wide",
  language = c("en", "es"),
  time_range = NULL,
  verbose = FALSE,
  extract_metadata = FALSE
) {
  if (missing(series_code)) {
    cli::cli_abort("{.arg series_code} cannot be missing.")
  }
  call <- match.call()[1L]
  bde_hlp_abort_if_not(
    "{.arg verbose} must be a {.cls logical} vector." = is.logical(verbose),
    "{.arg extract_metadata} must be a {.cls logical} vector." = is.logical(
      extract_metadata
    )
  )
  language <- match_arg_pretty(language)
  out_format <- match_arg_pretty(out_format, c("wide", "long"))

  series_code <- trimws(as.character(series_code))
  # Drop invalid series codes created by coercion.
  series_code <- series_code[!is.na(series_code)]
  series_code <- series_code[nzchar(series_code)]

  if (length(series_code) == 0) {
    return(dplyr::tibble())
  }

  if (is.null(series_label)) {
    series_label <- series_code
  }
  if (anyNA(series_label)) {
    cli::cli_abort("{.arg series_label} must not contain missing values.")
  }

  series_label <- as.character(series_label)
  duplicated_label <- unique(series_label[duplicated(series_label)])

  if (length(duplicated_label) > 0) {
    cli::cli_abort(c(
      "{.arg series_label} must contain unique values.",
      "i" = paste0(
        "{qty(length(duplicated_label))}Duplicate value{?s}: ",
        "{.val {duplicated_label}}."
      )
    ))
  }

  if (length(series_code) != length(series_label)) {
    cli::cli_abort(c(
      "{.arg series_label} and {.arg series_code} must have the same length.",
      "i" = paste0(
        "{.arg series_label} has length {.val {length(series_label)}} and ",
        "{.arg series_code} has length {.val {length(series_code)}}."
      )
    ))
  }

  time_range <- bde_hlp_api_time_range(time_range, call)

  bde_hlp_api_check_range(
    series_code = series_code,
    language = language,
    time_range = time_range,
    verbose = verbose,
    call = call
  )

  base_url <- paste0(
    "https://app.bde.es/bierest/resources/srdatosapp/listaSeries?",
    "idioma=",
    language,
    "&series=",
    paste0(series_code, collapse = ",")
  )

  if (!is.null(time_range)) {
    base_url <- paste0(base_url, "&rango=", time_range)
  }

  base_url <- utils::URLencode(base_url)

  tmpjson <- tempfile("bdeapi_", fileext = ".json")
  on.exit(unlink(tmpjson), add = TRUE)
  result <- bde_hlp_download(base_url, tmpjson, verbose)
  if (isFALSE(result)) {
    s <- bde_hlp_return_null("Returning an empty tibble.")
    return(s)
  }

  api_res <- bde_hlp_api_read_response(tmpjson, series_code, call)

  iter <- seq_along(series_code)
  ok_results <- vapply(
    iter,
    function(i) bde_hlp_api_result_ok(api_res, series_code, i),
    FUN.VALUE = logical(1)
  )

  if (!any(ok_results)) {
    cli::cli_alert_warning(paste0(
      "The BdE API returned no valid results for ",
      "{.arg series_code} {.val {series_code}}."
    ))
    s <- bde_hlp_return_null("Returning an empty tibble.")
    return(s)
  }

  api_res <- api_res[ok_results]
  series_code <- series_code[ok_results]
  series_label <- series_label[ok_results]

  if (extract_metadata) {
    bde_hlp_api_require_fields(
      api_res,
      series_code,
      c("serie", "fechaInicio", "fechaFin", "informacion"),
      call
    )
    bde_hlp_api_match_series(api_res, series_code, call)

    meta <- lapply(api_res, function(x) {
      no_list <- x[!vapply(x, is.list, FUN.VALUE = logical(1))]
      tb <- dplyr::as_tibble(no_list)
      tb$fechaInicio <- as.Date(tb$fechaInicio)
      tb$fechaFin <- as.Date(tb$fechaFin)
      info <- lapply(x$informacion, function(y) {
        vals <- unlist(y, use.names = FALSE)
        tb <- dplyr::tibble(value = vals[2])
        names(tb) <- vals[1]
        tb
      })

      dplyr::bind_cols(tb, info)
    })
    meta <- dplyr::bind_rows(meta)
    return(dplyr::as_tibble(meta))
  }

  bde_hlp_api_require_fields(
    api_res,
    series_code,
    c("serie", "fechas", "valores"),
    call
  )
  bde_hlp_api_match_series(api_res, series_code, call)

  matching_lengths <- vapply(
    api_res,
    function(x) length(x$fechas) == length(x$valores),
    logical(1)
  )
  if (!all(matching_lengths)) {
    invalid_series <- series_code[!matching_lengths] # nolint
    cli::cli_abort(c(
      "The BdE API returned different numbers of dates and values.",
      "i" = paste0(
        "{qty(length(invalid_series))}Affected series code{?s}: ",
        "{.val {invalid_series}}."
      )
    ))
  }

  iter <- seq_along(series_code)

  df_list <- lapply(iter, function(i) {
    f <- api_res[[i]]$fechas
    v <- api_res[[i]]$valores

    v <- lapply(v, function(x) {
      if (!is.null(x)) {
        return(x)
      }
      NA
    })

    tb_ind <- dplyr::tibble(
      a = unlist(f),
      b = rep(series_label[i], length(v)),
      c = unlist(v)
    )
    names(tb_ind) <- c("Date", "serie_name", "serie_value")
    tb_ind
  })

  end <- dplyr::bind_rows(df_list)
  end$Date <- as.Date(end$Date)

  # Preserve the requested series order in plots.
  end$serie_name <- factor(end$serie_name, levels = unique(end$serie_name))

  if (out_format == "wide") {
    end <- tidyr::pivot_wider(
      end,
      id_cols = "Date",
      names_from = "serie_name",
      values_from = "serie_value"
    )
  }

  end <- dplyr::as_tibble(end)
  end
}

#' Read and validate a BdE API response
#'
#' @param path Path to the downloaded JSON file.
#' @param call The call to display in an error message.
#' @inheritParams bde_series_api series_code
#'
#' @returns A [list][base::list] with one element per requested series.
#'
#' @noRd
bde_hlp_api_read_response <- function(path, series_code, call) {
  api_res <- tryCatch(jsonlite::read_json(path), error = function(error) error)

  if (inherits(api_res, "error")) {
    cli::cli_abort(
      c(
        "Could not parse the response from the BdE API.",
        "i" = "Try the request again later."
      ),
      call = call
    )
  }

  if (!is.list(api_res)) {
    cli::cli_abort(
      "The BdE API returned an unexpected response format.",
      call = call
    )
  }

  n_requested <- length(series_code)
  n_received <- length(api_res)
  if (n_received != n_requested) {
    cli::cli_abort(
      c(
        "The BdE API returned an unexpected number of results.",
        "i" = paste0(
          "Requested {.val {n_requested}}, but received ",
          "{.val {n_received}}."
        )
      ),
      call = call
    )
  }

  object_results <- vapply(api_res, is.list, logical(1))
  if (!all(object_results)) {
    cli::cli_abort(
      "Each result returned by the BdE API must be a JSON object.",
      call = call
    )
  }

  api_res
}

#' Validate required fields in BdE API results
#'
#' @param api_res A list of BdE API results.
#' @param required_fields Character vector of required field names.
#' @param call The call to display in an error message.
#' @inheritParams bde_series_api series_code
#'
#' @returns `api_res`, invisibly.
#'
#' @noRd
bde_hlp_api_require_fields <- function(
  api_res,
  series_code,
  required_fields,
  call
) {
  missing_fields <- lapply(api_res, function(result) {
    setdiff(required_fields, names(result))
  })
  incomplete <- lengths(missing_fields) > 0

  if (any(incomplete)) {
    missing_fields <- unique(unlist(missing_fields[incomplete]))
    invalid_series <- series_code[incomplete] # nolint
    cli::cli_abort(
      c(
        "The BdE API returned an incomplete response.",
        "x" = paste0(
          "{qty(length(missing_fields))}Missing field{?s}: ",
          "{.field {missing_fields}}."
        ),
        "i" = paste0(
          "{qty(length(invalid_series))}Affected series code{?s}: ",
          "{.val {invalid_series}}."
        )
      ),
      call = call
    )
  }

  invisible(api_res)
}

#' Validate that API results preserve the requested series order
#'
#' @param api_res A list of BdE API results.
#' @param call The call to display in an error message.
#' @inheritParams bde_series_api series_code
#'
#' @returns `api_res`, invisibly.
#'
#' @noRd
bde_hlp_api_match_series <- function(api_res, series_code, call) {
  returned_series <- vapply(
    api_res,
    function(result) as.character(result$serie)[1],
    character(1)
  )

  if (!identical(unname(returned_series), unname(series_code))) {
    cli::cli_abort(
      c(
        "The BdE API did not preserve the requested series codes and order.",
        "x" = "Requested: {.val {series_code}}.",
        "x" = "Received: {.val {returned_series}}."
      ),
      call = call
    )
  }

  invisible(api_res)
}

#' Validate Series List time ranges by frequency
#'
#' @param call The call to display in an error message.
#' @inheritParams bde_series_api series_code language time_range
#' @inheritParams bde_catalogs verbose
#'
#' @returns `TRUE`, invisibly, when the range is valid or cannot be checked.
#'
#' @noRd
bde_hlp_api_check_range <- function(
  series_code,
  language,
  time_range,
  verbose,
  call = match.call()[1L]
) {
  if (is.null(time_range) || grepl("^[0-9]{4}$", time_range)) {
    return(invisible(TRUE))
  }

  allowed_ranges <- list(
    D = c("3M", "12M", "36M"),
    M = c("30M", "60M", "MAX"),
    Q = c("30M", "60M", "MAX"),
    A = c("60M", "MAX")
  )

  latest <- bde_series_api_latest(
    series_code = series_code,
    language = language,
    verbose = verbose
  )

  if (nrow(latest) == 0) {
    return(invisible(TRUE))
  }

  invalid <- vapply(
    seq_len(nrow(latest)),
    function(i) {
      frequency <- latest$codFrecuencia[i]
      allowed <- allowed_ranges[[frequency]]

      if (is.null(allowed)) {
        return(FALSE)
      }

      !(time_range %in% allowed)
    },
    FUN.VALUE = logical(1)
  )

  if (any(invalid)) {
    invalid_series <- latest$serie[invalid] # nolint
    invalid_frequency <- unique(latest$codFrecuencia[invalid]) # nolint
    ok_ranges <- unlist(allowed_ranges[invalid_frequency]) # nolint
    cli::cli_abort(
      c(
        paste0(
          "{.arg time_range} {.str {time_range}} is not valid for ",
          "{qty(length(invalid_frequency))} series frequenc{?y/ies}: ",
          "{.str {invalid_frequency}}."
        ),
        "i" = "Use one of {.or {.str {ok_ranges}}}.",
        "i" = "Invalid series: {.val {invalid_series}}."
      ),
      call = call
    )
  }

  invisible(TRUE)
}

#' Validate and normalize a time range
#'
#' @param call The call to display in an error message.
#' @inheritParams bde_series_api time_range
#'
#' @returns A trimmed [character][base::character] string or `NULL`.
#'
#' @noRd
bde_hlp_api_time_range <- function(time_range, call) {
  if (!is.null(time_range)) {
    time_range <- trimws(as.character(time_range))
    if (length(time_range) != 1 || is.na(time_range) || !nzchar(time_range)) {
      cli::cli_abort(
        "{.arg time_range} must be a non-empty string or {.code NULL}.",
        call = call
      )
    }
  }
  time_range
}

#' Check whether an API result is valid
#'
#' Displays a warning message when the result contains an error code.
#'
#' @param api_res A list of BdE API results.
#' @param i Position of the result to check.
#' @inheritParams bde_series_api series_code
#'
#' @returns A [logical][base::logical] value.
#'
#' @noRd
bde_hlp_api_result_ok <- function(api_res, series_code, i) {
  err_num <- api_res[[i]]$errNum

  if (!is.null(err_num)) {
    cli::cli_alert_warning(paste0(
      "The BdE API returned error code {.val {err_num}} for ",
      "{.arg series_code} {.val {series_code[i]}}, so the series was ",
      "omitted from the results."
    ))
    return(FALSE)
  }

  TRUE
}
