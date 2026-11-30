"""Export primary host 5-prime ends and count spike ends with identical filters."""
import sys
from pathlib import Path
import pysam

bam, sizes, prefix, assay, output = sys.argv[1:]
host = dict(line.split()[:2] for line in Path(sizes).read_text().splitlines() if line.strip())
cap = assay == 'cap'
spike = human = 0
with pysam.AlignmentFile(bam) as reads, (Path(output)/'ends.bed').open('w') as bed:
    refs = dict(zip(reads.references, reads.lengths))
    if not prefix or not any(c.startswith(prefix) for c in refs) or any(
            refs.get(c) != int(n) or c.startswith(prefix) for c,n in host.items()):
        raise ValueError('Check host chromosome sizes and spike-in contig prefix')
    for r in reads:
        if r.flag & 0xB04 or r.mapping_quality < (40 if cap else 30):
            continue
        if cap and not (r.is_read2 and r.is_proper_pair):
            continue
        chrom = r.reference_name
        if chrom.startswith(prefix):
            spike += 1
        elif chrom in host:
            pos = r.reference_end - 1 if r.is_reverse else r.reference_start
            minus = r.is_reverse if cap else not r.is_reverse
            print(chrom,pos,pos+1,r.query_name,0,'-' if minus else '+',sep='\t',file=bed)
            human += 1
if not human or not spike:
    raise ValueError(f'No usable host or spike ends: host={human}, spike={spike}')
(Path(output)/'spike_reads.txt').write_text(f'{spike}\n')
