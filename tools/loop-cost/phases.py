"""Attribute first source request latency without assuming WebGL or audio completion."""
from pathlib import Path
import sys
from compare import read


def summarize(folder):
    reference = read(folder / 'stock1.log')
    print('run track before-register register get-buffer remaining total restart (ms)')
    for run in ('stock1', 'reuse1', 'direct1', 'direct2', 'reuse2', 'stock2'):
        for ref, row in zip(reference, read(folder / (run + '.log'))):
            for key in ('duration', 'expected', 'rate', 'edge', 'zeroEdge'):
                if row[key] != ref[key]:
                    raise ValueError(f'{run} {key} changed')
            if row['sameBuffer'] != (not run.startswith('stock')):
                raise ValueError(f'{run} unexpected ownership')
            reg, buf = row['phases']
            total = row['requestToStartMs']
            if (reg[0], buf[0]) != ('register', 'buffer') or not (
                    0 <= reg[1] <= reg[1]+reg[2] <= buf[1]+.001 and
                    buf[1] <= buf[1]+buf[2] <= total+.001):
                raise ValueError(f'{run} invalid boundaries')
            other = total-reg[1]-reg[2]-buf[2]
            print(run, row['name'], *(round(x, 1) for x in
                  (reg[1], reg[2], buf[2], other, total, row['starts'][1][1])))


if __name__ == '__main__':
    summarize(Path(sys.argv[1]))
