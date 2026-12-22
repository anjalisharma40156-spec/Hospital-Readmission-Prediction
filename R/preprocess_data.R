set.seed(2026)

source("R/check_dependencies.R")

csv_path <- file.path("data", "diabetic_data.csv")
if (!file.exists(csv_path)) {
  stop("Missing dataset: ", csv_path, ". Run R/download_dataset.R first.")
}

raw_data <- read.csv(
  csv_path,
  na.strings = c("?", ""),
  stringsAsFactors = FALSE
)

# One row per patient prevents repeated encounters from crossing train/test split.
data <- raw_data[!duplicated(raw_data$patient_nbr), , drop = FALSE]
data$readmitted_binary <- as.integer(data$readmitted == "<30")

# Identifier and information-poor fields are excluded.
irrelevant_columns <- c(
  "encounter_id", "patient_nbr", "weight", "payer_code",
  "medical_specialty", "readmitted"
)
data <- data[, setdiff(names(data), irrelevant_columns), drop = FALSE]

# Stratified split is performed before encoding or imputation.
positive_indices <- which(data$readmitted_binary == 1)
negative_indices <- which(data$readmitted_binary == 0)
train_positive <- sample(
  positive_indices,
  floor(0.80 * length(positive_indices))
)
train_negative <- sample(
  negative_indices,
  floor(0.80 * length(negative_indices))
)
train_indices <- sort(c(train_positive, train_negative))
train_raw <- data[train_indices, , drop = FALSE]
test_raw <- data[-train_indices, , drop = FALSE]

numeric_columns <- names(train_raw)[
  vapply(train_raw, is.numeric, logical(1)) &
    names(train_raw) != "readmitted_binary"
]
categorical_columns <- setdiff(
  names(train_raw),
  c(numeric_columns, "readmitted_binary")
)

# Numeric medians and categorical factor levels come only from training data.
numeric_medians <- vapply(
  numeric_columns,
  function(column) {
    median(train_raw[[column]], na.rm = TRUE)
  },
  numeric(1)
)

for (column in numeric_columns) {
  train_missing <- is.na(train_raw[[column]])
  test_missing <- is.na(test_raw[[column]])
  train_raw[[column]][train_missing] <- numeric_medians[[column]]
  test_raw[[column]][test_missing] <- numeric_medians[[column]]
}

train_encoded <- train_raw
test_encoded <- test_raw

retained_categorical_columns <- character()

for (column in categorical_columns) {
  train_values <- as.character(train_raw[[column]])
  test_values <- as.character(test_raw[[column]])
  train_values[is.na(train_values)] <- "Missing"
  test_values[is.na(test_values)] <- "Missing"

  levels_in_train <- sort(unique(train_values))
  if (!"Missing" %in% levels_in_train) {
    levels_in_train <- c(levels_in_train, "Missing")
  }
  if (length(levels_in_train) > 51) {
    level_counts <- sort(table(train_values), decreasing = TRUE)
    top_levels <- names(level_counts)[1:50]
    top_levels <- setdiff(top_levels, "Missing")
    train_values[!(train_values %in% top_levels) & train_values != "Missing"] <- "Other"
    test_values[!(test_values %in% top_levels) & test_values != "Missing"] <- "Other"
    levels_in_train <- c(sort(top_levels), "Other")
    if ("Missing" %in% train_values) {
      levels_in_train <- c(levels_in_train, "Missing")
    }
  }
  if (length(levels_in_train) < 2) {
    train_encoded[[column]] <- NULL
    test_encoded[[column]] <- NULL
    next
  }

  train_encoded[[column]] <- factor(train_values, levels = levels_in_train)
  test_values[!(test_values %in% levels_in_train)] <- "Missing"
  test_encoded[[column]] <- factor(test_values, levels = levels_in_train)
  retained_categorical_columns <- c(retained_categorical_columns, column)
}

categorical_columns <- retained_categorical_columns

train_predictors <- train_encoded[, setdiff(names(train_encoded), "readmitted_binary")]
test_predictors <- test_encoded[, setdiff(names(test_encoded), "readmitted_binary")]

train_formula <- as.formula(paste(
  "~",
  paste(names(train_predictors), collapse = " + ")
))
train_matrix <- model.matrix(train_formula, data = train_predictors)
test_matrix <- model.matrix(train_formula, data = test_predictors)

common_columns <- intersect(colnames(train_matrix), colnames(test_matrix))
common_columns <- setdiff(common_columns, "(Intercept)")
train_matrix <- train_matrix[, common_columns, drop = FALSE]
test_matrix <- test_matrix[, common_columns, drop = FALSE]

saveRDS(
  list(
    train_matrix = train_matrix,
    test_matrix = test_matrix,
    train_y = train_encoded$readmitted_binary,
    test_y = test_encoded$readmitted_binary,
    numeric_medians = numeric_medians,
    categorical_columns = categorical_columns,
    numeric_columns = numeric_columns
  ),
  "data/preprocessed.rds"
)

dir.create("outputs", showWarnings = FALSE)

class_counts <- data.frame(
  class = c("Not readmitted within 30 days", "Readmitted within 30 days"),
  count = c(sum(data$readmitted_binary == 0), sum(data$readmitted_binary == 1))
)

class_plot <- ggplot2::ggplot(class_counts, ggplot2::aes(x = class, y = count, fill = class)) +
  ggplot2::geom_col(show.legend = FALSE) +
  ggplot2::labs(
    title = "Readmission Target Distribution",
    x = NULL,
    y = "Number of unique patients"
  ) +
  ggplot2::theme_minimal() +
  ggplot2::theme(axis.text.x = ggplot2::element_text(angle = 20, hjust = 1))

ggplot2::ggsave(
  "outputs/target_distribution.png",
  class_plot,
  width = 8,
  height = 5,
  dpi = 150
)

cat(
  "Preprocessing complete:",
  nrow(train_raw), "training rows;",
  nrow(test_raw), "testing rows;",
  ncol(train_matrix), "encoded features.\n"
)
