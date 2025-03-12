# Computing features from larvae trajectories

This R script goes through all plates in the Analysis directory, reads the tracking table files for each well, compute features from each larva's trajectory, summarizes the data by larvae and by well and adds columns to track the video and tracking files associated with each row. 

Run with:

```
Rscript compute_trajectory_features.R --screen_dir </path/to/data/root/dir> --lethality_data=FALSE --connected=FALSE
```
`lethality_data` tells the script whether values for count_start and count_end have been provided.
`connected` tells the script whether to use "connected" tracking tables.

The data root directory is the directory for the screen of interest, and should follow the architecture in the DMP for this project. 
The output is two tab-delimited files `../data/data--W-X-Y--well_summaries.csv` and `../data/data--W-X-Y--larvae_summaries.csv` where W, X and Y are the version numbers of the preceding steps.