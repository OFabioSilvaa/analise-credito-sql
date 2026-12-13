-- =====================================================================
-- 03_analytics.sql  |  View analítica: um empréstimo por linha
-- ---------------------------------------------------------------------
-- Junta o empréstimo com o titular, a região e o comportamento da conta
-- nos 90 dias ANTES da concessão.
--
-- A decisão mais importante do projeto está aqui: só uso transações
-- anteriores à data do empréstimo. Se eu olhasse o saldo depois da
-- concessão, estaria usando informação que o analista de crédito não
-- tinha no dia de aprovar (vazamento de dados). O resultado pareceria
-- ótimo e seria inútil na prática.
--
-- Uso CTEs em vez de subconsultas aninhadas porque cada etapa ganha um
-- nome e pode ser testada sozinha (SELECT * FROM titular, por exemplo).
-- =====================================================================

DROP SCHEMA IF EXISTS analytics CASCADE;
CREATE SCHEMA analytics;

CREATE VIEW analytics.emprestimo_completo AS
WITH titular AS (
    -- cada conta tem exatamente um titular; o dependente não entra
    SELECT v.conta_id, c.cliente_id, c.sexo, c.data_nascimento
    FROM credito.vinculo v
    JOIN credito.cliente c USING (cliente_id)
    WHERE v.tipo = 'titular'
),
comportamento_90d AS (
    -- janela de 90 dias antes da concessão, só com dados disponíveis na aprovação
    SELECT
        e.emprestimo_id,
        MIN(t.saldo)                                              AS saldo_minimo_90d,
        AVG(t.saldo)                                              AS saldo_medio_90d,
        SUM(t.valor) FILTER (WHERE t.sentido = 'entrada') / 3.0  AS entradas_mes_90d,
        COUNT(*)                                                  AS transacoes_90d
    FROM credito.emprestimo e
    JOIN credito.transacao t
      ON t.conta_id = e.conta_id
     AND t.data >= e.data_concessao - INTERVAL '90 days'
     AND t.data <  e.data_concessao
    GROUP BY e.emprestimo_id
),
tem_cartao AS (
    -- só conta o cartão emitido ANTES do empréstimo, pelo mesmo motivo da janela de 90 dias
    SELECT DISTINCT e.emprestimo_id
    FROM credito.emprestimo e
    JOIN credito.vinculo v ON v.conta_id = e.conta_id
    JOIN credito.cartao ca ON ca.vinculo_id = v.vinculo_id AND ca.data_emissao < e.data_concessao
)
SELECT
    e.*,
    DATE_TRUNC('quarter', e.data_concessao)::DATE                     AS safra_trimestre,
    t.cliente_id,
    t.sexo,
    DATE_PART('year', AGE(e.data_concessao, t.data_nascimento))::INT AS idade_na_concessao,
    d.regiao,
    d.salario_medio                                                   AS salario_medio_distrito,
    d.desemprego_96                                                   AS desemprego_distrito,
    c.data_abertura,
    (e.data_concessao - c.data_abertura)                              AS dias_conta_antes_emprestimo,
    b.saldo_minimo_90d,
    b.saldo_medio_90d,
    b.entradas_mes_90d,
    b.transacoes_90d,
    e.parcela / NULLIF(b.entradas_mes_90d, 0)                         AS comprometimento_renda,
    (tc.emprestimo_id IS NOT NULL)                                         AS tem_cartao
FROM credito.emprestimo e
JOIN credito.conta c             USING (conta_id)
JOIN credito.distrito d          ON d.distrito_id = c.distrito_id
JOIN titular t                   USING (conta_id)
LEFT JOIN comportamento_90d b    USING (emprestimo_id)
LEFT JOIN tem_cartao tc          USING (emprestimo_id);
