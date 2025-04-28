# This script is a convenience in case the layout metadata csv has not been produced yet at this point. It is run with only 1 argument, the screen's directory, and it generates the layout_metadata.csv file for the screen with empty columns for all but the plate and well names. 

# Rscript layout_metadata_compiler.R --screen_dir "/Screens/Fungicide_screen"

library(stringr)

source("../utility_functions/command_pipeline.R")

# Parse optional arguments with defaults

screen.dir <- get_arg_value("--screen_dir", NA) # string, path to screen directory, should follow the DMP default architecture

# Print parsed arguments (for debugging or confirmation)

cat("Arguments parsed:\n")
cat("Input Directory: ", screen.dir, "\n")

Video.files <- list.files(file.path(screen.dir, "Videos/"), recursive = TRUE)

print(paste("Found:", length(Video.files), "Video files!"))

# Iterate over videos

file.list <- list()

for( i in str_split(Video.files, "/")){
  
  file.list[[i[2]]] <-  (i[2])
}

file.vec <- unlist(file.list)

plat.well.list <- list()
for(file in file.vec){
  split.file <- str_split(file, "--")
  plate <- split.file[[1]][1] 
  well <- split.file[[1]][2] 
  
  plat.well.list[[file]] <- c(Plate = plate, Well = well)
}

plat.well.dat <- do.call(rbind, plat.well.list) %>% as.data.frame()


plat.well.dat$Concentration <- 0
plat.well.dat$Temperature <- 25
plat.well.dat$Species <- "Drosophila melanogaster"
plat.well.dat$Strain <- NA"w1118"
plat.well.dat$QC <- NA
plat.well.dat$Pesticide_Id <- NA
plat.well.dat$EMBL.CBCF.Id <- NA

rownames(plat.well.dat) <- seq(from = 1, to = dim(plat.well.dat)[1])

write.csv(plat.well.dat, file.path(screen, "layout_metadata.csv"))


