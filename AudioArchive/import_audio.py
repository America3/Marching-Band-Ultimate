#!/usr/bin/env python3
"""Search the full recording index, export originals or build the offline iOS set."""
import argparse
import csv
import gzip
import hashlib
import json
import subprocess
import tempfile
import zipfile
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

HERE = Path(__file__).resolve().parent
TARGET = HERE.parent / 'Sources' / 'CollegeAudio'


def index():
    with gzip.open(HERE / 'CFB27_Search.csv.gz', 'rt', encoding='utf-8-sig', newline='') as stream:
        yield from csv.DictReader(stream)


def archive(directory, name):
    path = directory / name
    if path.is_file():
        return path
    return directory / name.replace('.zip', '(1).zip')


def verify(directory):
    for name, record in json.loads((HERE / 'archives.json').read_text()).items():
        digest = hashlib.sha256()
        with archive(directory, name).open('rb') as stream:
            for block in iter(lambda: stream.read(1024 * 1024), b''):
                digest.update(block)
        if digest.hexdigest() != record['sha256']:
            raise ValueError('Unexpected archive contents for ' + name)
        print(name, record['clips'], 'OK')


def encode(row, data, kind, output):
    active = [int(value) - 1 for value in row['active_channels'].split(';')]
    if active == list(range(6)):
        pan = 'stereo|c0=0.34*c0+0.33*c2+0.33*c4|c1=0.34*c1+0.33*c3+0.33*c5'
    elif len(active) == 4:
        pan = 'stereo|c0=0.5*c0+0.5*c2|c1=0.5*c1+0.5*c3'
    elif active == [0, 1, 2]:
        # Analyst exchanges have three isolated microphones.
        pan = 'mono|c0=0.75*c0+0.75*c1+0.75*c2'
    elif len(active) == 2:
        pan = 'stereo|c0=c%d|c1=c%d' % tuple(active)
    elif len(active) == 1:
        pan = 'mono|c0=c%d' % active[0]
    else:
        raise ValueError('Review channels for ' + row['clip_id'])
    filters = ['pan=' + pan]
    if row['event'] == 'Crowd bed':
        filters += ['volume=11dB']
    if kind in ('band', 'chant', 'bridge', 'pads', 'cheer'):
        limit = {'band': 6, 'chant': 7, 'bridge': 8, 'pads': 2.3, 'cheer': 4}[kind]
        length = min(limit, float(row['clip_seconds']))
        filters += [f'atrim=duration={length}', f'afade=t=out:st={length-1.2}:d=1.2']
    if kind in ('fx', 'booth', 'pa', 'name', 'field', 'extra', 'spot'):
        filters += ['silenceremove=start_periods=1:start_duration=0.003:start_threshold=-55dB:start_silence=0.02']
    bitrate = '112k' if kind == 'music' else ('96k' if 'stereo' in pan else '64k')
    if kind in ('booth', 'pa', 'name', 'field', 'extra', 'spot'):
        # Keep dialogue mono and avoid storing a 48 kHz silent channel pair.
        filters.append('aresample=24000')
        bitrate = '40k' if kind == 'booth' else '36k'
    elif kind in ('chant', 'cheer', 'bridge', 'weather'):
        filters.append('aresample=32000')
        bitrate = '72k'
    subprocess.run(['ffmpeg','-nostdin','-v','error','-threads','1','-filter_threads','1',
                    '-i','pipe:0','-af',','.join(filters),'-map_metadata','-1',
                    '-c:a','aac','-b:a',bitrate,'-fflags','+bitexact','-flags:a','+bitexact',
                    '-y',str(output)], input=data, check=True)
    if output.stat().st_size < 800:
        raise ValueError('Empty sample ' + row['clip_id'])


def build(directory, output, cache):
    groups = json.loads((HERE / 'selection.json').read_text())
    kinds = {}
    roles = {'extra':'extra', 'spot':'spot', 'title':'music', 'menu':'music', 'band':'band', 'call':'booth',
             'pa':'pa', 'name':'name', 'ref':'field', 'field':'field', 'chant':'chant',
             'intro':'bridge', 'interval':'bridge', 'halfTime':'bridge', 'pads':'pads',
             'roar':'cheer', 'wind':'weather', 'rain':'weather'}
    for group, ids in groups.items():
        # Keep the original banks byte-stable when adding situational dialogue.
        kind = 'extra' if group == 'call.bigFirst' else roles.get(group.split('.')[0], 'fx')
        for clip in ids:
            if kinds.setdefault(clip, kind) != kind:
                raise ValueError('Conflicting sample roles for ' + clip)
    rows = {r['clip_id']: r for r in index() if r['clip_id'] in kinds}
    if rows.keys() != kinds.keys():
        raise ValueError(kinds.keys() - rows.keys())
    output.mkdir(parents=True, exist_ok=True)
    # Limit open archives and in-flight input buffers to one ZIP at a time.
    with ThreadPoolExecutor(max_workers=4) as pool:
        for name in sorted({r['archive'] for r in rows.values()}):
            with zipfile.ZipFile(archive(directory, name)) as z:
                jobs = []
                for clip, row in rows.items():
                    if row['archive'] != name:
                        continue
                    sample = cache / (clip + '.m4a')
                    if not sample.exists():
                        jobs.append(pool.submit(encode, row, z.read(row['member']), kinds[clip], sample))
                for job in jobs:
                    job.result()
            print(name, len(jobs), 'encoded', flush=True)
    # Song files stream independently. Short clips share an indexed bank per role.
    ranges = {}
    for kind in sorted(set(kinds.values())):
        bank, part = bytearray(), 1
        for clip in sorted(k for k, v in kinds.items() if v == kind):
            data = (cache / (clip + '.m4a')).read_bytes()
            if kind == 'music':
                (output / (clip + '.m4a')).write_bytes(data)
                continue
            if len(bank) + len(data) > 10 * 1024 * 1024:
                (output / (name + '.bank')).write_bytes(bank)
                bank, part = bytearray(), part + 1
            name = kind if part == 1 else kind + str(part)
            ranges[clip] = dict(bank=name, offset=len(bank), length=len(data))
            bank.extend(data)
        if bank:
            (output / (name + '.bank')).write_bytes(bank)
    (output / 'catalog.json').write_text(json.dumps(dict(groups=groups, samples=ranges),
                                                   indent=2, sort_keys=True) + '\n')


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('command', choices=['search', 'extract', 'verify', 'build'])
    parser.add_argument('terms', nargs='*')
    parser.add_argument('--archives', type=Path, default=Path.cwd())
    parser.add_argument('--output', type=Path)
    args = parser.parse_args()
    if args.command == 'verify':
        verify(args.archives)
    elif args.command == 'build':
        with tempfile.TemporaryDirectory() as tmp:
            build(args.archives, args.output or TARGET, Path(tmp))
    elif not args.terms:
        parser.error('Enter search terms or clip IDs')
    elif args.command == 'search':
        for row in index():
            if all(t.casefold() in ' '.join(row.values()).casefold() for t in args.terms):
                print(*(row[k] for k in ('clip_id','archive','when_to_play','transcript_auto')), sep='\t')
    else:
        output = args.output or Path.cwd()
        output.mkdir(parents=True, exist_ok=True)
        wanted = set(args.terms)
        for row in index():
            if row['clip_id'] in wanted:
                with zipfile.ZipFile(archive(args.archives, row['archive'])) as z:
                    (output / Path(row['member']).name).write_bytes(z.read(row['member']))
                wanted.remove(row['clip_id'])
        if wanted:
            parser.error('Unknown IDs: ' + ', '.join(sorted(wanted)))


if __name__ == '__main__':
    main()
