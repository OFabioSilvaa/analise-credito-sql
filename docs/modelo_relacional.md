# Modelo relacional (schema `credito`)

O GitHub desenha o diagrama abaixo automaticamente.

```mermaid
erDiagram
    distrito ||--o{ conta : "fica em"
    distrito ||--o{ cliente : "mora em"
    cliente ||--o{ vinculo : "tem"
    conta ||--o{ vinculo : "tem"
    conta ||--o| emprestimo : "recebe no máximo 1"
    conta ||--o{ transacao : "movimenta"
    conta ||--o{ ordem_pagamento : "agenda"
    vinculo ||--o{ cartao : "recebe"

    distrito {
        int distrito_id PK
        text nome
        text regiao
        int salario_medio
        numeric desemprego_96
    }
    conta {
        int conta_id PK
        int distrito_id FK
        text frequencia_extrato
        date data_abertura
    }
    cliente {
        int cliente_id PK
        char sexo
        date data_nascimento
        int distrito_id FK
    }
    vinculo {
        int vinculo_id PK
        int cliente_id FK
        int conta_id FK
        text tipo "titular ou dependente"
    }
    emprestimo {
        int emprestimo_id PK
        int conta_id FK "UNIQUE"
        date data_concessao
        numeric valor
        int prazo_meses
        numeric parcela
        text status
        bool inadimplente
    }
    transacao {
        int transacao_id PK
        int conta_id FK
        date data
        text sentido
        numeric valor
        numeric saldo
    }
    cartao {
        int cartao_id PK
        int vinculo_id FK
        text tipo
        date data_emissao
    }
    ordem_pagamento {
        int ordem_id PK
        int conta_id FK
        numeric valor
        text finalidade
    }
```

| Tabela | Linhas | O que é |
|---|---:|---|
| distrito | 77 | Dados demográficos e econômicos de cada distrito |
| conta | 4.500 | Conta corrente |
| cliente | 5.369 | Pessoa física |
| vinculo | 5.369 | Liga cliente e conta (titular ou dependente) |
| emprestimo | 682 | Um empréstimo por conta, no máximo |
| cartao | 892 | Cartões emitidos para um vínculo |
| ordem_pagamento | 6.471 | Débitos automáticos |
| transacao | 1.056.320 | Movimentação das contas de 1993 a 1998 |
