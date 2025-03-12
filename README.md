# Larvae-Tracking project

This repository contains code for post-processing the screen data described the [larvae-behavioural-screen Data Management Plan](https://git.embl.de/spatuzzi/larvae-behavioural-screen-dmp). It is complementary to the Preprocessing and Analysis steps in the [larvae-tracking-classification project](https://git.embl.de/grp-cba/larvae-tracking-classification) which runs the analysis on the primary data (.avi Video files).


## Overview

The overall workflow comprises several components:
1. [Compensation for the flickering larvae problem in the Ilastik classifier](1-connecting_tables)(Optional)
2. [Computing trajectory features](2-trajectory_features_extraction) from tracking tables for subsequent hit identification.
3. [Hit identification](3-hits_identification) whether by comparing averaged well behaviour or individual larvae behaviour.

The script [layout_metadata_compiler.R] is a special script to run to quickly generate a layout_metadata.csv file in case one was not already present. The generated file is mostly empty but contains one row for each video with plate and well name already annotated.

## Requirements

R and RStudio version > 4.4

## Running the code

See README file in each subdirectory.

## Data organisation

The scripts expect the data to be organised according to the [Data Management Plan](https://git.embl.de/spatuzzi/larvae-behavioural-screen-dmp).

Output of the preprocessing.nf and ilastik.nf workflows should be under a `Preprocessing` and `Analysis` directory respectively with one subdirectory for each plate eventually containing the following files:

### Preprocessing Data

1. output of preprocessing steps:  
    - `*--mov.tif`: movie of same length and shape as the input, but with inverted grayscale and with signal outside the well removed
    - `*--well.txt`: text file containing the well center coordinates and the well width
    - `*--max.tif`
    - `*--max_with_well.tif`
    - `*--raw.tif`
    - `*--sum.tif`
    - `*--well.tif`

  ### Preprocessing Data

 2. output of ilastik tracking:
    - `*--pc.h5`: pixel classification result in hdf5 - needed as an input for tracking.
  In order to load this file for examination with Fiji, use the [ilastik Fiji plugin](https://www.ilastik.org/documentation/fiji_export/plugin).
    - `*--pc.png`: "flattened" pixel classification result.
    - `*--tracking-table.csv`: Features computed by ilastik. Descriptions can be found [here](https://www.ilastik.org/documentation/tracking/tracking#sec_Plugin) and [here](https://www.ilastik.org/documentation/objects/objectfeatures#standard-object-features)
    - `*--tracking-oids.h5`: label image of tracking result - where pixel values match up to `labelimageId` in the table.
    - `*--tracking-flat.png`: "flattened" tracking result.
    - `*--tracking.gif`: Movie of tracking result as gif.

#### File naming scheme

Each well file should follow the scheme: Plate--Well--version--descriptor to be read correctly.

See more in the [Data Management Plan](https://git.embl.de/spatuzzi/larvae-behavioural-screen-dmp).

## Authors
 
Matteo Spatuzzi  
