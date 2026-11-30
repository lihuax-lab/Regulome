"""Build a host count matrix and measure spike-in depth from assigned fragments."""
import csv
import sys
from pathlib import Path

manifest, prefix, output = sys.argv[1:]
if not prefix:
    raise ValueError('SPIKE_GENE_PREFIX must identify the spike-in gene IDs')
with open(manifest) as f:
    samples = list(csv.DictReader(f, delimiter='\t'))
columns = []
names = []
with (Path(output)/'samples.tsv').open('w') as f:
    meta = csv.writer(f,delimiter='\t')
    meta.writerow(['sample','condition','depth'])
    for sample in samples:
        with (Path(sample['out'])/'03_counts/counts.tsv').open() as stream:
            rows = csv.reader((line for line in stream if not line.startswith('#')),delimiter='\t')
            header = next(rows)
            if header[:6] != ['Geneid','Chr','Start','End','Strand','Length'] or len(header)!=7:
                raise ValueError('Expected single-sample featureCounts output')
            counts = {}
            spike = 0
            for gene,*rest in rows:
                count = int(rest[-1])
                if gene.startswith(prefix):
                    spike += count
                else:
                    counts[gene] = count
            if not counts or spike<=0:
                raise ValueError('No host genes or spike-in fragments; check combined GTF')
            if columns and counts.keys()!=columns[0].keys():
                raise ValueError('Gene sets differ between samples')
            columns.append(counts)
            names.append(sample['sample'])
            meta.writerow([sample['sample'],sample['condition'],spike])
with (Path(output)/'counts.tsv').open('w') as f:
    writer = csv.writer(f,delimiter='\t')
    writer.writerow(['id',*names])
    for gene in columns[0]:
        writer.writerow([gene,*[column[gene] for column in columns]])
