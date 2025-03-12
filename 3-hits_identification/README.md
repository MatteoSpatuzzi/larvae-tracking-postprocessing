# Hits identification

These two R scripts process respectively the well_summary and larvae_summary files depending on the desired analysis. Unlike the scripts before this, they do not require thre DMP directory structure as theyir results may be saved elsewhere depending on the screen's requirements. The expected input data is  `*--well_summaries.csv` or `*--larvae_summaries.csv`.

Run with:

```
Ilastik_hit_detection_larvae.R --data.file </path/to/data/root/dir> --output_dir="." --correlation.threshold=0.7

```

`data` string, should be the output of the `compute_trajectory_features.R` script.
`output_dir` string, the path where the files with hit information should be saved.
`correlation.threshold` float between 0 (exclusive) and 1 (inclusive), the maximum correlation magnitutde allowed between features before discarding one.

The resulting files are:

* `*--(well/larvae)_summaries.csv` is saved again in its original location with updated columns for hits.
* `*_hits.csv` is saved in the given output directory and contains an abridged version of the input file, keeping only the covariates and the test results.
* `*replicates.csv` is a summary of _hits.csv that summarize the results for each condition (pesticide + concentration + temperature) to count the number of hits per condition. 
