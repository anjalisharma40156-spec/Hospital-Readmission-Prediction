logistic <- read.csv("outputs/logistic_metrics.csv", stringsAsFactors = FALSE)
tree <- read.csv("outputs/decision_tree_metrics.csv", stringsAsFactors = FALSE)
comparison <- rbind(logistic, tree)
write.csv(comparison, "outputs/model_comparison.csv", row.names = FALSE)

comparison_long <- data.frame(
  model = rep(comparison$model, 4),
  metric = rep(c("accuracy", "precision", "recall", "f1_score"), each = nrow(comparison)),
  value = as.numeric(unlist(comparison[, c("accuracy", "precision", "recall", "f1_score")]))
)

comparison_plot <- ggplot2::ggplot(
  comparison_long,
  ggplot2::aes(x = metric, y = value, fill = model)
) +
  ggplot2::geom_col(position = ggplot2::position_dodge(width = 0.75), width = 0.65) +
  ggplot2::scale_y_continuous(limits = c(0, 1)) +
  ggplot2::labs(
    title = "Hospital Readmission Model Comparison",
    x = NULL,
    y = "Score"
  ) +
  ggplot2::theme_minimal()
ggplot2::ggsave("outputs/model_comparison.png", comparison_plot, width = 8, height = 5, dpi = 150)

print(comparison)
