from pathlib import Path
import zipfile,re,csv,hashlib,collections,xml.etree.ElementTree as ET
out=Path(__file__).resolve().parent
for f in ('casos_dengue.xlsx','degnue_2026.xlsx'):
 z=zipfile.ZipFile(f)
 strings=[a.text for _,a in ET.iterparse(z.open('xl/sharedStrings.xml')) if a.tag.endswith('}t')]
 first=f.startswith('cas')
 def cell(k):return rb'<c r="'+k.encode()+rb'\d+"([^>]*)><v>([^<]+)</v>'
 p=re.compile(rb'.*?'.join(map(cell,'AEFHI' if first else 'ABDF')))
 c=collections.Counter();n=bad=0;t=b''
 with z.open('xl/worksheets/sheet1.xml') as h:
  while b:=h.read(2**21):
   rows=(t+b).split(b'</row>');t=rows.pop()
   for r in rows:
    n+=1
    if n==1:continue
    m=p.search(r)
    if not m:bad+=1;continue
    a=m.groups()
    v=[strings[int(i)] if b't="s"' in k else i.decode() for k,i in zip(a[::2],a[1::2])]
    y,w,dx,u=v[-4:];c[y,w,dx,u.zfill(6)[:2],v[0] if first else '']+=1
 print(f,n-1,bad,sum(c.values()),set(k[2] for k in c),set(k[3] for k in c),flush=True)
 with (out/(f+'.agregado.csv')).open('w') as h:
  wr=csv.writer(h);wr.writerow(['anio','se','tipo','codigo','nombre','n']);wr.writerows([*k,i] for k,i in sorted(c.items()))
 assert not bad
with (out/'huellas.csv').open('w') as h:
 wr=csv.writer(h);wr.writerow(['archivo','bytes','sha256'])
 for p in sorted(Path('.').rglob('*')):
  if p.is_file() and p.parts[0]!='desarrollo_utb' and p.name!='.DS_Store':
   with p.open('rb') as r:wr.writerow([p,p.stat().st_size,hashlib.file_digest(r,'sha256').hexdigest()])
