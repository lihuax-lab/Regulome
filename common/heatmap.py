"""Draw a reference-point heatmap from one BED6 and display-ready bigWigs."""
import argparse
import gzip
import json
import os
from pathlib import Path
import subprocess
import tempfile

import pyBigWig


def load(config):
    config = config.resolve()
    settings = json.loads(config.read_text())
    tracks = {}
    for label, value in settings['tracks'].items():
        paths = [value, value] if isinstance(value, str) else value
        if len(paths) != 2:
            raise ValueError(f'{label}: provide one path or [plus, minus]')
        tracks[label] = [config.parent / p for p in paths]
    if not tracks:
        raise ValueError('At least one track is required')
    return settings, tracks


def bed_rows(path):
    rows = []
    names = set()
    with path.open() as stream:
        for line in stream:
            if not line.strip() or line.startswith('#'):
                continue
            fields = line.rstrip('\n').split('\t')
            if len(fields) < 6:
                raise ValueError(f'Expected BED6: {line.strip()}')
            chrom, start, end, name, _, strand = fields[:6]
            if int(start) < 0 or int(end) <= int(start) or strand not in ('+', '-') or name in names:
                raise ValueError(f'Invalid interval, strand or duplicate name: {name}')
            names.add(name)
            rows.append(fields[:6])
    if not rows:
        raise ValueError(f'Empty BED: {path}')
    return rows


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('config', type=Path)
    args = parser.parse_args()
    settings, tracks = load(args.config)
    base = args.config.resolve().parent
    rows = bed_rows(base / settings['regions'])
    if any(int(r[2]) != int(r[1])+1 for r in rows):
        raise ValueError('Use 1-bp strand-specific anchors')
    sizes = {}
    for i, strand in enumerate(('+','-')):
        needed = [r for r in rows if r[5] == strand]
        for paths in tracks.values():
            with pyBigWig.open(str(paths[i])) as bw:
                chroms = bw.chroms()
                for chrom, _, end, *_ in needed:
                    if chrom not in chroms or int(end) > chroms[chrom]:
                        raise ValueError(f'{paths[i]}: missing chromosome or anchor outside {chrom}')
                    if sizes.setdefault(chrom, chroms[chrom]) != chroms[chrom]:
                        raise ValueError(f'Incompatible chromosome lengths: {chrom}')
    upstream, downstream, bin_size = settings.get('window', [500,500,10])
    if min(upstream,downstream,bin_size)<=0 or upstream%bin_size or downstream%bin_size:
        raise ValueError('Use positive window lengths divisible by bin size')
    out = base / settings['out']
    out.mkdir(parents=True, exist_ok=True)
    def run(*args):
        subprocess.run(list(map(str,args)), check=True)
    with tempfile.TemporaryDirectory(dir=out) as temp:
        tmp = Path(temp)
        order = tmp/'order.bed'
        order.write_text(''.join('\t'.join(r)+'\n' for r in rows)+'#sites\n')
        halves = []
        for i,strand in enumerate(('+','-')):
            selected = [r for r in rows if r[5]==strand]
            if not selected:
                continue
            bed = tmp/f'{i}.bed'
            bed.write_text(''.join('\t'.join(r)+'\n' for r in selected)+'#sites\n')
            matrix = tmp/f'{i}.gz'
            run('computeMatrix','reference-point','--referencePoint','TSS','-R',bed,'-S',
                *(p[i] for p in tracks.values()),'--samplesLabel',*tracks,
                '-b',upstream,'-a',downstream,'-bs',bin_size,'--missingDataAsZero',
                '--sortRegions','keep','-p',os.getenv('THREADS','4'),'-o',matrix)
            halves.append(matrix)
        joined = halves[0]
        if len(halves)==2:
            joined = tmp/'joined.gz'
            run('computeMatrixOperations','rbind','-m',*halves,'-o',joined)
        matrix = tmp/'matrix.gz'
        run('computeMatrixOperations','sort','-m',joined,'-R',order,'-o',matrix)
        with gzip.open(matrix,'rt') as stream:
            next(stream)
            if [line.split('\t',4)[3] for line in stream] != [r[3] for r in rows]:
                raise ValueError('Matrix rows differ from supplied BED order')
        limits = settings.get('limits')
        scale = [] if limits is None else ['--zMin',limits[0],'--zMax',limits[1]]
        figure = tmp/'heatmap.pdf'
        run('plotHeatmap','-m',matrix,'-out',figure,'--sortRegions','keep','--refPointLabel','Anchor',
            '--colorMap',settings.get('colormap','Purples'),'--whatToShow','heatmap and colorbar',*scale)
        matrix.replace(out/'matrix.gz')
        figure.replace(out/'heatmap.pdf')


if __name__ == '__main__':
    main()
