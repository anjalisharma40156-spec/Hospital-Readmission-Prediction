d <- read.csv(
  "data/diabetic_data.csv",
  na.strings = c("?", ""),
  stringsAsFactors = FALSE
)

cat("Original target categories:\n")
print(table(d[["readmitted"]], useNA = "ifany"))
cat("\nBinary target definition:\n")
binary_target <- as.integer(d[["readmitted"]] == "<30")
print(table(binary_target, useNA = "ifany"))

cat("\nClasses: binary; no multiclass model is used.\n")
cat("Positive class: readmitted within 30 days (<30).\n")
cat("Negative class: readmitted after 30 days (>30) or no readmission (NO).\n")
