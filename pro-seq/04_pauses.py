"""Usage: python 04_pauses.py candidates.bed controls.tsv treated_tracks_dir > pauses.tsv"""
import csv
import sys
from contextlib import ExitStack
from pathlib import Path
import numpy as np
import pyBigWig

def profile(bw, chrom, anchor, direction, lo, hi):
    start, end = sorted((anchor+direction*lo, anchor+direction*hi))
    if start<0 or end>=bw.chroms(chrom):
        raise ValueError(f'Window crosses contig boundary: {chrom}:{anchor}')
    v = np.nan_to_num(bw.values(chrom,start,end+1,numpy=True),nan=0.)
    if np.any(v<0):
        raise ValueError('Expect nonnegative strand-specific RPM')
    return v if direction==1 else v[::-1]

bed, controls, treated = sys.argv[1:]
dirs = Path(controls).read_text().splitlines()
if not dirs or any(not d.strip() for d in dirs):
    raise ValueError('List one control track directory per line')
with ExitStack() as stack:
    def tracks(directory):
        return {s:stack.enter_context(pyBigWig.open(str(Path(directory)/f'{side}.bw')))
                for s,side in [('+','plus'),('-','minus')]}
    ctrl = [tracks(d) for d in dirs]
    aux = tracks(treated)
    out = csv.writer(sys.stdout,delimiter='\t',lineterminator='\n')
    out.writerow(['chrom','name','strand','first','second','distance'])
    for line in stack.enter_context(open(bed)):
        if not line.strip() or line.startswith('#'):
            continue
        chrom,start,end,name,_,strand = line.split()[:6]
        if int(end)!=int(start)+1 or strand not in ('+','-'):
            raise ValueError(f'Expected stranded 1-bp TSS: {name}')
        d = 1 if strand=='+' else -1
        v = np.mean([profile(b[strand],chrom,int(start),d,-100,300) for b in ctrl],axis=0)
        if v.sum()<2 or v.max()<=0.2:
            continue
        first = int(start)+d*(int(v.argmax())-100)
        w = profile(aux[strand],chrom,first,d,10,500)
        delta = int(w.argmax())+10
        out.writerow([chrom,name,strand,first,first+d*delta if w.max()>0 else 'NA',
                      delta if w.max()>0 else 'NA'])
