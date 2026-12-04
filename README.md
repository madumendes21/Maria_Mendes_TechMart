# 🛒 TechMart Corporate Systems (`db_techmart`) — Sprint 3

Repositório referente à entrega da **Etapa 3 (Sprint 3): Automação Operacional, Segurança e Contingência**, desenvolvida em **MySQL**.

**Candidata:** Maria Mendes  
**Data:** 04/12/2026  

---

## 📂 Estrutura dos Arquivos

* **`01_sprint1_ddl.sql`**: Script DDL completo para criação do banco de dados `db_techmart`, tabelas, chaves primárias, chaves estrangeiras e restrições de integridade.
* **`03_sprint3_automacao_dcl.sql`**: Implementação das rotinas automatizadas e políticas de segurança da Sprint 3:
  * **Stored Procedure (`sp_aplicar_desconto_categoria`)**: Aplica reajustes promocionais por categoria com trava de segurança (bloqueando percentuais `<= 0%` ou `> 50%`) e registro automático na auditoria.
  * **Function (`fn_classificar_fidelidade_cliente`)**: Classifica automaticamente o nível de fidelidade dos clientes (`DIAMANTE`, `OURO`, `PRATA` ou `PROSPECT`) com base no volume acumulado de compras.
  * **Triggers (`trg_validar_estoque_before_insert`, `trg_atualizar_estoque_e_pedido_after_insert`, `trg_estornar_estoque_e_pedido_after_delete`)**: Blindagem de estoque contra vendas sem saldo, preenchimento automático de preço oficial, baixa/estorno automático de prateleira, recálculo de pedidos e gravação de logs.
  * **Segurança e Perfis de Acesso (DCL)**: Criação e controle granular de permissões (`GRANT` e `REVOKE`) para os perfis `admin_dba`, `gerente_comercial` e `operador_pdv`.
* **`sprint3_testes_validacao.sql`**: Script de testes utilizado para validar as regras de negócio, travas de segurança e integridade após o processo de restauração.
* **`backup_db_techmart_full.sql`**: Arquivo de contingência completo gerado via `mysqldump` contendo estrutura, registros, Stored Procedures, Functions e Triggers.
* **`RELATÓRIO DE HOMOLOGAÇÃO TÉCNICA — SPRINT 3.pdf`**: Documento com as evidências visuais (prints) das etapas de backup, simulação de pane, restauração e validação.
