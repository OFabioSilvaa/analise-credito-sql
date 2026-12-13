-- =====================================================================
-- 05 | Região e desemprego
-- Pergunta: clientes de regiões com mais desemprego atrasam mais?
--
-- Por que assim: agrupo por região e calculo, além da taxa, a correlação
-- entre desemprego do distrito e inadimplência com CORR(), direto no SQL.
-- Uma correlação perto de zero diz que a variável não ajuda a separar
-- bons e maus pagadores, mesmo que pareça intuitiva.
-- =====================================================================
WITH por_regiao AS (
    SELECT
        regiao,
        COUNT(*)                                   AS emprestimos,
        ROUND(100.0 * AVG(inadimplente::INT), 1)   AS taxa_inadimplencia,
        ROUND(AVG(desemprego_distrito), 2)         AS desemprego_medio
    FROM analytics.emprestimo_completo
    GROUP BY regiao
)
SELECT
    p.*,
    (SELECT ROUND(CORR(desemprego_distrito, inadimplente::INT)::NUMERIC, 3)
       FROM analytics.emprestimo_completo)          AS correlacao_geral
FROM por_regiao p
ORDER BY taxa_inadimplencia DESC;
