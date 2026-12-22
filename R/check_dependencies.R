required_packages <- c("ggplot2", "pROC", "rpart", "tidyr")

missing_packages <- required_packages[
  !vapply(required_packages, requireNamespace, logical(1), quietly = TRUE)
]

if (length(missing_packages) > 0) {
  message("Installing missing packages: ", paste(missing_packages, collapse = ", "))
  user_library <- Sys.getenv("R_LIBS_USER")
  if (!nzchar(user_library)) {
    user_library <- file.path(Sys.getenv("HOME"), "R", "library")
  }
  dir.create(user_library, recursive = TRUE, showWarnings = FALSE)
  .libPaths(c(user_library, .libPaths()))
  install.packages(
    missing_packages,
    repos = "https://cloud.r-project.org",
    dependencies = TRUE,
    lib = user_library
  )
}

for (package_name in required_packages) {
  if (!requireNamespace(package_name, quietly = TRUE)) {
    stop("Required package is unavailable: ", package_name)
  }
}

cat("All required R packages are available.\n")
