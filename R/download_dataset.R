dir.create("data", showWarnings = FALSE, recursive = TRUE)

dataset_url <- paste0(
  "https://archive.ics.uci.edu/static/public/296/",
  "diabetes+130-us+hospitals+for+years+1999-2008.zip"
)
archive_path <- file.path("data", "dataset.zip")
csv_path <- file.path("data", "diabetic_data.csv")

if (!file.exists(csv_path)) {
  if (!file.exists(archive_path)) {
    options(timeout = max(300, getOption("timeout")))
    download.file(dataset_url, archive_path, mode = "wb")
  }
  unzip(archive_path, exdir = "data")
}

if (!file.exists(csv_path)) {
  stop("UCI dataset CSV was not found after download.")
}

cat("Dataset available at:", csv_path, "\n")
