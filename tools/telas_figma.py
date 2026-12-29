"""Prepara para o Figma as telas que test/figma_export_test.dart escreve.

  python tools/telas_figma.py catalogo <catalog.sqlite>  copia a base do app para o teste
  python tools/telas_figma.py telas <pasta>              escreve <pasta>/pronto/*.svg

O teste deixa marcados os ícones (letras de uma fonte), os SVG do app e as fotos;
aqui viram traços, desenhos e JPEG. Nada é enviado ao Figma. Requer fontTools e Pillow.
"""
import re,sys,glob,os,base64,io,gzip,shutil,sqlite3
from pathlib import Path
from fontTools.ttLib import TTFont
from fontTools.pens.svgPathPen import SVGPathPen
from fontTools.pens.transformPen import TransformPen
from PIL import Image

ROOT=Path(__file__).resolve().parents[1]
if len(sys.argv)!=3 or sys.argv[1] not in ('catalogo','telas'): raise SystemExit(__doc__)
if sys.argv[1]=='catalogo':
    # O SQLite dos testes não tem o índice FTS4 do celular: na cópia, FTS5.
    with gzip.open(ROOT/'assets/food_catalog/catalog.sqlite.gz') as a, open(sys.argv[2],'xb') as b: shutil.copyfileobj(a,b)
    c=sqlite3.connect(sys.argv[2]); rows=c.execute('SELECT food_id,version_id,search_name FROM foods_fts').fetchall()
    c.execute('DROP TABLE foods_fts'); c.execute('CREATE VIRTUAL TABLE foods_fts USING fts5(food_id UNINDEXED,version_id UNINDEXED,search_name)')
    c.executemany('INSERT INTO foods_fts VALUES(?,?,?)',rows); c.commit(); raise SystemExit
O=sys.argv[2]; R=str(ROOT)+'/'
F=TTFont(Path(shutil.which('flutter')).resolve().parent/'cache/artifacts/material_fonts/materialicons-regular.otf'); cm=F.getBestCmap(); gs=F.getGlyphSet(); U=F['head'].unitsPerEm; A=F['hhea'].ascent
at=lambda t:dict(re.findall(r'([\w-]+)="([^"]*)"',t))
n=lambda v:('%.2f'%float(v)).rstrip('0').rstrip('.')
def icon(m):
    a=at(m[1]); g=cm.get(int(a['cp']))
    if not g: return ''
    s=float(a['size'])/U; p=SVGPathPen(gs,ntos=lambda v:n(v)); gs[g].draw(TransformPen(p,(s,0,0,-s,float(a['x']),float(a['y'])+A*s)))
    return f'<path d="{p.getCommands()}" fill="{a["fill"]}" fill-opacity="{a["fill-opacity"]}"/>'
def asset(m):
    a=at(m[1]); s=open(R+a['name'],encoding='utf-8').read(); s=re.sub(r'<\?xml.*?\?>|<!--.*?-->|<!DOCTYPE.*?>','',s,flags=re.S)
    root=re.search(r'<svg([^>]*)>(.*)</svg>',s,re.S); ra=at(root[1]); vb=[float(v) for v in ra.get('viewBox',f"0 0 {ra.get('width',24)} {ra.get('height',24)}").replace(',',' ').split()]
    k=min(float(a['width'])/vb[2],float(a['height'])/vb[3]); x=float(a['x'])+(float(a['width'])-vb[2]*k)/2-vb[0]*k; y=float(a['y'])+(float(a['height'])-vb[3]*k)/2-vb[1]*k
    keep=' '.join(f'{q}="{v}"' for q,v in ra.items() if q in('fill','stroke','stroke-width','stroke-linecap','stroke-linejoin')); body=root[2]
    c=re.search(r'red: ([\d.]+), green: ([\d.]+), blue: ([\d.]+)',a.get('filter',''))
    if c:
        h='#'+''.join('%02x'%round(float(v)*255) for v in c.groups())
        fix=lambda t:re.sub(r'(fill|stroke)="(?!none)[^"]*"',lambda q:f'{q[1]}="{h}"',t); keep,body=fix(keep),fix(body)
        if 'fill' not in keep and 'stroke' not in keep and 'fill=' not in body: keep+=f' fill="{h}"'
    global U_; U_+=1; body=re.sub(r'\bid="([^"]+)"',lambda q:f'id="a{U_}{q[1]}"',body); body=re.sub(r'url\(#([^)]+)\)',lambda q:f'url(#a{U_}{q[1]})',body); body=re.sub(r'href="#([^"]+)"',lambda q:f'href="#a{U_}{q[1]}"',body)
    return f'<g transform="translate({n(x)} {n(y)}) scale({k:.4f})" {keep}>{body}</g>'
U_=0
def photo(m):
    im=Image.open(io.BytesIO(base64.b64decode(m[1])));
    if im.mode=='RGBA' and im.getextrema()[3][0]<255: return m[0]
    b=io.BytesIO(); im.convert('RGB').save(b,'JPEG',quality=80); return 'data:image/jpeg;base64,'+base64.b64encode(b.getvalue()).decode()
os.makedirs(O+'/pronto',exist_ok=True)
for f in sorted(glob.glob(O+'/*.svg')):
    s=open(f,encoding='utf-8').read(); s=re.sub(r'<icon ([^>]*)/>',icon,s); s=re.sub(r'<svg-asset ([^>]*)/>',asset,s); s=re.sub(r'data:image/png;base64,([A-Za-z0-9+/=]+)',photo,s)
    pre='t'+re.match(r'\d+',os.path.basename(f))[0]+'_'; s=re.sub(r'\bid="([cga]\d)',lambda m:'id="'+pre+m[1],s); s=re.sub(r'url\(#([cga]\d)',lambda m:'url(#'+pre+m[1],s)
    while True:
        t=re.sub(r'<g(?: [^>]*)?></g>','',s)
        if t==s: break
        s=t
    open(O+'/pronto/'+os.path.basename(f),'w',encoding='utf-8').write(s); print(os.path.basename(f),len(s)//1024,'KB', s.count('<text'),'textos', s.count('<image'),'fotos')
