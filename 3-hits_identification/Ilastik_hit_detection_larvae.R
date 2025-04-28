library(dplyr)

source("../utility_functions/command_pipeline.R")
source("../utility_functions/hit_identification.R")

data.file <- get_arg_value("--input_file", FALSE)
data.out.dir <- get_arg_value("--output_dir", ".") # the output file is set in the current directory unless specified otherwise 
corr.thresh <- get_arg_value("--correlation.threshold", 0.6) # threshold for correlation between features

if(!file.exists(screen.dir)) stop("Error: --input_file must be an valid file")
if(!dir.exists(data.out.dir)) stop("Error: --output_dir must be an valid file")
if( corr.thresh > 1 | corr.thresh <= 0) stop("Error: ----correlation.threshold can't be higher than 1 or below 0")

# Print parsed arguments (for debugging or confirmation)

cat("Arguments parsed:\n")
cat("Input file: ", data.file, "\n")
cat("Output directory: ", data.out.dir, "\n")
cat("Correlation threshold: ", corr.thresh, "\n")

preprocess.version <- "0.5.2"
training.version <- "2"
ilastik.version <- "1.4.0"
data.version <- paste0("--", preprocess.version, "-", training.version, "-", ilastik.version, "--")

# Trajectory features 

tr.feature.names <- c("displacement", 
                      "speed", 
                      "dist.travelled", 
                      "straightness", 
                      "cvxh.perimeter", 
                      "cvxh.area", 
                      "wandering", 
                      "curvature", 
                      "gyradius", 
                      "aspect.ratio")

# Read trajectory data file

larva.data <- read.csv(data.file, sep = "\t")
larva.data <- larva.data %>% filter(!is.na(dist.travelled))
tr.feature.names.trim <- colnames(feature_correlation_trim(larva.data[,tr.feature.names], cor_limit = corr.thresh))

# Remove rows with missing data
idx.to.keep <- which(!is.na(larva.data$wandering))

# Compare treatments to the distribution of all controls
# Features correlations are sufficiently low across the whole screen to make
# the covariance matrix non-singular.
ctrl.larva.data <- larva.data[idx.to.keep,]
ctrl.larva.data <- ctrl.larva.data[ctrl.larva.data$concentration == 0,]
# Use robust estimators for control distribution
rob.est <- cov.mcd(ctrl.larva.data[,tr.feature.names.trim])
ctrl.mean <- rob.est$center
ctrl.cov <- rob.est$cov
D <- mahalanobis(larva.data[idx.to.keep,tr.feature.names.trim], ctrl.mean, ctrl.cov)
D_control <- mahalanobis(ctrl.larva.data[idx.to.keep,tr.feature.names.trim], ctrl.mean, ctrl.cov)
mhnb_thr <- quantile(D_control, 0.9, na.rm = TRUE)

larva.data$outlier <- FALSE
larva.data[idx.to.keep,][which(D >= mhnb_thr),]$outlier <- TRUE
larva.data$WellID <- paste(larva.data$Plate, larva.data$Well, sep = "")

larva.data.test.summary <- larva.data %>%
  group_by(WellID) %>%
  summarize(
    n_normal = sum(outlier == FALSE),
    n_outliers = sum(outlier == TRUE),
    total = n(),
    p.value = binom.test(x = sum(outlier == TRUE), n = n(), p = 0.1)$p.value,
    is_control = first(is_control),
    count_start = first(count_start),
    count_end = first(count_end),
    fraction_end = first(fraction_end),
    count_adult = first(count_adult),
    fraction_adult = first(fraction_adult),
    drug = first(drug),
    concentration = first(concentration),
    temperature = first(temperature),
    drug_class = first(drug_class),
    compound.UMAP1 = first(compound.UMAP1),
    compound.UMAP2 = first(compound.UMAP2),
    .groups = 'drop'
  ) %>% as.data.frame(.)

larva.data.test.summary$p.value_adj <- p.adjust(larva.data.test.summary$p.value, method = "fdr")

larva.data.test.replicates <- 
  larva.data.test.summary %>%
  group_by(drug, concentration, temperature) %>%
  summarize(
    n_replicates = n(),
    hits = sum(p.value_adj < 0.01)
  )

# write files for each well and replicate summary, update input file with "hit" information

write.csv(larva.data, data.file)
write.csv(larva.data.test.summary, paste0(data.out.dir,"/ilastik_trajectory", data.version, "larvae_hits.csv", sep = "-"))
write.csv(larva.data.test.replicates, paste0(data.out.dir,"/ilastik_trajectory", data.version, "larvae_replicates.csv", sep = "-"))

