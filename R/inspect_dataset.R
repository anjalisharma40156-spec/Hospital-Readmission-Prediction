d <- read.csv(
  "data/diabetic_data.csv",
  na.strings = c("?", ""),
  stringsAsFactors = FALSE
)

cat("Rows:", nrow(d), "\n")
cat("Columns:", ncol(d), "\n")
print(table(d[["readmitted"]], useNA = "ifany"))
