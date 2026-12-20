labels_of <- function(pis) sort(vapply(pis, function(p) p$label, character(1)))

test_that("a declared domain admits a condition whose coding skips a value", {
  ## No case has EBA = 0, which the zero-based check refuses on its own.
  df <- data.frame(A = c(1, 0, 1, 0, 1), EBA = c(1, 2, 1, 2, 2),
                   O = c(1, 0, 1, 0, 0))
  expect_error(cora_truth_table(cora_context(df, "O")), "'EBA'")
  ctx <- cora_context(df, "O", domains = list(EBA = 0:2))
  expect_equal(nrow(cora_truth_table(ctx)), 3L)
  for (alg in c("ON-DC", "ON-OFF")) {
    ctx <- cora_context(df, "O", domains = list(EBA = 0:2), algorithm = alg)
    expect_true(length(cora_prime_implicants(ctx)) > 0L)
  }
})

test_that("a declared condition may be constant in the data", {
  df <- data.frame(A = c(1, 0, 1, 0), B = c(0, 0, 1, 1),
                   EBA = c(1, 1, 1, 1), O = c(1, 0, 1, 0))
  expect_error(cora_prime_implicants(cora_context(df, "O")), "constants")
  for (alg in c("ON-DC", "ON-OFF")) {
    ctx <- cora_context(df, "O", domains = list(EBA = 0:2), algorithm = alg)
    expect_equal(labels_of(cora_prime_implicants(ctx)), "A{1}")
  }
})

test_that("a free literal over a declared domain is not printed", {
  ## The outcome does not depend on EBA, so EBA must drop out even though
  ## the data show only two of its three values.
  df <- data.frame(A = c(1, 1, 0, 0), EBA = c(1, 2, 1, 2), O = c(1, 1, 0, 0))
  for (alg in c("ON-DC", "ON-OFF")) {
    ctx <- cora_context(df, "O", domains = list(EBA = 0:2), algorithm = alg)
    pis <- cora_prime_implicants(ctx)
    expect_equal(labels_of(pis), "A{1}")
    expect_equal(pis[[1L]]$raw_implicant[[2L]], 0:2)
  }
})

test_that("declaring the observed domain changes nothing", {
  df <- data.frame(A = c(1, 0, 1, 0, 2), B = c(1, 0, 0, 1, 1),
                   C = c(0, 1, 1, 0, 0), OUT = c(1, 1, 0, 1, 0))
  full <- list(A = 0:2, B = 0:1, C = 0:1)
  for (alg in c("ON-DC", "ON-OFF")) {
    a <- cora_context(df, "OUT", algorithm = alg)
    b <- cora_context(df, "OUT", algorithm = alg, domains = full)
    expect_equal(vapply(cora_prime_implicants(a), format, ""),
                 vapply(cora_prime_implicants(b), format, ""))
    expect_equal(vapply(cora_irredundant_sums(a), format, ""),
                 vapply(cora_irredundant_sums(b), format, ""))
  }
})

test_that("the two algorithms agree when a domain has unobserved values", {
  set.seed(42)
  for (it in 1:40) {
    df <- data.frame(A = sample(0:1, 8, TRUE), B = sample(0:2, 8, TRUE),
                     C = sample(0:1, 8, TRUE), O = sample(0:1, 8, TRUE))
    if (any(vapply(df, function(v) length(unique(v)) < 2L, TRUE)) ||
        !identical(sort(unique(df$B)), 0:2)) next
    dom <- list(B = 0:3)
    dc <- cora_context(df, "O", algorithm = "ON-DC", domains = dom)
    oo <- cora_context(df, "O", algorithm = "ON-OFF", domains = dom)
    expect_equal(labels_of(cora_prime_implicants(dc)),
                 labels_of(cora_prime_implicants(oo)))
  }
})

test_that("bad declarations are refused", {
  df <- data.frame(A = c(1, 0, 1, 0), B = c(0, 1, 2, 1), O = c(1, 0, 1, 0))
  expect_error(cora_context(df, "O", domains = list(0:2)), "named list")
  expect_error(cora_context(df, "O", domains = list(B = 1:3)), "0, 1, \\.\\.\\.")
  expect_error(cora_context(df, "O", domains = list(B = 0)), "at least two")
  expect_error(cora_context(df, "O", domains = list(B = c(0, NA))), "'B'")
  expect_error(cora_context(df, "O", domains = list(B = 0:2, B = 0:2)), "twice")
  expect_error(cora_truth_table(cora_context(df, "O", domains = list(B = 0:1))),
               "outside its declared domain: 2")
  expect_error(cora_truth_table(cora_context(df, "O", domains = list(Z = 0:1))),
               "not conditions: .Z.")
  expect_error(cora_truth_table(cora_context(df, "O", domains = list(O = 0:1))),
               "not conditions: .O.")
})

test_that("domains follow renamed columns", {
  df <- data.frame(first = c(1, 0, 1, 0), second = c(1, 1, 2, 2),
                   O = c(1, 0, 1, 0))
  ctx <- cora_context(df, "O", rename_columns = TRUE,
                      domains = list(second = 0:2))
  expect_equal(labels_of(cora_prime_implicants(ctx)), "A{1}")
})

test_that("data mining hands each tuple its own declarations", {
  df <- data.frame(A = c(1, 0, 1, 0, 1), EBA = c(1, 2, 1, 2, 1),
                   C = c(0, 0, 1, 1, 0), O = c(1, 0, 1, 0, 1))
  expect_error(cora_data_mining(df, "O", len_of_tuple = 1), "'EBA'")
  res <- cora_data_mining(df, "O", len_of_tuple = 1,
                          domains = list(EBA = 0:2))
  expect_equal(res$Combination, c("A", "EBA", "C"))
  expect_equal(res$Nr_of_systems[1:2], c(1L, 1L))
})
