-- =====================================================================
-- 07 | Ter cartão protege contra inadimplência?
-- Pergunta: clientes com cartão atrasam menos?
--
-- Por que assim: comparo duas versões da mesma pergunta para mostrar o
-- efeito do vazamento de dados.
--   versão errada: cartão emitido a qualquer momento (inclusive depois
--   do empréstimo). Parece que o cartão protege muito.
--   versão certa: só cartão emitido antes da concessão. A amostra cai e a
--   conclusão muda de tamanho.
-- =====================================================================
WITH cartao_qualquer_data AS (
    SELECT DISTINCT v.conta_id
    FROM credito.cartao ca JOIN credito.vinculo v USING (vinculo_id)
)
SELECT 'qualquer data (errado)'                          AS versao,
       (q.conta_id IS NOT NULL)                          AS tem_cartao,
       COUNT(*)                                          AS emprestimos,
       ROUND(100.0 * AVG(e.inadimplente::INT), 1)        AS taxa_inadimplencia
FROM credito.emprestimo e
LEFT JOIN cartao_qualquer_data q USING (conta_id)
GROUP BY 2
UNION ALL
SELECT 'antes do empréstimo (certo)', tem_cartao, COUNT(*), ROUND(100.0 * AVG(inadimplente::INT), 1)
FROM analytics.emprestimo_completo
GROUP BY tem_cartao
ORDER BY versao DESC, tem_cartao;
