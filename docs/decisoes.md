# Decisões do projeto

Cada escolha abaixo tinha pelo menos uma alternativa. Aqui está o que foi escolhido, o que ficou de fora e por quê.

## Por que PostgreSQL

| Opção | Por que não |
|---|---|
| **PostgreSQL** (escolhido) | — |
| DuckDB | Ótimo para análise em arquivos, mas é pouco pedido em vaga. Usei no projeto Olist; aqui o objetivo é mostrar um banco relacional de verdade, com servidor, usuários e chaves. |
| MySQL | Também é relacional e muito usado. Fiquei com o PostgreSQL porque ele tem `FILTER`, `GROUPING SETS`, `CORR()` e funções de janela mais completas, e porque a sintaxe é próxima da do Snowflake, que uso no trabalho. |
| SQL Server | Bom para quem trabalha com ecossistema Microsoft, mas a instalação no Windows é mais pesada e a licença gratuita tem limites. |
| Planilha ou pandas | Funciona para 682 empréstimos, mas não para 1 milhão de transações com integridade entre tabelas. |

O PostgreSQL é gratuito, roda no Windows, no Linux e em Docker, e é o banco relacional mais usado por desenvolvedores na pesquisa anual do Stack Overflow.

## Por que três schemas (raw, credito, analytics)

- **raw**: cópia fiel dos CSVs, tudo como texto. Se o arquivo mudar ou vier com erro, a carga não quebra e o problema aparece na etapa seguinte, onde dá para investigar.
- **credito**: modelo relacional limpo, com tipos, chaves primárias e estrangeiras. É a "fonte da verdade".
- **analytics**: views prontas para análise. Quem consome não precisa saber fazer os joins.

A alternativa seria uma tabela única gigante. Ela é mais rápida de montar, mas repete dados e não garante que um empréstimo aponte para uma conta que existe.

## Por que chaves estrangeiras

`REFERENCES` faz o próprio banco recusar um registro órfão, como um empréstimo de uma conta que não existe. Validar isso depois, com consulta, é mais caro e fácil de esquecer.

## Por que só dados de antes do empréstimo

É a decisão mais importante. O analista de crédito aprova o pedido com o que sabe naquele dia. Se a análise usa saldo, cartão ou transações de depois da concessão, o resultado parece ótimo e não serve para nada na prática (vazamento de dados).

A consulta `07_cartao_antes_emprestimo.sql` mostra o efeito: contando cartões de qualquer data, quem tem cartão parece atrasar 5 vezes menos. Usando só cartões emitidos antes, a amostra cai para 36 casos e a conclusão perde força.

## Por que taxas e não quantidades

Comparar "52 inadimplentes" com "24 inadimplentes" não diz nada se os grupos têm tamanhos diferentes. Todas as consultas usam taxa: inadimplentes ÷ concedidos.

## Por que quartis (NTILE) em vez de faixas escolhidas à mão

Faixas escolhidas à mão podem, sem querer, favorecer a conclusão. `NTILE(4)` divide em quatro grupos do mesmo tamanho, então nenhum grupo fica pequeno demais para comparar.

## Por que CTEs em vez de subconsultas aninhadas

Cada etapa de uma CTE tem nome e pode ser testada sozinha. Uma subconsulta dentro de outra dentro de outra é difícil de ler e de corrigir.

## Por que NUMERIC para dinheiro

`FLOAT` guarda números em binário e arredonda centavos. Somando milhares de valores, o erro aparece. `NUMERIC(12,2)` guarda o valor exato.

## O que ficou de fora (e seria o próximo passo)

- **Curva de safra**: comparar a inadimplência de cada safra no mesmo mês de vida, em vez do total. A análise 02 mostra por que isso importa.
- **Modelo de previsão**: com as variáveis da view analítica dá para treinar um modelo de classificação de inadimplência, tema da fase 2 da pós.
- **Índices compostos e EXPLAIN**: medir o ganho de desempenho das consultas sobre 1 milhão de transações.
