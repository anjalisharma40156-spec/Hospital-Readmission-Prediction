set.seed(2026)
source("R/check_dependencies.R")

preprocessed <- readRDS("data/preprocessed.rds")
train_x <- preprocessed$train_matrix
train_y <- preprocessed$train_y
test_x <- preprocessed$test_matrix
test_y <- preprocessed$test_y

# Create a stratified validation split only from the training portion.
positive_validation <- which(train_y == 1)
negative_validation <- which(train_y == 0)
validation_positive <- sample(
  positive_validation,
  floor(0.20 * length(positive_validation))
)
validation_negative <- sample(
  negative_validation,
  floor(0.20 * length(negative_validation))
)
validation_indices <- sort(c(validation_positive, validation_negative))
fit_indices <- setdiff(seq_along(train_y), validation_indices)

fit_x <- train_x[fit_indices, , drop = FALSE]
fit_y <- train_y[fit_indices]
validation_x <- train_x[validation_indices, , drop = FALSE]
validation_y <- train_y[validation_indices]

calculate_metrics <- function(actual, probabilities, threshold) {
  predictions <- as.integer(probabilities >= threshold)
  cm <- table(
    actual = factor(actual, levels = c(0, 1)),
    predicted = factor(predictions, levels = c(0, 1))
  )
  tp <- cm["1", "1"]
  tn <- cm["0", "0"]
  fp <- cm["0", "1"]
  fn <- cm["1", "0"]
  accuracy <- (tp + tn) / sum(cm)
  precision <- ifelse(tp + fp == 0, 0, tp / (tp + fp))
  recall <- ifelse(tp + fn == 0, 0, tp / (tp + fn))
  f1 <- ifelse(precision + recall == 0, 0, 2 * precision * recall / (precision + recall))

  roc_object <- pROC::roc(
    response = actual,
    predictor = probabilities,
    quiet = TRUE,
    direction = "<"
  )

  list(
    metrics = data.frame(
      accuracy = accuracy,
      precision = precision,
      recall = recall,
      f1_score = f1,
      auc = as.numeric(pROC::auc(roc_object))
    ),
    cm = cm,
    roc = roc_object
  )
}

tune_threshold <- function(actual, probabilities) {
  candidates <- seq(0.05, 0.95, by = 0.01)
  scored <- vapply(candidates, function(threshold) {
    result <- calculate_metrics(actual, probabilities, threshold)
    result$metrics$f1_score
  }, numeric(1))
  candidates[which.max(scored)]
}

positive_count <- sum(fit_y == 1)
negative_count <- sum(fit_y == 0)
positive_weight <- negative_count / positive_count

# Train weighted Logistic Regression.
fit_x_with_intercept <- cbind("(Intercept)" = 1, fit_x)
validation_x_with_intercept <- cbind("(Intercept)" = 1, validation_x)
test_x_with_intercept <- cbind("(Intercept)" = 1, test_x)
logistic_weights <- ifelse(fit_y == 1, positive_weight, 1)

logistic_fit <- suppressWarnings(
  glm.fit(
    x = fit_x_with_intercept,
    y = fit_y,
    weights = logistic_weights,
    family = binomial(),
    control = glm.control(maxit = 50)
  )
)
logistic_coefficients <- logistic_fit$coefficients
logistic_coefficients[is.na(logistic_coefficients)] <- 0

logistic_validation_probability <- as.numeric(
  plogis(validation_x_with_intercept %*% logistic_coefficients)
)
logistic_threshold <- tune_threshold(validation_y, logistic_validation_probability)

logistic_test_probability <- as.numeric(
  plogis(test_x_with_intercept %*% logistic_coefficients)
)

# Train weighted Decision Tree.
tree_data <- as.data.frame(fit_x)
tree_data$readmitted_binary <- fit_y
validation_tree_data <- as.data.frame(validation_x)
test_tree_data <- as.data.frame(test_x)
case_weights <- ifelse(fit_y == 1, positive_weight, 1)

tree_fit <- rpart::rpart(
  readmitted_binary ~ .,
  data = tree_data,
  weights = case_weights,
  method = "anova",
  control = rpart::rpart.control(
    minsplit = 100,
    minbucket = 50,
    cp = 0.001,
    xval = 5
  )
)

tree_validation_probability <- as.numeric(
  predict(tree_fit, newdata = validation_tree_data)
)
tree_threshold <- tune_threshold(validation_y, tree_validation_probability)
tree_test_probability <- as.numeric(predict(tree_fit, newdata = test_tree_data))

logistic_result <- calculate_metrics(test_y, logistic_test_probability, logistic_threshold)
tree_result <- calculate_metrics(test_y, tree_test_probability, tree_threshold)

logistic_result$metrics$model <- "Logistic Regression (weighted)"
logistic_result$metrics$threshold <- logistic_threshold
logistic_result$metrics$class_weight_positive <- positive_weight

tree_result$metrics$model <- "Decision Tree (weighted)"
tree_result$metrics$threshold <- tree_threshold
tree_result$metrics$class_weight_positive <- positive_weight

improved_comparison <- rbind(
  logistic_result$metrics,
  tree_result$metrics
)
improved_comparison <- improved_comparison[, c(
  "model", "threshold", "class_weight_positive",
  "accuracy", "precision", "recall", "f1_score", "auc"
)]
write.csv(
  improved_comparison,
  "outputs/improved_model_comparison.csv",
  row.names = FALSE
)

original_comparison <- read.csv(
  "outputs/model_comparison.csv",
  stringsAsFactors = FALSE
)
original_comparison$approach <- "Original 0.50 threshold"
improved_comparison$approach <- "Training-only class weights and tuned threshold"
comparison_columns <- c(
  "model", "approach", "accuracy", "precision",
  "recall", "f1_score", "auc"
)
original_comparison$model[original_comparison$model == "Logistic Regression"] <- "Logistic Regression"
original_comparison$model[original_comparison$model == "Decision Tree"] <- "Decision Tree"
original_comparison <- original_comparison[, comparison_columns]
improved_comparison$model <- sub(" \\(weighted\\)", "", improved_comparison$model)
improved_comparison <- improved_comparison[, comparison_columns]

original_vs_improved <- rbind(original_comparison, improved_comparison)
write.csv(
  original_vs_improved,
  "outputs/original_vs_improved_comparison.csv",
  row.names = FALSE
)

saveRDS(
  list(
    logistic_coefficients = logistic_coefficients,
    logistic_threshold = logistic_threshold,
    logistic_weight = positive_weight,
    logistic_test_probability = logistic_test_probability,
    tree_fit = tree_fit,
    tree_threshold = tree_threshold,
    tree_weight = positive_weight,
    tree_test_probability = tree_test_probability
  ),
  "outputs/improved_models.rds"
)

write_confusion_plot <- function(cm, title, path, low_color, high_color) {
  cm_data <- as.data.frame(cm)
  plot <- ggplot2::ggplot(
    cm_data,
    ggplot2::aes(x = predicted, y = actual, fill = Freq)
  ) +
    ggplot2::geom_tile(color = "white") +
    ggplot2::geom_text(
      ggplot2::aes(label = Freq),
      color = "black",
      size = 6
    ) +
    ggplot2::scale_fill_gradient(low = low_color, high = high_color) +
    ggplot2::labs(title = title, x = "Predicted", y = "Actual") +
    ggplot2::theme_minimal()
  ggplot2::ggsave(path, plot, width = 7, height = 5, dpi = 150)
}

write_confusion_plot(
  logistic_result$cm,
  "Weighted Logistic Regression Confusion Matrix",
  "outputs/logistic_weighted_confusion_matrix.png",
  "#FDE2E2",
  "#B91C1C"
)
write_confusion_plot(
  tree_result$cm,
  "Weighted Decision Tree Confusion Matrix",
  "outputs/decision_tree_weighted_confusion_matrix.png",
  "#E5F4EA",
  "#15803D"
)

write_roc_plot <- function(roc_object, title, path, line_color) {
  roc_data <- data.frame(
    specificity = roc_object$specificities,
    sensitivity = roc_object$sensitivities
  )
  auc_value <- as.numeric(pROC::auc(roc_object))
  plot <- ggplot2::ggplot(
    roc_data,
    ggplot2::aes(x = 1 - specificity, y = sensitivity)
  ) +
    ggplot2::geom_line(linewidth = 1, color = line_color) +
    ggplot2::geom_abline(
      intercept = 0,
      slope = 1,
      linetype = "dashed",
      color = "grey50"
    ) +
    ggplot2::labs(
      title = title,
      subtitle = paste("AUC =", round(auc_value, 4)),
      x = "False Positive Rate",
      y = "True Positive Rate"
    ) +
    ggplot2::theme_minimal()
  ggplot2::ggsave(path, plot, width = 7, height = 5, dpi = 150)
}

write_roc_plot(
  logistic_result$roc,
  "Weighted Logistic Regression ROC Curve",
  "outputs/logistic_weighted_roc.png",
  "#2563EB"
)
write_roc_plot(
  tree_result$roc,
  "Weighted Decision Tree ROC Curve",
  "outputs/decision_tree_weighted_roc.png",
  "#059669"
)

cat("Stratified training validation split:",
    length(validation_indices), "validation rows;",
    length(fit_indices), "fit rows.\n")
cat("Positive class weight:", round(positive_weight, 4), "\n")
cat("Logistic tuned threshold:", logistic_threshold, "\n")
cat("Decision Tree tuned threshold:", tree_threshold, "\n")
print(improved_comparison)
cat("\nWeighted Logistic Regression confusion matrix:\n")
print(logistic_result$cm)
cat("\nWeighted Decision Tree confusion matrix:\n")
print(tree_result$cm)

comparison_plot_data <- original_vs_improved
comparison_plot_data$approach <- factor(
  comparison_plot_data$approach,
  levels = c("Original 0.50 threshold", "Training-only class weights and tuned threshold")
)
comparison_long <- tidyr::pivot_longer(
  comparison_plot_data,
  cols = c("accuracy", "precision", "recall", "f1_score", "auc"),
  names_to = "metric",
  values_to = "value"
)
comparison_plot <- ggplot2::ggplot(
  comparison_long,
  ggplot2::aes(x = metric, y = value, fill = approach)
) +
  ggplot2::geom_col(
    position = ggplot2::position_dodge(width = 0.75),
    width = 0.65
  ) +
  ggplot2::facet_wrap(~ model) +
  ggplot2::scale_y_continuous(limits = c(0, 1)) +
  ggplot2::labs(
    title = "Original vs Improved Binary Readmission Models",
    x = NULL,
    y = "Score"
  ) +
  ggplot2::theme_minimal() +
  ggplot2::theme(axis.text.x = ggplot2::element_text(angle = 45, hjust = 1))
ggplot2::ggsave(
  "outputs/original_vs_improved_comparison.png",
  comparison_plot,
  width = 10,
  height = 6,
  dpi = 150
)
