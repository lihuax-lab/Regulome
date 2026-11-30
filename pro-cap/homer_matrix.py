"""Validate HOMER's library columns before exporting raw integer counts."""
import csv
import sys
from pathlib import Path

directory = Path(sys.argv[1])
with (directory/'samples.tsv').open() as f:
    samples = [r['sample'] for r in csv.DictReader(f,delimiter='\t')]
with (directory/'raw.tsv').open() as f, (directory/'counts.tsv').open('w') as out:
    reader = csv.reader(f,delimiter='\t')
    columns = next(reader)[-len(samples):]
    if not all(tag in name for tag,name in zip(sys.argv[2:],columns)):
        raise ValueError('Unexpected HOMER count column order')
    writer = csv.writer(out,delimiter='\t')
    writer.writerow(['id',*samples])
    for row in reader:
        counts = list(map(float,row[-len(samples):]))
        if not all(x>=0 and x.is_integer() for x in counts):
            raise ValueError(f'Invalid raw count at {row[0]}')
        writer.writerow([row[0],*map(int,counts)])
