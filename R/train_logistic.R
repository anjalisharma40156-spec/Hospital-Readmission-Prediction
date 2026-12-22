set.seed(2026)
source("R/check_dependencies.R")

preprocessed <- readRDS("data/preprocessed.rds")
dir.create("outputs", showWarnings = FALSE)

train_x <- cbind("(Intercept)" = 1, preprocessed$train_matrix)
test_x <- cbind("(Intercept)" = 1, preprocessed$test_matrix)

logistic_fit <- glm.fit(
  x = train_x,
  y = preprocessed$train_y,
  family = binomial(),
  control = glm.control(maxit = 50)
)

coefficients <- logistic_fit$coefficients
coefficients[is.na(coefficients)] <- 0
probabilities <- as.numeric(plogis(test_x %*% coefficients))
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
  model = "Logistic Regression",
  accuracy = accuracy,
  precision = precision,
  recall = recall,
  f1_score = f1,
  auc = auc_value
)
write.csv(metrics, "outputs/logistic_metrics.csv", row.names = FALSE)
saveRDS(list(fit = logistic_fit, coefficients = coefficients), "outputs/logistic_model.rds")

cm_data <- as.data.frame(cm)
cm_plot <- ggplot2::ggplot(cm_data, ggplot2::aes(x = predicted, y = actual, fill = Freq)) +
  ggplot2::geom_tile(color = "white") +
  ggplot2::geom_text(ggplot2::aes(label = Freq), color = "black", size = 6) +
  ggplot2::scale_fill_gradient(low = "#FDE2E2", high = "#B91C1C") +
  ggplot2::labs(
    title = "Logistic Regression Confusion Matrix",
    x = "Predicted",
    y = "Actual"
  ) +
  ggplot2::theme_minimal()
ggplot2::ggsave("outputs/logistic_confusion_matrix.png", cm_plot, width = 7, height = 5, dpi = 150)

roc_data <- data.frame(
  specificity = roc_object$specificities,
  sensitivity = roc_object$sensitivities
)
roc_plot <- ggplot2::ggplot(roc_data, ggplot2::aes(x = 1 - specificity, y = sensitivity)) +
  ggplot2::geom_line(linewidth = 1, color = "#2563EB") +
  ggplot2::geom_abline(intercept = 0, slope = 1, linetype = "dashed", color = "grey50") +
  ggplot2::labs(
    title = "Logistic Regression ROC Curve",
    subtitle = paste("AUC =", round(auc_value, 4)),
    x = "False Positive Rate",
    y = "True Positive Rate"
  ) +
  ggplot2::theme_minimal()
ggplot2::ggsave("outputs/logistic_roc.png", roc_plot, width = 7, height = 5, dpi = 150)

coefficient_importance <- data.frame(
  feature = names(coefficients),
  coefficient = coefficients
)
coefficient_importance <- coefficient_importance[
  coefficient_importance$feature != "(Intercept)",
  ,
  drop = FALSE
]
coefficient_importance$absolute_coefficient <- abs(coefficient_importance$coefficient)
coefficient_importance <- head(
  coefficient_importance[order(-coefficient_importance$absolute_coefficient), ],
  20
)
write.csv(coefficient_importance, "outputs/logistic_feature_importance.csv", row.names = FALSE)

print(metrics)
print(cm)
