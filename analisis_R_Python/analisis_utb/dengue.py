"""Agrega registros C/P sin exportar información individual."""
import csv, zipfile, re, collections
from pathlib import Path
z = zipfile.ZipFile('casos_dengue.xlsx')
strings = re.findall(rb'<t(?: [^>]*)?>(.*?)</t>', z.read('xl/sharedStrings.xml'), re.S)
counts = collections.Counter()
pattern = re.compile(rb'<c r="A\d+"[^>]*><v>(\d+)</v>.*?<c r="E\d+"[^>]*><v>(\d+)</v>.*?<c r="H\d+"[^>]*><v>(\d+)</v>')
with z.open('xl/worksheets/sheet1.xml') as f:
    tail = b''
    while chunk := f.read(4*1024*1024):
        rows = (tail + chunk).split(b'</row>')
        tail = rows.pop()
        for row in rows:
            m = pattern.search(row)
            if m:
                d,y,k = map(int,m.groups())
                if strings[k] in (b'C', b'P') and 2015 <= y <= 2025:
                    counts[strings[d].decode(),y] += 1
with Path('analisis_utb/dengue.csv').open('w') as f:
    w = csv.writer(f); w.writerow(['d','anio','dengue'])
    w.writerows((d,y,n) for (d,y),n in sorted(counts.items()))
