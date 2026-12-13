"""
Monta o banco PostgreSQL do zero e exporta os resultados das análises.

Etapas:
  1. cria a camada raw e carrega os 8 CSVs com COPY (rápido: 1 milhão de linhas em segundos)
  2. cria o modelo relacional limpo (schema credito) com chaves e tipos
  3. cria a view analítica (schema analytics)
  4. roda testes de qualidade e para se algum falhar
  5. roda as consultas de sql/analises/ e grava os resultados em dashboard/data.js

Conexão: usa as variáveis PGHOST, PGPORT, PGUSER, PGPASSWORD e PGDATABASE.
Sem elas, conecta em localhost:5432, usuário postgres, senha postgres, banco credito.

Uso:  python etl/carregar.py
"""
import json
import os
from decimal import Decimal
from datetime import date
from pathlib import Path

import psycopg

RAIZ = Path(__file__).resolve().parents[1]
SQL = RAIZ / "sql"
RAW = RAIZ / "data" / "raw"

ARQUIVOS = {  # tabela raw -> arquivo
    "district": "district.csv", "account": "account.csv", "client": "client.csv",
    "disp": "disp.csv", "loan": "loan.csv", "card": "card.csv",
    "orders": "order.csv", "trans": "trans.csv",
}

TESTES = {
    "todo empréstimo tem titular na view":
        "SELECT (SELECT COUNT(*) FROM credito.emprestimo) - (SELECT COUNT(*) FROM analytics.emprestimo_completo)",
    "nenhuma transação perdida na conversão":
        "SELECT (SELECT COUNT(*) FROM raw.trans) - (SELECT COUNT(*) FROM credito.transacao)",
    "nenhum empréstimo com valor diferente de prazo x parcela (tolerância 1%)":
        "SELECT COUNT(*) FROM credito.emprestimo WHERE ABS(prazo_meses * parcela - valor) > valor * 0.01",
    "nenhum cliente nascido depois da abertura da conta":
        """SELECT COUNT(*) FROM credito.vinculo v JOIN credito.cliente c USING (cliente_id)
           JOIN credito.conta ct USING (conta_id) WHERE c.data_nascimento > ct.data_abertura""",
}


def conectar():
    return psycopg.connect(
        host=os.getenv("PGHOST", "localhost"), port=os.getenv("PGPORT", "5432"),
        user=os.getenv("PGUSER", "postgres"), password=os.getenv("PGPASSWORD", "postgres"),
        dbname=os.getenv("PGDATABASE", "credito"), autocommit=True,
    )


def carregar_raw(cur):
    cur.execute((SQL / "01_raw.sql").read_text(encoding="utf-8"))
    for tabela, arquivo in ARQUIVOS.items():
        copy_sql = f"COPY raw.{tabela} FROM STDIN WITH (FORMAT csv, DELIMITER ';', HEADER true, NULL '')"
        with open(RAW / arquivo, "rb") as f, cur.copy(copy_sql) as copy:
            while bloco := f.read(1 << 20):
                copy.write(bloco)
        n = cur.execute(f"SELECT COUNT(*) FROM raw.{tabela}").fetchone()[0]
        print(f"   raw.{tabela:<9} {n:>9,} linhas")


def testar(cur):
    for nome, consulta in TESTES.items():
        falhas = cur.execute(consulta).fetchone()[0]
        print(f"   teste: {nome:<75} {'ok' if not falhas else f'FALHOU ({falhas})'}")
        if falhas:
            raise SystemExit(f"Teste de qualidade falhou: {nome}")


def para_json(v):
    if isinstance(v, Decimal):
        return float(v)
    if isinstance(v, date):
        return v.isoformat()
    return v


def exportar_analises(cur):
    resultado = {}
    for arquivo in sorted((SQL / "analises").glob("*.sql")):
        texto = arquivo.read_text(encoding="utf-8")
        cur.execute(texto)
        colunas = [d.name for d in cur.description]
        linhas = [{c: para_json(v) for c, v in zip(colunas, row)} for row in cur.fetchall()]
        resultado[arquivo.stem] = {"sql": texto, "linhas": linhas}
        print(f"   {arquivo.stem:<32} {len(linhas):>4} linhas")
    (RAIZ / "dashboard" / "data.js").write_text(
        "window.CREDITO = " + json.dumps(resultado, ensure_ascii=False) + ";\n", encoding="utf-8")


def main():
    with conectar() as con, con.cursor() as cur:
        print("1. carga raw")
        carregar_raw(cur)
        print("2. modelo relacional")
        cur.execute((SQL / "02_modelo.sql").read_text(encoding="utf-8"))
        print("3. view analítica")
        cur.execute((SQL / "03_analytics.sql").read_text(encoding="utf-8"))
        print("4. testes de qualidade")
        testar(cur)
        print("5. análises")
        exportar_analises(cur)
    print("pronto: dashboard/data.js atualizado")


if __name__ == "__main__":
    main()
