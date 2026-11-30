# Two-condition gene/TSS analysis with spike-in size factors.
suppressPackageStartupMessages(library(DESeq2))
args <- commandArgs(trailingOnly=TRUE)
stopifnot(length(args)==5)
x <- as.matrix(read.delim(args[1],row.names=1,check.names=FALSE))
m <- read.delim(args[2],row.names=1)
stopifnot(!anyDuplicated(colnames(x)), setequal(colnames(x),rownames(m)),
          all(is.finite(x)), all(x>=0), all(x==round(x)), args[3]!=args[4])
m <- m[colnames(x),,drop=FALSE]
m$condition <- factor(m$condition,levels=args[3:4])
stopifnot(!anyNA(m$condition), all(table(m$condition)>=2),
          all(is.finite(m$depth)), all(m$depth>0))
dds <- DESeqDataSetFromMatrix(x,m,design=~condition)
sizeFactors(dds) <- m$depth / exp(mean(log(m$depth)))
fit <- DESeq(dds)
r <- as.data.frame(results(fit,contrast=c("condition",args[4],args[3]),alpha=0.05))
r$group <- ifelse(is.na(r$padj),"untested","unchanged")
sig <- !is.na(r$padj) & r$padj<0.05
r$group[sig & r$log2FoldChange>0] <- "up"
r$group[sig & r$log2FoldChange<0] <- "down"
write.table(data.frame(id=rownames(r),r),args[5],sep="\t",quote=FALSE,row.names=FALSE)
