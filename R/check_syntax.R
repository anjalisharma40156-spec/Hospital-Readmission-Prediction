script_files <- list.files(
  "R",
  pattern = "[.]R$",
  full.names = TRUE
)

for (script_file in script_files) {
  parse(script_file)
}

cat("Parsed", length(script_files), "R scripts successfully.\n")
