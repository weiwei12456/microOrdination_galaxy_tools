#!/usr/bin/env Rscript

# microOrdination Galaxy Tool - Main Script
# Performs dimensionality reduction analysis on microbiome data
# This tool focuses on computing ordination coordinates
# Use the separate visualization tool to create plots

# Load required libraries
suppressPackageStartupMessages({
  library(vegan)
  library(ape)
  library(MASS)
  library(optparse)
})

# Load optional libraries with error handling
load_optional <- function(pkg) {
  tryCatch(
    suppressPackageStartupMessages(library(pkg, character.only = TRUE)),
    error = function(e) NULL
  )
}

load_optional("umap")
load_optional("Rtsne")
load_optional("fastICA")
load_optional("kernlab")
load_optional("caret")

# Parse command line arguments
option_list <- list(
  make_option(c("--input_type"), type="character", default="tabular", help="Input type: tabular or phyloseq"),
  make_option(c("--phyloseq_rds"), type="character", default=NULL, help="Phyloseq RDS file (when input_type=phyloseq)"),
  make_option(c("--input"), type="character", default=NULL, help="Input OTU/ASV table"),
  make_option(c("--metadata"), type="character", default=NULL, help="Sample metadata file"),
  make_option(c("--method"), type="character", default="pcoa", help="Ordination method"),
  make_option(c("--distance"), type="character", default="bray", help="Distance metric"),
  make_option(c("--transform"), type="character", default="relabund", help="Data transformation"),
  make_option(c("--dims"), type="integer", default=2, help="Number of dimensions"),
  make_option(c("--output_coords"), type="character", help="Output coordinates file"),
  make_option(c("--output_report"), type="character", help="Output report file")
)

opt <- parse_args(OptionParser(option_list=option_list))

# Function: Data transformation
transform_data <- function(data, method = "none") {
  if (method == "log") {
    return(log(data + 1))
  } else if (method == "sqrt") {
    return(sqrt(data))
  } else if (method == "relabund") {
    return(data / rowSums(data))
  } else if (method == "clr") {
    gm <- exp(rowMeans(log(data + 1)))
    return(log((data + 1) / gm))
  } else if (method == "hellinger") {
    return(sqrt(data / rowSums(data)))
  } else if (method == "pa") {
    return((data > 0) * 1)
  }
  return(data)
}

# Function: Run ordination
run_ordination <- function(data, method, distance = "bray", dims = 2) {
  result <- list(method = method, dims = dims)
  
  # 修复核心：针对需要分类信息的算法（LDA, PLS-DA），强制转换第一列为 Factor
  group_info <- as.factor(metadata[,1])

  if (method == "pca") {
    pca <- prcomp(data, scale. = FALSE)
    result$scores <- as.data.frame(pca$x[, 1:min(dims, ncol(pca$x))])
    result$variance <- (pca$sdev^2 / sum(pca$sdev^2)) * 100
    
  } else if (method == "pcoa") {
    dist_mat <- vegdist(data, method = distance)
    pcoa <- pcoa(dist_mat)
    result$scores <- as.data.frame(pcoa$vectors[, 1:min(dims, ncol(pcoa$vectors))])
    colnames(result$scores) <- paste0("Axis", 1:ncol(result$scores))
    result$variance <- pcoa$values$Relative_eig * 100
    
  } else if (method == "nmds") {
    nmds <- metaMDS(data, distance = distance, k = dims, autotransform = FALSE, trace = 0)
    result$scores <- as.data.frame(scores(nmds, display = "sites"))
    result$stress <- nmds$stress
    
  } else if (method == "ca") {
    ca_res <- cca(data)
    result$scores <- as.data.frame(scores(ca_res, display = "sites", choices = 1:dims))
    result$variance <- (ca_res$CA$eig / ca_res$tot.chi) * 100
    
  } else if (method == "dca") {
    dca <- decorana(data)
    result$scores <- as.data.frame(scores(dca, display = "sites", choices = 1:dims))
    result$variance <- (dca$evals / sum(dca$evals)) * 100
    
  } else if (method == "mds") {
    dist_mat <- if(distance == "euclidean") dist(data) else vegdist(data, method = distance)
    mds <- cmdscale(dist_mat, k = dims, eig = TRUE)
    result$scores <- as.data.frame(mds$points)
    colnames(result$scores) <- paste0("MDS", 1:ncol(result$scores))
    result$variance <- (mds$eig / sum(abs(mds$eig))) * 100
    
  } else if (method == "lda") {
    # LDA requires group information from first column of metadata
    lda_res <- lda(data, grouping = metadata[,1])
    result$scores <- as.data.frame(predict(lda_res)$x[, 1:min(dims, ncol(predict(lda_res)$x))])
    
  } else if (method == "umap") {
    if (!requireNamespace("umap", quietly = TRUE)) {
      stop("UMAP requires 'umap' package. Install with: install.packages('umap')")
    }
    umap_res <- umap::umap(data, n_components = dims)
    result$scores <- as.data.frame(umap_res$layout)
    colnames(result$scores) <- paste0("UMAP", 1:ncol(result$scores))
    
  } else if (method == "tsne") {
    if (!requireNamespace("Rtsne", quietly = TRUE)) {
      stop("t-SNE requires 'Rtsne' package. Install with: install.packages('Rtsne')")
    }
    tsne_res <- Rtsne::Rtsne(data, dims = dims, perplexity = min(30, floor((nrow(data)-1)/3)))
    result$scores <- as.data.frame(tsne_res$Y)
    colnames(result$scores) <- paste0("tSNE", 1:ncol(result$scores))
    
  } else if (method == "ica") {
    if (!requireNamespace("fastICA", quietly = TRUE)) {
      stop("ICA requires 'fastICA' package. Install with: install.packages('fastICA')")
    }
    ica_res <- fastICA::fastICA(data, n.comp = dims)
    result$scores <- as.data.frame(ica_res$S)
    colnames(result$scores) <- paste0("IC", 1:ncol(result$scores))
    
  } else if (method == "kpca") {
    if (!requireNamespace("kernlab", quietly = TRUE)) {
      stop("kPCA requires 'kernlab' package. Install with: install.packages('kernlab')")
    }
    kpca_res <- kernlab::kpca(~., data = as.data.frame(data), features = dims)
    result$scores <- as.data.frame(kernlab::pcv(kpca_res))
    colnames(result$scores) <- paste0("kPC", 1:ncol(result$scores))
    
  } else if (method == "plsda") {
    if (!requireNamespace("caret", quietly = TRUE)) {
      stop("PLS-DA requires 'caret' package. Install with: install.packages('caret')")
    }
    # PLS-DA requires group information
    plsda_res <- caret::plsda(data, metadata[,1], ncomp = dims)
    result$scores <- as.data.frame(plsda_res$scores)
    colnames(result$scores) <- paste0("PLS", 1:ncol(result$scores))
  }
  
  rownames(result$scores) <- rownames(data)
  return(result)
}

# Main execution
cat("Reading input files...\n")

if (!is.null(opt$input_type) && opt$input_type == "phyloseq") {
  suppressPackageStartupMessages(library(phyloseq))
  cat("Loading Phyloseq object...\n")
  physeq <- readRDS(opt$phyloseq_rds)
  # Extract OTU table (rows=samples, cols=features)
  otu_data <- as.data.frame(otu_table(physeq))
  if (taxa_are_rows(physeq)) otu_data <- as.data.frame(t(otu_data))
  # Extract metadata
  metadata <- as.data.frame(sample_data(physeq))
  cat(sprintf("Phyloseq loaded: %d samples, %d taxa\n", nsamples(physeq), ntaxa(physeq)))
} else {
  # Read OTU table
  otu_data <- read.table(opt$input, header = TRUE, row.names = 1, sep = "\t", check.names = FALSE)
  # Read metadata
  metadata <- read.table(opt$metadata, header = TRUE, row.names = 1, sep = "\t", check.names = FALSE)
}

cat(sprintf("OTU table: %d samples x %d features\n", nrow(otu_data), ncol(otu_data)))

# Transform data
cat(sprintf("Applying %s transformation...\n", opt$transform))
otu_transformed <- transform_data(as.matrix(otu_data), opt$transform)

# Run ordination
cat(sprintf("Running %s ordination...\n", toupper(opt$method)))
result <- run_ordination(otu_transformed, opt$method, opt$distance, opt$dims)

# Save coordinates
cat("Saving coordinates...\n")
write.table(result$scores, opt$output_coords, sep = "\t", quote = FALSE, row.names = TRUE)
cat(sprintf("Coordinates saved to: %s\n", opt$output_coords))

# Create report
cat("Creating report...\n")
report <- c(
  "========================================",
  "microOrdination Analysis Report",
  "========================================",
  "",
  sprintf("Method: %s", toupper(opt$method)),
  sprintf("Samples: %d", nrow(otu_data)),
  sprintf("Features: %d", ncol(otu_data)),
  sprintf("Transformation: %s", opt$transform),
  sprintf("Dimensions: %d", opt$dims)
)

if (opt$method %in% c("pcoa", "nmds", "mds", "dbrda")) {
  report <- c(report, sprintf("Distance: %s", opt$distance))
}

if (!is.null(result$variance)) {
  report <- c(report, "", "Variance Explained:")
  for (i in 1:min(opt$dims, length(result$variance))) {
    report <- c(report, sprintf("  Axis %d: %.2f%%", i, result$variance[i]))
  }
}

if (!is.null(result$stress)) {
  report <- c(report, "", sprintf("Stress: %.4f", result$stress))
}

report <- c(report, "", 
            "Analysis completed successfully!", 
            "",
            "Next step:",
            "Use the 'Microbiome Ordination Visualization' tool to create",
            "customized plots from these coordinates.",
            "")

writeLines(report, opt$output_report)
cat(sprintf("Report saved to: %s\n", opt$output_report))

cat("\nAnalysis complete!\n")
cat("\nNote: Use the separate visualization tool to create plots from the coordinates.\n")
