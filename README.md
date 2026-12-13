# Risco de crédito em SQL: o que avisa que um empréstimo vai dar errado

**[Abrir o dashboard](https://ofabiosilvaa.github.io/analise-credito-sql/dashboard/)** · **[Decisões do projeto](docs/decisoes.md)** · **[Modelo relacional](docs/modelo_relacional.md)**

Análise de inadimplência de 682 empréstimos de um banco real, com 8 tabelas e 1 milhão de transações, montada num **PostgreSQL** com chaves primárias, chaves estrangeiras e regras de integridade. Todas as respostas saem de consultas SQL comentadas.

![Dashboard](docs/dashboard.png)

## A pergunta

Um banco quer saber o que, no momento do pedido, já indicava que o cliente não ia pagar. E quanto ele ganharia usando isso na aprovação.

## Principais resultados

- **Duas regras simples evitariam 68% dos calotes recusando 32% dos pedidos.** Reprovar quem teve saldo mínimo abaixo de 10 mil nos 90 dias antes do pedido, ou cuja parcela passa de 20% das entradas mensais, derrubaria a inadimplência da carteira de 11,1% para 5,2%.
- **O saldo da conta antes do pedido é o sinal mais forte.** No quarto de empréstimos com menor saldo mínimo, 31% deram calote, contra 3% a 6% nos demais. Todas as 15 contas que ficaram negativas antes do pedido viraram inadimplência.
- **Comprometimento de renda pesa.** Com parcela acima de 21% das entradas, a inadimplência vai a 21,8%; abaixo de 10%, fica em 4,7%.
- **Perfil quase não separa risco.** A correlação entre desemprego da região e inadimplência é 0,018. Idade e sexo variam poucos pontos.
- **Safra nova engana.** 1998 mostra 2,5% de inadimplência porque os contratos têm só 7 meses de vida, contra 13% a 14% nas safras anteriores.
- **Cuidado com vazamento de dados.** "Quem tem cartão não atrasa" parecia verdade até considerar só cartões emitidos antes do empréstimo.

## As consultas

Cada arquivo começa com a pergunta de negócio, o porquê de ter sido feito daquele jeito e a alternativa descartada.

| # | Arquivo | Técnicas de SQL |
|---|---|---|
| 01 | [Panorama da carteira](sql/analises/01_panorama_carteira.sql) | `GROUP BY`, `SUM() OVER ()` para participação |
| 02 | [Inadimplência por safra](sql/analises/02_inadimplencia_por_safra.sql) | `EXTRACT`, taxa com `AVG` sobre booleano, aritmética de datas |
| 03 | [Saldo mínimo antes do empréstimo](sql/analises/03_saldo_minimo_antes.sql) | CTE, `NTILE` |
| 04 | [Comprometimento de renda](sql/analises/04_comprometimento_renda.sql) | CTE, `NTILE`, `NULLIF` |
| 05 | [Região e desemprego](sql/analises/05_regiao_desemprego.sql) | `CORR()`, subconsulta escalar |
| 06 | [Perfil do titular](sql/analises/06_perfil_cliente.sql) | `AGE()`, `CASE`, `GROUPING SETS` |
| 07 | [Cartão antes do empréstimo](sql/analises/07_cartao_antes_emprestimo.sql) | `UNION ALL`, comparação com e sem vazamento |
| 08 | [Movimento mensal](sql/analises/08_movimento_mensal.sql) | `DATE_TRUNC`, `FILTER`, `LAG`, média móvel com `ROWS BETWEEN` |
| 09 | [Política simulada](sql/analises/09_politica_simulada.sql) | `CASE` como regra de decisão, participação com janela |

A view [`analytics.emprestimo_completo`](sql/03_analytics.sql) junta o empréstimo, o titular, a região e o comportamento da conta nos 90 dias **antes** da concessão.

## Arquitetura

```
data/raw/*.csv ──COPY──► raw (texto) ──► credito (modelo relacional) ──► analytics (view) ──► consultas ──► dashboard
```

| Etapa | Arquivo |
|---|---|
| Camada raw | [`sql/01_raw.sql`](sql/01_raw.sql) |
| Modelo relacional com chaves | [`sql/02_modelo.sql`](sql/02_modelo.sql) |
| View analítica | [`sql/03_analytics.sql`](sql/03_analytics.sql) |
| Carga, testes de qualidade e exportação | [`etl/carregar.py`](etl/carregar.py) |

## Como rodar no seu computador (Windows e VS Code)

**1. Suba o PostgreSQL.** Escolha uma das opções:

- **Instalador oficial:** baixe o PostgreSQL 16 em [postgresql.org/download/windows](https://www.postgresql.org/download/windows/), instale com a senha `postgres` e crie o banco `credito` pelo pgAdmin ou pelo terminal: `createdb -U postgres credito`.
- **Docker:** com o Docker Desktop aberto, rode na pasta do projeto `docker compose up -d`. O banco `credito` já sobe criado.

**2. Baixe os dados.** Em [kaggle.com/datasets/marceloventura/the-berka-dataset](https://www.kaggle.com/datasets/marceloventura/the-berka-dataset), descompacte os 8 CSVs em `data/raw/`.

**3. Carregue tudo.**

```bash
pip install -r requirements.txt
python etl/carregar.py
```

Leva uns 15 segundos: carrega os CSVs, cria o modelo, roda os testes de qualidade e as 9 análises.

**4. Conecte no VS Code.** Instale as extensões **SQLTools** e **SQLTools PostgreSQL/Cedar/Redshift Driver**, crie uma conexão com `localhost`, porta `5432`, usuário `postgres`, senha `postgres`, banco `credito`, e abra qualquer arquivo de `sql/analises/` para rodar a consulta.

Conexão diferente? Defina as variáveis `PGHOST`, `PGPORT`, `PGUSER`, `PGPASSWORD` e `PGDATABASE` antes do passo 3.

## Fonte dos dados

PKDD'99 Financial Dataset (conhecido como Berka Dataset), dados anonimizados de um banco tcheco de 1993 a 1998, publicados para o desafio de descoberta de conhecimento do PKDD'99. Valores em coroas tchecas (Kč).

---

Feito por **Fábio Silva** · [LinkedIn](https://www.linkedin.com/in/f%C3%A1bio-andre-silva/) · [Portfólio](https://fabio-silva-portfolio.vercel.app)
