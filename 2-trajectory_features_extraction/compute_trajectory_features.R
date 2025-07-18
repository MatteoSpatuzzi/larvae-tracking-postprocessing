library(readr)
library(dplyr)
library(stringr)

library(geometry)
library(proxy)
library(doParallel)
library(this.path)

script_dir <- this.dir()
source(file.path(script_dir, "../utility_functions/command_pipeline.R"))

# Parse optional arguments with defaults

screen.dir <- get_arg_value("--screen_dir", NA) # string, path to screen directory, should follow the DMP default architecture
lethality.data.bool <- get_arg_value("--lethality_data", FALSE) # boolean, if TRUE, count_start and count_end must be provided in layout_metadata.csv
connected <- get_arg_value("--connected", TRUE) # boolean, indicates whether to use normal or "connected" tracking tables.

# Throw errors if there are issues with the arguments
if(!dir.exists(screen.dir)) stop("Error: --screen_dir must be an valid directory")
if(lethality.data.bool != TRUE & lethality.data.bool != FALSE) stop("Error: --lethality_data must be TRUE or FALSE")
if(connected != TRUE & connected != FALSE) stop("Error: --connected must be TRUE or FALSE")

# Print parsed arguments (for debugging or confirmation)

cat("Arguments parsed:\n")
cat("Input Directory: ", screen.dir, "\n")
cat("Lethality data present", lethality.data.bool, "\n")
cat("Using connected tracking tables: ", connected, "\n")

print(getwd())

data.preprocessed.dir <- file.path(screen.dir, "Preprocess")
data.in.dir <- file.path(screen.dir, "Analysis")
data.out.dir <- file.path(screen.dir, "Results")

layout.metadata.path <- file.path(screen.dir, "layout_metadata.csv") # Layout metadata path
layout.metadata.data <- read.csv(layout.metadata.path, sep = ",", row.names = NULL)
layout.metadata.data <- layout.metadata.data[order(layout.metadata.data$Plate), ]

missing.idx <- which(is.na(layout.metadata.data$Plate))
if(length(missing.idx > 0)){
  layout.metadata.data <- layout.metadata.data[-missing.idx,]
}

processed.videos.paths <- list.files(data.preprocessed.dir, recursive = TRUE, pattern = "--mov\\.tif") # .tif file paths from "Preprocess" dir to identify which ones have been preprocessed

#Resolve the value of `connected` value. 

if(connected == FALSE){
  tracking.table.paths <- list.files(data.in.dir, recursive = TRUE, pattern = "tracking-table.csv") # get tracking tables from "Analyis" dir
  lineage_col <- "lineageId" # set up correct column name to index larvae

}else{
  tracking.table.paths <- list.files(data.in.dir, recursive = TRUE, pattern = "table-connected.csv")
  lineage_col <- "parent_lineage"
}

# Return number of experiments, preprocessed wells and tracking tables, sanity check before proceeding

cat("Counts of wells and tables:\n")
print(paste0("The screen contains ", dim(layout.metadata.data)[1], " registered wells.")) 
print(paste0("The screen contains ", length(processed.videos.paths), " preprocessed wells.")) 
print(paste0("The screen contains ", length(tracking.table.paths), " tracking tables."))

# Ask to proceed

cat("Do you want to proceed? (yes/no): ")
response <- ""

while(!(response %in% c("yes", "no", "n", "y"))){
  
  response <- tolower(trimws(readLines(con = "stdin", n = 1)))
  
  if(!(response %in% c("yes", "no"))){
    cat("Please enter a valid response: \"yes\" or \"no\".")
  }else{
    if (response == "no") {
      cat("Exiting script.\n")
      quit(status = 1)
    }
  }
}

cat("Proceeding with the script...\n")

# Set up parallel computing

ncpu <- 16
cluster <- makeCluster(ncpu, type = "FORK")
registerDoParallel(cluster)

cat("Parallel computation set up...\n")
cat("Beginning iteration...\n")

larvae.summary.list <- foreach(w = 1:dim(layout.metadata.data)[1],  .packages = c('stringr', 'geometry', 'proxy')) %dopar% {

  experiment <- layout.metadata.data[w,]
  
  # Get metadata information
  
  plate <- experiment$Plate
  well <- experiment$Well
  concentration <- experiment$Concentration
  temperature <- experiment$Temperature
  drug <- experiment$Pesticide_Id
  
  print("Plate:")
  print(plate)
  print("Well:")
  print(well)
  
  is.control <- ifelse(concentration == 0, TRUE, FALSE)
  
  # Set up empty dataframe with metadata

  output.df <- data.frame(Plate = plate, 
               Well = well,
               lineage.id = NA,
               n.frames = NA,
               displacement = NA, 
               dist.travelled = NA, 
               speed = NA,
               straightness = NA,
               cvxh.perimeter = NA,
               cvxh.area = NA, 
               wandering = NA, 
               curvature = NA, 
               gyradius = NA,
               aspect.ratio = NA,
               explored_area = NA,
               is_control = is.control,
               count_start = NA,
               count_end = NA,
               fraction_end = NA,
               count_adult = NA,
               fraction_adult = NA,
               drug = drug,
               concentration = concentration,
               temperature = temperature,
               drug_class = NA,
               UMAP.1_coord = NA,
               UMAP.2_coord = NA,
               mov_file = NA,
               max_proj = NA,
               track_table = NA, 
               row.names = c(paste(plate, well, sep = "--"))
                )
  

  # Check if there is a preprocessed video file ####
  
  preprocessed <- FALSE
  i <- 0
  
  while(preprocessed != TRUE & i < length(processed.videos.paths)){
    i <- i+1
    preprocessed <- str_detect(processed.videos.paths[i], paste(plate, well, sep = "--"))
  }
  
  # If not, return dataframe and end iteration
  
  if(preprocessed != TRUE){
    return(output.df)
    next
  }
  
  max_proj <- str_replace(processed.videos.paths[i], "mov.tif", "max.tif")
  
  output.df$mov_file <- paste0("Preprocess/", processed.videos.paths[i]) 
  output.df$max_proj <- paste0("Preprocess/", max_proj) 
  
  # Is there a tracking table file 
  
  tracked <- FALSE
  t <- 0
  
    while(tracked != TRUE & t < length(tracking.table.paths)){
    t <- t + 1
    tracked <- str_detect(tracking.table.paths[t], paste(plate, well, sep = "--"))
  }
  
  # If not, return dataframe and end iteration
  
  if(tracked != TRUE){
    
    return(output.df)
    next
  }
  
  output.df$track_table <- paste0("Analysis/", tracking.table.paths[t]) 
  
  # Read tracking table 

  data.file <- tracking.table.paths[t]
  data <- read.csv(file.path(data.in.dir, data.file), header = TRUE)

  # There is one lineage per larva at the beginning so any lineage ID not found
  # at the 'first' time point should be discarded
  # 'First' time point set at 10 frames (2fps) to skip the initial 'pileup'
  
  lineage.IDs <- unique(data[data$frame == 10, lineage_col])
  
  idx <- 0
  n <- length(lineage.IDs)
  
  output.df <- output.df %>% slice(rep(1, n))
  output.df$lineage.id <- lineage.IDs

  for(j in lineage.IDs) {
    idx <- idx + 1
    pts <- data[data[,lineage_col] == j & order(data$frame), c("Center_of_the_object_0", "Center_of_the_object_1")]

    pts <- pts[which(pts$Center_of_the_object_0>0 & pts$Center_of_the_object_1>0),]
    n.frames <- nrow(pts)
    if(n.frames < 3) {
      output.df[idx,] <- NA
    } else {
      d <- as.matrix(dist(pts))
      disp <- dist(pts[c(1, nrow(pts)),]) # Absolute displacemement from starting point
      output.df$displacement[idx] <- disp[1] 
      d.travelled <- sum(diag(d[-1,-ncol(d)]))
      output.df$n.frames[idx] <- n.frames # number of frames that lineage is stracked for
      output.df$dist.travelled[idx] <- d.travelled # distance travelled over all time points
      output.df$straightness[idx] <- disp/d.travelled # ratio of displacememnt to distance
      # Add jitter so that convex hull can be computed in all cases
      noisy.pts <- data.frame(lapply(pts, jitter, factor = 1))
      cvxh <- convhulln(noisy.pts, output.options = "FA")
      output.df$cvxh.perimeter[idx] <- cvxh$area # In 2d cvxh$area is perimeter
      output.df$cvxh.area[idx] <- cvxh$vol # In 2d cvxh$vol is area 
      output.df$wandering[idx] <- d.travelled/cvxh$area # ratio of distance to area
      output.df$speed[idx] <- d.travelled/n.frames # speed of larva
      s <- proxy::simil(pts, method = "cosine")
      s <- as.matrix(acos(pmin(pmax(s, -1.0), 1.0))) # Avoid problem with numerical precision
      output.df$curvature[idx] <- sum(diag(s[-1,-ncol(s)])) #how much the trajectory bends or deviates from a straight path
      centre <- colMeans(pts)
      r <- as.matrix(dist(rbind(centre, pts)))[-1, 1]
      output.df$gyradius[idx] <- sqrt(sum(r^2)/nrow(pts)) # spread of of points  around the centroid
      pca <- prcomp(pts, retx = FALSE)
      output.df$aspect.ratio[idx] <- pca$sdev[2]/pca$sdev[1]
    }
  } # End loop on lineages
  
  
  ##### Is there lethality data? ####
  
  
  if(lethality.data.bool != FALSE){
    
    #Add lethality data
    
    lethal.idx <- which(layout.metadata.data$Plate == plate & layout.metadata.data$Well == well)
    
    if(length(lethal.idx)>0) {
      count_start <- as.integer(layout.metadata.data[lethal.idx, "count_start"])
      count_end <- as.integer(layout.metadata.data[lethal.idx, "count_end"])
      fraction_end <- round(count_end/count_start, digits = 2)
      output.df$count_start <- count_start
      output.df$count_end <- count_end
      output.df$fraction_end <- fraction_end
      
      if("count_adults" %in% colnames(layout.metadata.data)){
        count_adult <- as.integer(layout.metadata.data[lethal.idx, "count_adults"])
        fraction_adult <- round(count_adult/count_start, digits = 2) 
        output.df$count_adult <- count_adult
        output.df$fraction_adult <- fraction_adult
      }
    }
  }
  
  # Add area explored by all lineages, equal for all larve in the same well 
  
  pts <- data[, c("Center_of_the_object_0", "Center_of_the_object_1")]
  pts <- pts[which(pts$Center_of_the_object_0>0 & pts$Center_of_the_object_1>0),]
  noisy.pts <- data.frame(lapply(pts, jitter, factor = 1))
  cvxh <- convhulln(noisy.pts, output.options = "FA")
  
  output.df$explored_area <- cvxh$vol
  
  return(output.df)
  print("Iteration done!")

}

larvae.summary.df <- do.call(rbind, larvae.summary.list)
rownames(larvae.summary.df) <- paste(larvae.summary.df$Plate, larvae.summary.df$Well, larvae.summary.df$lineage.id, sep = "_")
larvae.summary.df$lineage.well <- paste(larvae.summary.df$Plate, larvae.summary.df$Well)

# Define numeric columns to average
columns_to_average <- c("displacement", "dist.travelled", "speed", "straightness", 
                        "cvxh.perimeter", "cvxh.area", "wandering", "curvature", 
                        "gyradius", "aspect.ratio", "explored_area")

# Summarize dataframe to well level

well.summary.df <- larvae.summary.df %>%
  group_by(lineage.well) %>%
  summarise(across(all_of(columns_to_average), ~ mean(.x, na.rm = TRUE), .names = "{.col}"),
            across(-c(all_of(columns_to_average)), first)) %>%
  ungroup() %>% 
  select(., -lineage.well)

larvae.summary.df <- larvae.summary.df %>% select(., -lineage.well)
well.summary.df <- well.summary.df[,colnames(larvae.summary.df)]

write.csv(larvae.summary.df, file.path(data.out.dir, "larvae.summaries.csv")) # export data.frames to Results/
write.csv(well.summary.df, file.path(data.out.dir, "well.summaries.csv"))
