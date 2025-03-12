get_arg_value <- function(arg_name, default_value) {
  args <- commandArgs(trailingOnly = TRUE)
  idx <- which(args == arg_name)
  if (length(idx) == 0) {
    if(!is.na(default_value)){
      return(default_value)
    }else{
      stop(paste("Error: argument", arg_name, "is required!"))
    }
  } else {
    return(args[idx + 1])
  }
}