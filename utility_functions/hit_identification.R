#' Remove Highly Correlated Features
#'
#' This function iteratively removes features from a dataset that have high correlation
#' with other features, using a specified correlation threshold.
#'
#' @param features_dat A data frame or matrix of features where columns represent different features.
#' @param cor_limit A numeric value specifying the absolute correlation threshold above which features
#'        are considered too correlated and candidates for removal. Default is 0.6.
#'
#' @return A modified version of `features_dat` with highly correlated features removed.
#' @export
#'
#' @examples
#' # Example usage with a sample dataset
#' set.seed(123)
#' sample_data <- as.data.frame(matrix(rnorm(1000), ncol = 10))
#' cleaned_data <- feature_correlation_trim(sample_data, cor_limit = 0.7)

feature_correlation_trim <- function(features_dat, cor_limit = 0.6){
  
  # Initialize a boolean flag to control the while loop
  corr_bool <- TRUE
  
  # Iteratively remove highly correlated features
  while(corr_bool == TRUE){
    
    # Compute correlation matrix for the dataset
    cor_map <- cor(as.matrix(features_dat))
    
    # Set upper triangle and diagonal values to zero to avoid redundant comparisons
    cor_map[upper.tri(cor_map)] <- 0
    diag(cor_map) <- 0
    
    # Count the number of correlations exceeding the threshold for each feature
    cor_vec <- apply(cor_map, 2, function(x) sum(abs(x) > cor_limit, na.rm = TRUE))
    
    # Order features by the number of high correlations (descending order)
    cor_order <- order(cor_vec, decreasing = TRUE)
    
    # If the most correlated feature has any correlations above the threshold, remove it
    if (max(cor_vec) > 0) {
      features_dat <- features_dat[, -cor_order[1]]  # Remove the most correlated feature
    } else {
      corr_bool <- FALSE  # Exit the loop if no features exceed the correlation threshold
    }
  }
  
  # Return the filtered dataset with reduced correlation between features
  return(features_dat)
}