# Connecting larvae in tracking table

This R script goes through all plates in the Analysis directory, reads each tracking table and runs the connecting algorithm on it (see `stitching_function.R`). This algorithm 'connects' lineages in the tracking table that are separate due to tracking errors by Ilastik, commonly noticeable as "flickering" larvae in the tracking animated .tif file.

Run with:

```
Rscript connect_script.R --screen_dir </path/to/data/root/dir> --start_thresh=10 --frame_dist=2 --dist=50 --discard_thr=25
```
`screen_dir` is the directory of the screen.
`start_thresh` tells the script at which frame to estimate the real number of larvae. This is necessary because at frame 1, they are usually piled up in the center of the plate and need a few seconds to disentagle. 
`frame_dist` tells the script after how many frames at most to look for a connection. 
`dist` tells the script at which maximum distance to look for a connection as the euclidean distance in pixels.
`discard_thr`tells the script after the conecting step is done, what the lowest number of frames is for a lineage to not be discarded.

The script returns  modified tracking tables in the same directories as the original ones with the updated suffix `*-tracking-table-connected.csv`.
