set.seed(2026)
source("R/check_dependencies.R")

preprocessed <- readRDS("data/preprocessed.rds")
dir.create("outputs", showWarnings = FALSE)

train_data <- as.data.frame(preprocessed$train_matrix)
train_data$readmitted_binary <- preprocessed$train_y
test_data <- as.data.frame(preprocessed$test_matrix)

tree_fit <- rpart::rpart(
  readmitted_binary ~ .,
  data = train_data,
  method = "anova",
  control = rpart::rpart.control(
    minsplit = 100,
    minbucket = 50,
    cp = 0.001,
    xval = 5
  )
)

probabilities <- as.numeric(predict(tree_fit, newdata = test_data))
predictions <- as.integer(probabilities >= 0.5)

cm <- table(
  actual = factor(preprocessed$test_y, levels = c(0, 1)),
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
  response = preprocessed$test_y,
  predictor = probabilities,
  quiet = TRUE,
  direction = "<"
)
auc_value <- as.numeric(pROC::auc(roc_object))

metrics <- data.frame(
  model = "Decision Tree",
  accuracy = accuracy,
  precision = precision,
  recall = recall,
  f1_score = f1,
  auc = auc_value
)
write.csv(metrics, "outputs/decision_tree_metrics.csv", row.names = FALSE)
saveRDS(tree_fit, "outputs/decision_tree_model.rds")

cm_data <- as.data.frame(cm)
cm_plot <- ggplot2::ggplot(cm_data, ggplot2::aes(x = predicted, y = actual, fill = Freq)) +
  ggplot2::geom_tile(color = "white") +
  ggplot2::geom_text(ggplot2::aes(label = Freq), color = "black", size = 6) +
  ggplot2::scale_fill_gradient(low = "#E5F4EA", high = "#15803D") +
  ggplot2::labs(
    title = "Decision Tree Confusion Matrix",
    x = "Predicted",
    y = "Actual"
  ) +
  ggplot2::theme_minimal()
ggplot2::ggsave("outputs/decision_tree_confusion_matrix.png", cm_plot, width = 7, height = 5, dpi = 150)

roc_data <- data.frame(
  specificity = roc_object$specificities,
  sensitivity = roc_object$sensitivities
)
roc_plot <- ggplot2::ggplot(roc_data, ggplot2::aes(x = 1 - specificity, y = sensitivity)) +
  ggplot2::geom_line(linewidth = 1, color = "#059669") +
  ggplot2::geom_abline(intercept = 0, slope = 1, linetype = "dashed", color = "grey50") +
  ggplot2::labs(
    title = "Decision Tree ROC Curve",
    subtitle = paste("AUC =", round(auc_value, 4)),
    x = "False Positive Rate",
    y = "True Positive Rate"
  ) +
  ggplot2::theme_minimal()
ggplot2::ggsave("outputs/decision_tree_roc.png", roc_plot, width = 7, height = 5, dpi = 150)

if (!is.null(tree_fit$variable.importance)) {
  importance <- sort(tree_fit$variable.importance, decreasing = TRUE)
  importance_data <- head(data.frame(
    feature = names(importance),
    importance = as.numeric(importance)
  ), 20)
  write.csv(importance_data, "outputs/decision_tree_feature_importance.csv", row.names = FALSE)
}

print(metrics)
print(cm)
