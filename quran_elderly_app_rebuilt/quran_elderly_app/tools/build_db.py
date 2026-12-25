#!/usr/bin/env python3
"""Build quran.db from the riwaya Word files. Quran text is copied, never edited.
Usage: python build_db.py <folder_with_docx> <out_folder>
(.doc files must be saved as .docx first)   Requires: pip install lxml"""
import sys, os, re, json, sqlite3, hashlib, zipfile, unicodedata
from lxml import etree

W = '{http://schemas.openxmlformats.org/wordprocessingml/2006/main}'
RIWAYAT = {  # id: (file, Arabic name, font family)
    'hafs':  ('hafse.docx',  'حفص عن عاصم (رسم إملائي)', None),
    'shuba': ('شعبة.docx',   'شعبة عن عاصم',     'KFGQPC Shouba'),
    'qalun': ('قالون.docx',  'قالون عن نافع',    'KFGQPC Qaloon'),
    'warsh': ('ورش.docx',    'ورش عن نافع',      'KFGQPC Warsh'),
    'bazzi': ('البرزي.docx', 'البزي عن ابن كثير', 'KFGQPC Bazzi'),
    'susi':  ('السويسي.docx','السوسي عن أبي عمرو','KFGQPC Soosi'),
}
NUM = re.compile(r'\(?([0-9٠-٩]+)\)?')

def pages_of(path):
    body = etree.fromstring(zipfile.ZipFile(path).read('word/document.xml')).find(W+'body')
    pages, cur = [[]], ''
    for p in body.iter(W+'p'):
        for el in p.iter(W+'t', W+'br', W+'tab'):
            if el.tag == W+'t': cur += el.text or ''
            elif el.tag == W+'tab':
                if el.getparent().tag == W+'r': cur += ' '
            else:
                pages[-1].append(cur); cur = ''
                if el.get(W+'type') == 'page': pages.append([])
        pages[-1].append(cur); cur = ''
    return [[l.strip() for l in pg if l.strip()] for pg in pages]

def bare(s):
    return ''.join(c for c in s if not unicodedata.combining(c))

def search_key(s):
    """Loose key for SEARCH ONLY (never displayed). Must match search_key.dart."""
    s = s.replace('و\u0670', 'ا')                  # صلوٰة، زكوٰة
    s = re.sub('[^\u0621-\u064A\u0671\u06D2 ]', '', s)
    s = s.replace('\u0640', '')
    s = s.translate(str.maketrans({'ى':'ي','ے':'ي','ئ':'ي','ؤ':'و','ة':'ه'}))
    s = re.sub('[اأإآٱء]', '', s)
    s = re.sub('ل+', 'ل', s)
    s = ' '.join(s.split())
    return re.sub('(^| )ي ', r'\1ي', s)         # يا أيها = يأيها

def is_header(line):
    b = bare(line)
    # A title uses سُورَةُ (damma). A verse line may also start with سُورَةٞ (9:127, 24:1).
    return (b.startswith('سورة ') and len(b) < 35 and not NUM.search(b)
            and line.split()[0] in ('سُورَةُ', 'سورة'))

def parse(pages):
    surahs, verses, buf, start, notes = [], [], [], None, []
    for pno, lines in enumerate(pages, 1):
        for line in lines:
            if is_header(line):
                if buf:  # verse with a missing number in the source: keep it and REPORT it
                    a = sum(v[0] == len(surahs) for v in verses) + 1
                    notes.append(f'MISSING NUMBER in source file: surah {len(surahs)} ayah {a}')
                    verses.append((len(surahs), a, start, ' '.join(buf)))
                    buf, start = [], None
                name = line.replace(' القرآن الكريم :', '')
                surahs.append({'n': len(surahs)+1, 'name': name, 'basmala': None, 'page': pno})
                continue
            s = surahs[-1]
            count = sum(v[0] == s['n'] for v in verses)
            if (not count and not buf and not s['basmala'] and not NUM.search(line)
                    and search_key(line) == search_key('بسم الله الرحمن الرحيم')):
                s['basmala'] = line
                continue
            pos = 0
            for m in NUM.finditer(line):
                piece = line[pos:m.start()].strip()
                if piece: buf.append(piece)
                if start is None: start = pno
                verses.append((s['n'], int(m.group(1)), start, ' '.join(buf)))
                buf, start, pos = [], None, m.end()
            rest = line[pos:].strip()
            if rest:
                if start is None: start = pno
                buf.append(rest)
    assert not buf, f'text left at end: {buf}'
    return surahs, verses, notes

def check(surahs, verses):
    problems = []
    if len(surahs) != 114: problems.append(f'surahs={len(surahs)}, expected 114')
    for s in surahs:
        prev = 0
        for sn, a, page, text in (v for v in verses if v[0] == s['n']):
            if a != prev+1: problems.append(f'surah {sn}: verse {prev} -> {a} (page {page})')
            if not text: problems.append(f'surah {sn}:{a} is empty')
            prev = a
    return problems

def main(src, out):
    os.makedirs(out, exist_ok=True)
    dbp = os.path.join(out, 'quran.db')
    if os.path.exists(dbp): os.remove(dbp)
    db = sqlite3.connect(dbp)
    db.executescript('''
      CREATE TABLE riwaya(id TEXT PRIMARY KEY,name TEXT,font TEXT,source_file TEXT,
                          sha256 TEXT,verses INT,pages INT,verified INT);
      CREATE TABLE surah(riwaya TEXT,n INT,name TEXT,basmala TEXT,page INT,verses INT,PRIMARY KEY(riwaya,n));
      CREATE TABLE verse(id INTEGER PRIMARY KEY,riwaya TEXT,surah INT,ayah INT,page INT,text TEXT,key TEXT);
      CREATE TABLE page_line(riwaya TEXT,page INT,line INT,text TEXT,PRIMARY KEY(riwaya,page,line));''')
    report = {}
    for rid, (fname, name, font) in RIWAYAT.items():
        path = os.path.join(src, fname)
        pages = pages_of(path)
        surahs, verses, notes = parse(pages)
        problems = notes + check(surahs, verses)
        sha = hashlib.sha256(open(path,'rb').read()).hexdigest()
        npages = len(pages) if len(pages) > 1 else 0
        db.execute('INSERT INTO riwaya VALUES(?,?,?,?,?,?,?,?)',
                   (rid,name,font,fname,sha,len(verses),npages,0))  # verified=0 until a human reviews
        for s in surahs:
            db.execute('INSERT INTO surah VALUES(?,?,?,?,?,?)',
                       (rid,s['n'],s['name'],s['basmala'],s['page'],sum(v[0]==s['n'] for v in verses)))
        db.executemany('INSERT INTO verse(riwaya,surah,ayah,page,text,key) VALUES(?,?,?,?,?,?)',
                       [(rid,s,a,p,t,search_key(t)) for s,a,p,t in verses])
        if npages:
            db.executemany('INSERT INTO page_line VALUES(?,?,?,?)',
                           [(rid,p,i,l) for p,pg in enumerate(pages,1) for i,l in enumerate(pg,1)])
        report[rid] = {'surahs':len(surahs),'verses':len(verses),'pages':npages,'problems':problems}
    db.commit(); db.close()
    json.dump(report, open(os.path.join(out,'report.json'),'w',encoding='utf-8'), ensure_ascii=False, indent=1)
    for k,v in report.items():
        print(k, v['surahs'], v['verses'], v['pages'], len(v['problems']), v['problems'][:6])

if __name__ == '__main__':
    main(sys.argv[1], sys.argv[2])
