"""Compare three conditions on user-defined gene-body intervals (sense signal)."""
import argparse
import csv
from contextlib import ExitStack
from pathlib import Path

import numpy as np
import pyBigWig
from scipy.stats import mannwhitneyu
import sys
sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "common"))
from heatmap import bed_rows, load


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('config', type=Path)
    parser.add_argument('bodies', type=Path, help='One gene-body interval per BED6 row')
    args = parser.parse_args()
    settings, tracks = load(args.config)
    if len(tracks)!=3:
        parser.error('Provide three conditions in order: baseline, stimulus, stimulus + perturbation')
    out = args.config.resolve().parent / settings['out']
    out.mkdir(parents=True, exist_ok=True)
    rows = bed_rows(args.bodies)
    values = []
    with ExitStack() as stack:
        handles = {p:stack.enter_context(pyBigWig.open(str(p))) for pair in tracks.values() for p in set(pair)}
        sizes = {p:b.chroms() for p,b in handles.items()}
        for chrom,left,right,name,_,strand in rows:
            start,end = int(left),int(right)
            paths = [pair[int(strand=='-')] for pair in tracks.values()]
            lengths = {sizes[p].get(chrom) for p in paths}
            if None in lengths or len(lengths)!=1 or end>next(iter(lengths)):
                raise ValueError(f'{name}: inconsistent chromosome or out-of-bounds interval')
            gene = []
            for p in paths:
                intervals = handles[p].intervals(chrom,start,end) or []
                signal = 0.
                for a,b,v in intervals:
                    if not np.isfinite(v) or v<0:
                        raise ValueError(f'{p}: expected nonnegative linear signal')
                    signal += (min(b,end)-max(a,start))*v
                gene.append(1000*signal/(end-start))
            values.append(gene)
    a = np.asarray(values)
    baseline,stimulus,_ = a.T
    groups = np.full(len(a),'unchanged',dtype='U9')
    groups[(stimulus>0)&(stimulus>=1.5*baseline)] = 'up'
    groups[(baseline>0)&(stimulus<=baseline/1.5)] = 'down'
    with (out/'body.tsv').open('w') as stream:
        w = csv.writer(stream, delimiter='\t')
        w.writerow(['name','group',*tracks])
        w.writerows([r[3],g,*v] for r,g,v in zip(rows,groups,a))
    with (out/'statistics.tsv').open('w') as stream:
        w = csv.writer(stream, delimiter='\t')
        w.writerow(['group','n',*['median_'+s for s in tracks],'p_stimulus_vs_perturbed'])
        for group in ('up','down'):
            subset = a[groups==group]
            if len(subset):
                p = mannwhitneyu(subset[:,1],subset[:,2],alternative='two-sided',method='asymptotic').pvalue
                w.writerow([group,len(subset),*np.median(subset,axis=0),p])
            else:
                w.writerow([group,0,'NA','NA','NA','NA'])


if __name__=='__main__':
    main()
