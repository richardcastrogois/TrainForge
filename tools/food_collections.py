"""Coleções de alimentos por cozinha, somadas ao catálogo Brasil do app.

  python tools/food_collections.py selecionar   lê a base pública local e guarda os candidatos (1 a 2 min)
  python tools/food_collections.py gerar        gera, assina e confere as cinco coleções e os selos do Brasil

Requer a base Open Food Facts em .local/food-catalog/raw, o catálogo completo em
.local/food-catalog/distribution e o pacote Brasil. Nada é publicado: os ZIPs ficam
em .local/food-catalog/collections. O contrato é próprio, então um APK antigo recusa
uma coleção em vez de trocá-la pelo catálogo principal.
"""
from __future__ import annotations

import collections
import gzip
import json
from pathlib import Path
import re
import shutil
import sqlite3
import sys
import zipfile
import hashlib

from food_catalog import ROOT, canonical, create_compact_schema, sha_file, sign_manifest
from food_catalog_slim import FULL_DB, LOCAL, RAW_OFF, full_payload

CONTRACT = 'trainforge.food-collection/1'
OUT = LOCAL / 'collections'
CANDIDATES = OUT / 'candidatos.jsonl'
BRAZIL_DB = LOCAL / 'packs/br/catalog.sqlite'
LABELS_ASSET = ROOT / 'assets/food_catalog/labels.json'
LIMIT = 10000
LABELS = {'en:halal': 'halal', 'en:kosher': 'kosher', 'en:vegan': 'vegan', 'en:no-gluten': 'glutenFree'}
# Categorias da base e países de origem: o que é vendido na origem vem primeiro.
KITCHENS = {
    'arabian': ('lebanon morocco united-arab-emirates saudi-arabia egypt turkey tunisia algeria',
                'hummus dates medjool-dates tabbouleh pitas falafels tahini bulgur halva baklava moussaka couscous '
                'stuffed-vine-leaves dolmas freekeh labneh harissa kibbeh sumac'),
    'japanese': ('japan', 'instant-noodles soy-sauces sushi-and-maki sushis surimi tofu mochi teriyaki-sauces gyoza nori-seaweeds '
                 'udon edamame misos onigiri soba mirin ramen matcha natto ramen-noodles'),
    'italian': ('italy', 'dry-pastas stuffed-pastas pasta-sauces tomato-sauces pestos gnocchi risottos pizzas italian-cheeses '
                'mozzarella parmigiano-reggiano grana-padano mascarpone ricotta mortadella panettone pandoro tiramisu amaretti '
                'focaccia ciabattas polenta prosciutto bruschetta'),
    # Tudo o que se vende em Portugal, e não só estas categorias.
    'portuguese': ('portugal', 'canned-sardines cods portuguese-cheeses egg-custard-tarts chorizo'),
    'american': ('united-states', 'breakfast-cereals corn-flakes peanut-butters ketchup cream-cheeses popcorn barbecue-sauces '
                 'cheddar-cheese hamburgers muffins brownies maple-syrups marshmallows cheesecakes pancakes pancake-mixes '
                 'macaroni-and-cheese root-beers hot-dogs nachos'),
}


def classify(categories, countries):
    """Kitchens of a product: {kitchen: sold where the kitchen comes from}."""
    categories, countries = set(categories), set(countries)
    found = {}
    for kitchen, (origins, tags) in KITCHENS.items():
        origin = any('en:' + c in countries for c in origins.split())
        if any('en:' + t in categories for t in tags.split()) or (kitchen == 'portuguese' and origin):
            found[kitchen] = origin
    return found


def choose(candidates, excluded, limit=LIMIT):
    """Most scanned first, the kitchen's own country ahead; never what Brazil already has."""
    chosen = {k: [] for k in KITCHENS}
    for c in candidates:
        if c['code'] in excluded:
            continue
        for kitchen, origin in c['kitchens'].items():
            chosen[kitchen].append((not origin, -c['scans'], c['code'], c['labels']))
    return {k: [(code, labels) for _, _, code, labels in sorted(v)[:limit]] for k, v in chosen.items()}


def select():
    OUT.mkdir(parents=True, exist_ok=True)
    total = collections.Counter()
    with gzip.open(RAW_OFF, 'rb') as src, CANDIDATES.open('w', encoding='utf-8', newline='\n') as out:
        head = src.readline().rstrip(b'\r\n').split(b'\t')
        at = [head.index(k) for k in (b'code', b'product_name', b'categories_tags', b'countries_tags', b'labels_tags', b'unique_scans_n', b'energy-kcal_100g', b'energy_100g')]
        for line in src:
            row = line.rstrip(b'\r\n').split(b'\t')
            if len(row) <= max(at):
                continue
            code, name, cats, countries, labels, scans, kcal, energy = (row[i].decode('utf-8', 'replace') for i in at)
            # Sem energia não serve ao diário; sem letras latinas ninguém acha na busca.
            if not re.fullmatch(r'[0-9]{8,14}', code) or not (kcal.strip() or energy.strip()) or len(re.findall('[A-Za-z]', name)) < 3:
                continue
            countries = countries.split(',')
            marks = [LABELS[t] for t in labels.split(',') if t in LABELS]
            kitchens = classify(cats.split(','), countries)
            brazil = 'en:brazil' in countries
            if not kitchens and not (brazil and marks):
                continue
            total.update(kitchens.keys())
            out.write(json.dumps({'code': code, 'kitchens': kitchens, 'labels': sorted(set(marks)), 'scans': int(scans) if scans.isdigit() else 0}) + '\n')
    print(canonical(dict(total)))


def read_only(path):
    return sqlite3.connect(f'file:{Path(path).as_posix()}?mode=ro', uri=True)


def build():
    candidates = [json.loads(line) for line in CANDIDATES.open(encoding='utf-8')]
    with read_only(BRAZIL_DB) as brazil:
        at_home = {r[0] for r in brazil.execute("SELECT source_food_id FROM foods WHERE source_id='AL-OFF'")}
        catalog_version = brazil.execute("SELECT value FROM metadata WHERE key='version'").fetchone()[0]
    marks = {name: sorted(c['code'] for c in candidates if name in c['labels'] and c['code'] in at_home) for name in sorted(LABELS.values())}
    LABELS_ASSET.write_text(json.dumps({'contract': 'trainforge.food-labels/1', 'source': 'AL-OFF', 'catalogVersion': catalog_version, 'labels': marks}, separators=(',', ':')) + '\n', encoding='utf-8', newline='\n')
    print(canonical({'brasil': {k: len(v) for k, v in marks.items()}}))
    chosen, parent = choose(candidates, at_home), full_payload()
    stage = OUT / 'etapa.sqlite'
    stage.unlink(missing_ok=True)
    db = sqlite3.connect(f'file:{stage.as_posix()}', uri=True)
    db.execute('ATTACH DATABASE ? AS full', (f'file:{FULL_DB.as_posix()}?mode=ro',))
    db.execute('CREATE TABLE wanted(code TEXT PRIMARY KEY) WITHOUT ROWID')
    db.executemany('INSERT OR IGNORE INTO wanted VALUES(?)', ((code,) for rows in chosen.values() for code, _ in rows))
    # Uma leitura só do catálogo completo (mais de 4 milhões de produtos).
    db.execute("CREATE TABLE foods AS SELECT f.* FROM full.foods f WHERE f.source_id='AL-OFF' AND f.source_food_id IN (SELECT code FROM wanted)")
    db.execute('CREATE UNIQUE INDEX stage_code ON foods(source_food_id)')
    db.execute('CREATE TABLE links AS SELECT b.* FROM full.barcode_links b WHERE b.food_row_key IN (SELECT row_key FROM foods)')
    db.commit()
    reports = [package(stage, kitchen, rows, parent) for kitchen, rows in chosen.items()]
    db.close()
    stage.unlink()
    (OUT / 'report.json').write_text(canonical(reports) + '\n', encoding='utf-8')


def package(stage, kitchen, rows, parent):
    folder = OUT / kitchen
    folder.mkdir(parents=True, exist_ok=True)
    database = folder / 'catalog.sqlite'
    database.unlink(missing_ok=True)
    db = sqlite3.connect(f'file:{database.as_posix()}', uri=True)
    db.executescript('PRAGMA journal_mode=OFF;PRAGMA synchronous=OFF;PRAGMA page_size=4096;')
    create_compact_schema(db)
    db.execute('CREATE TABLE food_labels(label TEXT NOT NULL,food_row_key INTEGER NOT NULL REFERENCES foods(row_key),PRIMARY KEY(label,food_row_key)) WITHOUT ROWID')
    db.execute('ATTACH DATABASE ? AS stage', (f'file:{stage.as_posix()}?mode=ro',))
    db.execute('ATTACH DATABASE ? AS full', (f'file:{FULL_DB.as_posix()}?mode=ro',))
    db.execute('CREATE TEMP TABLE chosen(code TEXT PRIMARY KEY) WITHOUT ROWID')
    db.executemany('INSERT INTO chosen VALUES(?)', ((code,) for code, _ in rows))
    db.execute("INSERT INTO sources SELECT * FROM full.sources WHERE source_id='AL-OFF'")
    db.execute("INSERT INTO nutrient_columns SELECT * FROM full.nutrient_columns WHERE source_id='AL-OFF'")
    db.execute('INSERT INTO foods SELECT f.* FROM stage.foods f JOIN chosen c ON c.code=f.source_food_id ORDER BY f.row_key')
    db.execute('INSERT INTO barcode_links SELECT b.* FROM stage.links b JOIN foods f ON f.row_key=b.food_row_key')
    keys = dict(db.execute('SELECT source_food_id,row_key FROM foods'))
    db.executemany('INSERT INTO food_labels VALUES(?,?)', ((label, keys[code]) for code, labels in rows if code in keys for label in labels))
    identity = hashlib.sha256()
    for food_id, version_id in db.execute('SELECT food_id,version_id FROM foods ORDER BY food_id,version_id'):
        identity.update(f'{food_id}\t{version_id}\n'.encode())
    foods = len(keys)
    if foods != db.execute('SELECT count(DISTINCT food_id) FROM foods').fetchone()[0] or foods < 100:
        raise ValueError('Collection needs one version per food: ' + kitchen)
    version = hashlib.sha256(canonical({'parent': parent['version'], 'collection': kitchen, 'foods': identity.hexdigest()}).encode()).hexdigest()
    db.executemany('INSERT INTO metadata VALUES(?,?)', [('version', version), ('collection', kitchen)])
    db.commit()
    db.execute('DETACH DATABASE stage')
    db.execute('DETACH DATABASE full')
    db.executescript('''
      CREATE INDEX foods_search ON foods(search_name);
      CREATE INDEX barcodes_normalized ON barcode_links(normalized_code);
      INSERT INTO foods_fts(foods_fts) VALUES('rebuild');
      INSERT INTO foods_fts(foods_fts) VALUES('optimize');''')
    db.commit()
    db.execute('VACUUM')
    labels = dict(db.execute('SELECT label,count(*) FROM food_labels GROUP BY label'))
    if db.execute('PRAGMA quick_check').fetchone()[0] != 'ok':
        raise ValueError('Collection SQLite failed its integrity check: ' + kitchen)
    db.close()
    compressed = folder / 'catalog.sqlite.gz'
    with database.open('rb') as src, compressed.open('wb') as raw, gzip.GzipFile(filename='', fileobj=raw, mode='wb', mtime=0, compresslevel=9) as dst:
        shutil.copyfileobj(src, dst, 1 << 20)
    source = next(s for s in parent['sources'] if s['sourceId'] == 'AL-OFF')
    sign_manifest({
        'contract': CONTRACT, 'schemaVersion': 1, 'collection': kitchen, 'version': version, 'parentVersion': parent['version'],
        'file': 'catalog.sqlite.gz', 'bytes': compressed.stat().st_size, 'sha256': sha_file(compressed),
        'databaseBytes': database.stat().st_size, 'databaseSha256': sha_file(database),
        'counts': {'foods': foods, 'labels': labels}, 'sources': [{**source, 'foods': foods}],
    }, LOCAL / 'signing', folder)
    package_path = OUT / f'trainforge-collection-{kitchen}.zip'
    with zipfile.ZipFile(package_path, 'w', compression=zipfile.ZIP_STORED, allowZip64=False) as output:
        output.write(folder / 'manifest.json', 'manifest.json')
        output.write(compressed, 'catalog.sqlite.gz')
    report = {'collection': kitchen, 'foods': foods, 'labels': labels, 'databaseBytes': database.stat().st_size, 'zipBytes': package_path.stat().st_size,
              'zipSha256': sha_file(package_path)}
    print(canonical(report), flush=True)
    return report


if __name__ == '__main__':
    steps = {'selecionar': select, 'gerar': build}
    if len(sys.argv) != 2 or sys.argv[1] not in steps:
        raise SystemExit(__doc__)
    steps[sys.argv[1]]()
