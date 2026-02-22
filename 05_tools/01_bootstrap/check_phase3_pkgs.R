pkgs <- c("unmarked","AICcmodavg","MuMIn","broom","corrplot","furrr")
installed <- installed.packages()[,"Package"]
status <- data.frame(package=pkgs, installed=pkgs %in% installed, stringsAsFactors=FALSE)
print(status, row.names=FALSE)
