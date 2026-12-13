-- =====================================================================
-- 03 | Saldo mínimo nos 90 dias antes do empréstimo
-- Pergunta: o comportamento da conta antes da concessão avisa o risco?
--
-- Por que assim: NTILE(4) divide os empréstimos em 4 grupos de mesmo
-- tamanho pelo saldo mínimo. Quartis evitam que eu escolha faixas "na mão"
-- que favoreçam a conclusão.
-- Cuidado tomado: a janela é de 90 dias ANTES da data de concessão
-- (view analytics.emprestimo_completo). Usar o saldo de depois seria
-- vazamento: o analista não tinha essa informação no dia de aprovar.
-- =====================================================================
WITH quartis AS (
    SELECT *, NTILE(4) OVER (ORDER BY saldo_minimo_90d) AS quartil
    FROM analytics.emprestimo_completo
)
SELECT
    quartil,
    ROUND(MIN(saldo_minimo_90d))                AS saldo_min_de,
    ROUND(MAX(saldo_minimo_90d))                AS saldo_min_ate,
    COUNT(*)                                    AS emprestimos,
    ROUND(100.0 * AVG(inadimplente::INT), 1)    AS taxa_inadimplencia
FROM quartis
GROUP BY quartil
ORDER BY quartil;
