"""Generate printable HTML report forms and CSV from central SQL SELECTs."""
import argparse
import csv
from datetime import datetime, timezone
from html import escape
from pathlib import Path
import re

ROOT = Path(__file__).resolve().parents[1]


def load_queries():
    raw = (ROOT/'sql/14_reports.sql').read_text(encoding='utf-8')
    parts = re.split(r'^-- report: (.+)\s*$',raw,flags=re.M)
    return list(zip(parts[1::2],parts[2::2]))


def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument('--out',type=Path,default=ROOT/'t4_output')
    a = p.parse_args()
    a.out.mkdir(parents=True,exist_ok=True)
    from backend.database import get_connection
    blocks = []
    with get_connection(0) as conn, conn.cursor() as cur:
        cur.execute('SET TRANSACTION ISOLATION LEVEL REPEATABLE READ READ ONLY')
        for i,(title,query) in enumerate(load_queries(),1):
            cur.execute(query.strip())
            columns = [d.name for d in cur.description]
            rows = cur.fetchall()
            with (a.out/f'report_{i}.csv').open('w',encoding='utf-8-sig',newline='') as f:
                writer=csv.DictWriter(f,fieldnames=columns,delimiter=';')
                writer.writeheader(); writer.writerows(rows)
            header = ''.join(f'<th>{escape(c)}</th>' for c in columns)
            body = ''.join('<tr>'+''.join(f'<td>{escape(str(r[c]) if r[c] is not None else "")}</td>' for c in columns)+'</tr>' for r in rows)
            blocks.append(f'<section><h2>{i}. {escape(title)}</h2><p>Строк: {len(rows)}</p><table><thead><tr>{header}</tr></thead><tbody>{body}</tbody></table></section>')
    html = '''<!doctype html><html lang="ru"><meta charset="utf-8"><title>Сеть ресторанов — t-4</title>
<style>body{font:15px Arial,sans-serif;max-width:1100px;margin:36px auto;padding:0 16px;color:#18212b}h1{font-size:26px}h2{font-size:19px;margin-top:30px}table{border-collapse:collapse;width:100%}td,th{border:1px solid #aeb8c2;padding:7px;text-align:left}th{background:#e8eef5}tr:nth-child(even){background:#f5f7fa}@media print{body{margin:0}thead{display:table-header-group}tr{break-inside:avoid}}</style>
<h1>Сеть ресторанов — отчётные формы t-4</h1><p>Источник: центральный узел. Все накопленные продажи, включая предыдущие этапы.</p>'''
    html += '<p>Сформировано: '+escape(datetime.now(timezone.utc).isoformat(timespec='seconds'))+'</p>'+''.join(blocks)+'</html>'
    path=a.out/'reports.html';path.write_text(html,encoding='utf-8');print(path)


if __name__ == '__main__':
    main()
