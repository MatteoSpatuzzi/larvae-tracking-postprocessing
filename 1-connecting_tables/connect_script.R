library(stringr)
library(readr)
library(dplyr)
library(this.path)

script_dir <- this.dir()
source(file.path(script_dir,"stitching_function.R"))
source(file.path(script_dir, "../utility_functions/command_pipeline.R"))

# Parse optional arguments with defaults

screen.dir <- get_arg_value("--screen_dir", NA) 

start_thresh <- get_arg_value("--start_thresh", 10) %>% as.numeric(.)
frame_dist <- get_arg_value("--frame_dist", 2)  %>% as.numeric(.)
dist <- get_arg_value("--dist", 50)  %>% as.numeric(.)
discard_thr <- get_arg_value("--discard_thr", 25) %>% as.numeric(.)

if(!dir.exists(screen.dir)) stop("Error: --screen_dir must be an valid directory")
if(frame_dist%%1 != 0) stop("Error: --frame_dist must be an integer")
if(start_thresh%%1 != 0) stop("Error: --start_thresh must be an integer")
if(discard_thr < 0 | start_thresh < 0| frame_dist < 0| dist < 0) stop("Error: --discard_thr, --start_thresh, --frame_dist and --dist must all be positive.")

# Print parsed arguments (for debugging or confirmation)
cat("Arguments parsed:\n")
cat("Input Directory: ",  file.path(screen.dir, "Analysis"), "\n")
cat("Output Directory: ",  file.path(screen.dir, "Analysis"), "\n")
cat("Start Threshold: ", start_thresh, "\n")
cat("Frame Distance: ", frame_dist, "\n")
cat("Search Radius (dist): ", dist, "\n")
cat("Discard Threshold: ", discard_thr, "\n")

data.in.dir <- file.path(screen.dir, "Analysis")
data.out.dir <- file.path(screen.dir, "Analysis")

plate_dirs <- list.files(data.in.dir, recursive = FALSE)

for (plate in plate_dirs){
  
  plate_dir <- file.path(data.in.dir, plate)
  print(plate_dir)
  files <- list.files(file.path(plate_dir), pattern = "tracking-table.csv")
  print(files)
  print(paste("Found", length(files), "Tracking Tables"))
  
  for (file in files){
    
    print(file)
    dat <- read.csv(file.path(plate_dir, file), header = TRUE)
    dat_connected <- stitch_tracking_table(dat, start_thresh = start_thresh, frame_dist = frame_dist, dist = dist, discard_thr = discard_thr)
    
    new_file  <- paste(substr(file, 1, str_locate(file, ".csv")[1]-1), "connected.csv", sep = "-")
    write.csv(dat_connected, file.path(data.out.dir, plate, new_file))
  }
}
