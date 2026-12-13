-- =====================================================================
-- 02_modelo.sql  |  Camada CREDITO: modelo relacional limpo
-- ---------------------------------------------------------------------
-- Aqui os dados ganham tipo, nome em português, chave primária e chave
-- estrangeira. Os códigos em tcheco viram categorias legíveis.
--
-- Decisões:
-- * Chaves estrangeiras de verdade (REFERENCES): o banco recusa um
--   empréstimo de uma conta que não existe. É a forma mais barata de
--   garantir integridade, e é o que um avaliador procura num MER.
-- * NUMERIC(12,2) para dinheiro, nunca FLOAT: FLOAT arredonda em binário
--   e a soma de centavos começa a errar.
-- * Datas no formato AAMMDD (ex.: 930705) viram DATE. Todas são dos anos
--   1990, então o prefixo é sempre "19".
-- * A data de nascimento do cliente vem codificada com o sexo: nas
--   mulheres o mês vem somado de 50. Separo nas colunas sexo e
--   data_nascimento.
-- =====================================================================

DROP SCHEMA IF EXISTS credito CASCADE;
CREATE SCHEMA credito;

-- Função auxiliar: '930705' -> 1993-07-05
CREATE OR REPLACE FUNCTION credito.data_aammdd(txt TEXT) RETURNS DATE
LANGUAGE sql IMMUTABLE AS $$
    SELECT TO_DATE('19' || LEFT(TRIM(txt), 6), 'YYYYMMDD')
$$;

-- Distrito: dados demográficos e econômicos da região do cliente
CREATE TABLE credito.distrito (
    distrito_id          INTEGER PRIMARY KEY,
    nome                 TEXT NOT NULL,
    regiao               TEXT NOT NULL,
    habitantes           INTEGER,
    pct_populacao_urbana NUMERIC(5,1),
    salario_medio        INTEGER,
    desemprego_95        NUMERIC(5,2),   -- % ; vem "?" em um distrito -> NULL
    desemprego_96        NUMERIC(5,2),
    crimes_96            INTEGER
);
INSERT INTO credito.distrito
SELECT a1::INT, a2, a3, a4::INT, a10::NUMERIC, a11::INT,
       NULLIF(a12, '?')::NUMERIC, NULLIF(a13, '?')::NUMERIC, NULLIF(a16, '?')::INT
FROM raw.district;

-- Conta corrente
CREATE TABLE credito.conta (
    conta_id          INTEGER PRIMARY KEY,
    distrito_id       INTEGER NOT NULL REFERENCES credito.distrito,
    frequencia_extrato TEXT NOT NULL,
    data_abertura     DATE NOT NULL
);
INSERT INTO credito.conta
SELECT account_id::INT, district_id::INT,
       CASE frequency
            WHEN 'POPLATEK MESICNE'   THEN 'mensal'
            WHEN 'POPLATEK TYDNE'     THEN 'semanal'
            WHEN 'POPLATEK PO OBRATU' THEN 'após transação'
       END,
       credito.data_aammdd(date)
FROM raw.account;

-- Cliente
CREATE TABLE credito.cliente (
    cliente_id      INTEGER PRIMARY KEY,
    sexo            CHAR(1) NOT NULL CHECK (sexo IN ('F', 'M')),
    data_nascimento DATE NOT NULL,
    distrito_id     INTEGER NOT NULL REFERENCES credito.distrito
);
INSERT INTO credito.cliente
SELECT client_id::INT,
       CASE WHEN SUBSTR(birth_number, 3, 2)::INT > 50 THEN 'F' ELSE 'M' END,
       TO_DATE('19' || LEFT(birth_number, 2)
               || LPAD((SUBSTR(birth_number, 3, 2)::INT % 50)::TEXT, 2, '0')
               || RIGHT(birth_number, 2), 'YYYYMMDD'),
       district_id::INT
FROM raw.client;

-- Vínculo cliente x conta (titular ou dependente)
CREATE TABLE credito.vinculo (
    vinculo_id  INTEGER PRIMARY KEY,
    cliente_id  INTEGER NOT NULL REFERENCES credito.cliente,
    conta_id    INTEGER NOT NULL REFERENCES credito.conta,
    tipo        TEXT NOT NULL CHECK (tipo IN ('titular', 'dependente'))
);
INSERT INTO credito.vinculo
SELECT disp_id::INT, client_id::INT, account_id::INT,
       CASE type WHEN 'OWNER' THEN 'titular' ELSE 'dependente' END
FROM raw.disp;

-- Empréstimo: a tabela central da análise
CREATE TABLE credito.emprestimo (
    emprestimo_id   INTEGER PRIMARY KEY,
    conta_id        INTEGER NOT NULL UNIQUE REFERENCES credito.conta,  -- no máximo 1 por conta
    data_concessao  DATE NOT NULL,
    valor           NUMERIC(12,2) NOT NULL CHECK (valor > 0),
    prazo_meses     INTEGER NOT NULL,
    parcela         NUMERIC(12,2) NOT NULL,
    status_codigo   CHAR(1) NOT NULL CHECK (status_codigo IN ('A', 'B', 'C', 'D')),
    status          TEXT NOT NULL,
    contrato_ativo  BOOLEAN NOT NULL,
    inadimplente    BOOLEAN NOT NULL
);
INSERT INTO credito.emprestimo
SELECT loan_id::INT, account_id::INT, credito.data_aammdd(date),
       amount::NUMERIC, duration::INT, payments::NUMERIC, status,
       CASE status
            WHEN 'A' THEN 'encerrado em dia'
            WHEN 'B' THEN 'encerrado inadimplente'
            WHEN 'C' THEN 'ativo em dia'
            WHEN 'D' THEN 'ativo em atraso'
       END,
       status IN ('C', 'D'),
       status IN ('B', 'D')
FROM raw.loan;

-- Cartão
CREATE TABLE credito.cartao (
    cartao_id    INTEGER PRIMARY KEY,
    vinculo_id   INTEGER NOT NULL REFERENCES credito.vinculo,
    tipo         TEXT NOT NULL,
    data_emissao DATE NOT NULL
);
INSERT INTO credito.cartao
SELECT card_id::INT, disp_id::INT, type, credito.data_aammdd(issued)
FROM raw.card;

-- Ordem de pagamento permanente (débito automático)
CREATE TABLE credito.ordem_pagamento (
    ordem_id   INTEGER PRIMARY KEY,
    conta_id   INTEGER NOT NULL REFERENCES credito.conta,
    valor      NUMERIC(12,2) NOT NULL,
    finalidade TEXT NOT NULL
);
INSERT INTO credito.ordem_pagamento
SELECT order_id::INT, account_id::INT, amount::NUMERIC,
       CASE TRIM(k_symbol)
            WHEN 'SIPO'    THEN 'contas da casa'
            WHEN 'UVER'    THEN 'parcela de empréstimo'
            WHEN 'POJISTNE' THEN 'seguro'
            WHEN 'LEASING' THEN 'leasing'
            ELSE 'outros'
       END
FROM raw.orders;

-- Transação: 1 milhão de linhas de movimentação das contas
CREATE TABLE credito.transacao (
    transacao_id INTEGER PRIMARY KEY,
    conta_id     INTEGER NOT NULL REFERENCES credito.conta,
    data         DATE NOT NULL,
    sentido      TEXT NOT NULL CHECK (sentido IN ('entrada', 'saída')),
    operacao     TEXT,
    valor        NUMERIC(12,2) NOT NULL,
    saldo        NUMERIC(12,2) NOT NULL,
    categoria    TEXT
);
INSERT INTO credito.transacao
SELECT trans_id::INT, account_id::INT, credito.data_aammdd(date),
       CASE type WHEN 'PRIJEM' THEN 'entrada' ELSE 'saída' END,  -- 'VYBER' (saque) também é saída
       CASE operation
            WHEN 'VKLAD'          THEN 'depósito em dinheiro'
            WHEN 'PREVOD Z UCTU'  THEN 'transferência recebida'
            WHEN 'VYBER'          THEN 'saque em dinheiro'
            WHEN 'PREVOD NA UCET' THEN 'transferência enviada'
            WHEN 'VYBER KARTOU'   THEN 'saque com cartão'
            ELSE NULL                                              -- juros creditados vêm sem operação
       END,
       amount::NUMERIC, balance::NUMERIC,
       CASE TRIM(k_symbol)
            WHEN 'UROK'       THEN 'juros recebidos'
            WHEN 'SLUZBY'     THEN 'tarifa'
            WHEN 'SIPO'       THEN 'contas da casa'
            WHEN 'DUCHOD'     THEN 'aposentadoria'
            WHEN 'POJISTNE'   THEN 'seguro'
            WHEN 'UVER'       THEN 'parcela de empréstimo'
            WHEN 'SANKC. UROK' THEN 'juros de saldo negativo'
            ELSE NULL
       END
FROM raw.trans;

-- Índices para as consultas que cruzam transação com conta e data
CREATE INDEX ix_transacao_conta_data ON credito.transacao (conta_id, data);
CREATE INDEX ix_vinculo_conta        ON credito.vinculo (conta_id);
