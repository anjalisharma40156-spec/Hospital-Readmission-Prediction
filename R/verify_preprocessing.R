p <- readRDS("data/preprocessed.rds")

cat("Train matrix:", nrow(p$train_matrix), "x", ncol(p$train_matrix), "\n")
cat("Test matrix:", nrow(p$test_matrix), "x", ncol(p$test_matrix), "\n")
cat("Training target distribution:\n")
print(table(p$train_y))
cat("Testing target distribution:\n")
print(table(p$test_y))
