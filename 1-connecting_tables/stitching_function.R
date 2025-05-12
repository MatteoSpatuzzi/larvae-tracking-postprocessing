#' Stitch Tracking Table
#'
#' Performes "stitching" on a tracking table from an Ilastik tracker. The function attempts to connect lineages
#' with different IDs but belonging to the same larva, adding a new column \code{"parent_lineage"} to indicate the 
#' stitched lineage group.
#'
#' @param x A \code{data.frame} representing a tracking table produced as the output of an Ilastik tracker.
#' @param start_thresh An \code{integer} specifying the threshold for the end of the "pileup". Lineages that flicker during 
#'   the pileup phase will be removed.
#' @param dist A \code{numeric} value representing the Euclidean distance for the search radius to connect lineages.
#' @param frame_dist An \code{integer} defining the tolerated distance in frames for stitching lineages.
#' @param discard_thr An \code{integer} specifying the number of frames under which an entire set of stitched lineages 
#'   will be discarded.
#'
#' @return A \code{data.frame} identical to the input, but with a new column \code{"parent_lineage"}. This column clusters
#'   all stitched lineages together under the \code{lineageId} of the earliest link in the chain.
#'
#' @examples
#' # Example usage:
#' tracking_table <- read.csv("tracking_table.csv")
#' result <- stitch_tracking_table(tracking_table, start_thresh = 10, dist = 5.0, frame_dist = 3, discard_thr = 2)
#' 
#' @importFrom dplyr %>%, mutate, filter, group_by, summarise
#'
#' @export
library(dplyr)

stitch_tracking_table <- function(x, start_thresh = 10, frame_dist = 2, dist = 50, discard_thr = 25){
  
  # Summarize the tracking table
  # extract time and location of each lineages first and last appearances
  if (any(x$lineageId == -1)){
    x <- x[-which(x$lineageId == -1),]
  }
  summary_dat <-  x %>% group_by(lineageId) %>%
    summarize(
      first_frame = min(frame),
      last_frame = max(frame),
      total_frames = max(frame)-min(frame) + 1,
      x_first = Center_of_the_object_0[frame == first_frame], 
      y_first = Center_of_the_object_1[frame == first_frame],
      x_last = Center_of_the_object_0[frame == last_frame],
      y_last = Center_of_the_object_1[frame == last_frame],
      .groups = "drop"  # Ungroup after summarizing
    )
  
  
  summary_dat <- as.data.frame(summary_dat) # tibble to df
  t_max = max(summary_dat$last_frame) # extract length of video in frames
  
  summary_dat <- summary_dat %>% filter(., last_frame > start_thresh) # remove lineages that flicker during pileup, unlikely to stitch correctly 
  rownames(summary_dat) <- summary_dat$lineageId 
  summary_dat$complete <- 0
  summary_dat$next_lineage <- NA # column to track lineage stitching pattern
  summary_dat$parent_lineage <- NA # column to identify the original lineageID
  summary_dat <- summary_dat %>% mutate(., complete = ifelse(total_frames >= t_max-start_thresh, 1, 0), # find lineages that already cover the entire video (minus pileup time)
                                        parent_lineage = ifelse(complete == 1, lineageId, NA)) # already set father lienage column for complete lineages
  
  incomplete_lineages <- summary_dat$lineageId[which(summary_dat$complete != 1)] 
  
  for (parent_lineage in  incomplete_lineages){
    lineage <- parent_lineage
    lineage_chain <- c(lineage) # variable value, will change as we iterate through the dataframe
    lin_row <- summary_dat[as.character(lineage),] # extract lineage info
    
    if(lin_row$complete == 1){
      next #skip if it's a downstream lineage that has been assigned already
    }
    
    done <- FALSE
    
    while(done == FALSE){
      
      lin_row <- summary_dat[as.character(lineage),] # extract lineage info
      successor_candidates <- summary_dat %>% filter(., first_frame > lin_row$last_frame, 
                                                     first_frame < lin_row$last_frame + frame_dist, # set frame window
                                                     sqrt((y_first - lin_row$y_last)**2 + (x_first - lin_row$x_last)**2) < dist, # distance filter
                                                     complete == 0)  
      if(dim(successor_candidates)[1] > 0){
        
        # Go through candidates
        
        earliest <- min(successor_candidates$first_frame) # proritise closeness in time
        earliest_candidates <- successor_candidates %>% filter(., first_frame == earliest)
        
        earliest_candidates <- earliest_candidates %>% mutate(., distance = sqrt((y_first - lin_row$y_last)**2 + (x_first - lin_row$x_last)**2))
        nearest <- min(earliest_candidates$distance)
        nearest <- earliest_candidates[which(earliest_candidates$distance == nearest),]$lineageId[1] # select nearest
        lineage_chain <- append(lineage_chain, nearest) # elongate lineage chain
        lineage <- nearest # assign next link to "lineage" to repeat search algorithm
        
      }else{
        for (i in 1:length(lineage_chain)){
          summary_dat[as.character(lineage_chain[i]),]$complete <- 1 # mark as complete
          summary_dat[as.character(lineage_chain[i]),]$next_lineage <- lineage_chain[i+1] # reconstruct lineage stitching pattern
          summary_dat[as.character(lineage_chain[i]),]$parent_lineage <- parent_lineage # assign overall affiliation
        }
        done <- TRUE # end iteration
      }
    }
  }
  
  summary_dat <- summary_dat %>%
    group_by(parent_lineage) %>% # Group by parent_lineage
    mutate(total_frames_by_father = sum(total_frames, na.rm = TRUE)) %>% # Compute the sum
    ungroup() %>% as.data.frame()

  summary_dat <- summary_dat %>% filter(., total_frames_by_father > discard_thr)
  summary_dat_merge <- summary_dat[,c("lineageId", "parent_lineage")] # extract only info we want to carry on
  
  tracking_table_filtered <- x %>% filter(., lineageId %in% summary_dat_merge$lineageId)
  tracking_table_merged <- merge.data.frame(tracking_table_filtered, summary_dat_merge, by.x = "lineageId", by.y = "lineageId") # merge with table
  tracking_table_merged <- tracking_table_merged %>% dplyr::select(., starts_with("frame"), contains("lineage"), everything())  %>% arrange(., frame)
  
  cat("Old lineage count: ")
  cat(length(unique(tracking_table_merged$lineageId)))
  cat("\n")
  cat("New lineage count: ")
  cat(length(unique(tracking_table_merged$parent_lineage)))
  cat("\n")
  cat("Saved in new column: 'parent_lineage'")
  
  return(tracking_table_merged)

}

