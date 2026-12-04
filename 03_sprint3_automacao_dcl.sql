/* =====================================================================
   HOMOLOGAÇÃO TÉCNICA: TECHMART CORPORATE SYSTEMS (db_techmart)
   CANDIDATO(A): Maria Mendes
   TURMA: [Sua Turma] | DATA: 11/11/2026
   ARQUIVO: 03_sprint3_automacao_dcl.sql
   ===================================================================== */

USE db_techmart;

-- =====================================================================
-- PARTE 3.1 — STORED PROCEDURE E FUNCTION
-- =====================================================================

-- 1. Stored Procedure: Aplicar Desconto por Categoria (com trava de 0% a 50% e contagem)
DROP PROCEDURE IF EXISTS sp_aplicar_desconto_categoria;
DELIMITER //
CREATE PROCEDURE sp_aplicar_desconto_categoria(
    IN p_id_categoria INT,
    IN p_percentual_desconto DECIMAL(5,2)
)
BEGIN
    DECLARE v_qtd_afetada INT DEFAULT 0;

    -- Trava de segurança: proíbe <= 0 ou > 50
    IF p_percentual_desconto <= 0 OR p_percentual_desconto > 50 THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'ERRO DE AUDITORIA: O desconto deve ser maior que 0% e no maximo 50%!';
    ELSE
        UPDATE produtos
        SET preco_unitario = preco_unitario * (1 - (p_percentual_desconto / 100))
        WHERE id_categoria = p_id_categoria;
        
        -- Conta quantos produtos tiveram o preço remarcado
        SET v_qtd_afetada = ROW_COUNT();
        
        INSERT INTO log_auditoria_operacoes (tipo_operacao, descricao, usuario_bd)
        VALUES (
            'PROCEDURE', 
            CONCAT('Desconto de ', p_percentual_desconto, '% aplicado na categoria ID: ', p_id_categoria, '. Produtos remarcados: ', v_qtd_afetada), 
            USER()
        );
    END IF;
END //
DELIMITER ;

-- 2. Function: Classificação de Fidelidade do Cliente (Faixas atualizadas)
DROP FUNCTION IF EXISTS fn_classificar_fidelidade_cliente;
DELIMITER //
CREATE FUNCTION fn_classificar_fidelidade_cliente(p_id_cliente INT)
RETURNS VARCHAR(30)
DETERMINISTIC
READS SQL DATA
BEGIN
    DECLARE v_total_gasto DECIMAL(10,2) DEFAULT 0.00;
    DECLARE v_categoria VARCHAR(30);
    
    SELECT COALESCE(SUM(valor_total), 0.00) 
    INTO v_total_gasto
    FROM pedidos
    WHERE id_cliente = p_id_cliente;
    
    IF v_total_gasto > 10000.00 THEN
        SET v_categoria = 'DIAMANTE';
    ELSEIF v_total_gasto >= 2000.00 THEN
        SET v_categoria = 'OURO';
    ELSEIF v_total_gasto >= 1.00 THEN
        SET v_categoria = 'PRATA';
    ELSE
        SET v_categoria = 'PROSPECT (SEM COMPRAS)';
    END IF;
    
    RETURN v_categoria;
END //
DELIMITER ;

-- =====================================================================
-- PARTE 3.2 — TRIGGERS (BLINDAGEM DE ESTOQUE E INTEGRIDADE DE PEDIDOS)
-- =====================================================================

-- Trigger 1: Validar Estoque e Preencher Preço Oficial se vier vazio/zero (BEFORE INSERT)
DROP TRIGGER IF EXISTS trg_validar_estoque_before_insert;
DELIMITER //
CREATE TRIGGER trg_validar_estoque_before_insert
BEFORE INSERT ON itens_pedido
FOR EACH ROW
BEGIN
    DECLARE v_estoque_atual INT;
    DECLARE v_preco_oficial DECIMAL(10,2);
    
    SELECT quantidade_estoque, preco_unitario 
    INTO v_estoque_atual, v_preco_oficial
    FROM produtos
    WHERE id_produto = NEW.id_produto;
    
    -- Barreira contra furo de estoque
    IF v_estoque_atual < NEW.quantidade THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'ERRO DE AUDITORIA: Estoque insuficiente para realizar a venda!';
    END IF;

    -- Preenche preço oficial caso o operador informe 0 ou NULL
    IF NEW.preco_unitario IS NULL OR NEW.preco_unitario <= 0 THEN
        SET NEW.preco_unitario = v_preco_oficial;
    END IF;
END //
DELIMITER ;

-- Trigger 2: Dar baixa no estoque, atualizar pedido e registrar auditoria (AFTER INSERT)
DROP TRIGGER IF EXISTS trg_atualizar_estoque_e_pedido_after_insert;
DELIMITER //
CREATE TRIGGER trg_atualizar_estoque_e_pedido_after_insert
AFTER INSERT ON itens_pedido
FOR EACH ROW
BEGIN
    -- Baixa no estoque do produto
    UPDATE produtos
    SET quantidade_estoque = quantidade_estoque - NEW.quantidade
    WHERE id_produto = NEW.id_produto;
    
    -- Atualiza o valor total do pedido relacionado
    UPDATE pedidos
    SET valor_total = valor_total + (NEW.quantidade * NEW.preco_unitario)
    WHERE id_pedido = NEW.id_pedido;

    -- Registra baixa no log de auditoria
    INSERT INTO log_auditoria_operacoes (tipo_operacao, descricao, usuario_bd)
    VALUES (
        'BAIXA_ESTOQUE', 
        CONCAT('Baixa de ', NEW.quantidade, ' unidade(s) do produto ID: ', NEW.id_produto, ' no pedido ID: ', NEW.id_pedido), 
        USER()
    );
END //
DELIMITER ;

-- Trigger 3: Recalcular pedido, estornar estoque e registrar auditoria (AFTER DELETE)
DROP TRIGGER IF EXISTS trg_estornar_estoque_e_pedido_after_delete;
DELIMITER //
CREATE TRIGGER trg_estornar_estoque_e_pedido_after_delete
AFTER DELETE ON itens_pedido
FOR EACH ROW
BEGIN
    -- Devolve a quantidade ao estoque
    UPDATE produtos
    SET quantidade_estoque = quantidade_estoque + OLD.quantidade
    WHERE id_produto = OLD.id_produto;
    
    -- Abate o valor do item no total do pedido
    UPDATE pedidos
    SET valor_total = valor_total - (OLD.quantidade * OLD.preco_unitario)
    WHERE id_pedido = OLD.id_pedido;

    -- Registra estorno no log de auditoria
    INSERT INTO log_auditoria_operacoes (tipo_operacao, descricao, usuario_bd)
    VALUES (
        'ESTORNO_ESTOQUE', 
        CONCAT('Estorno de ', OLD.quantidade, ' unidade(s) do produto ID: ', OLD.id_produto, ' do pedido ID: ', OLD.id_pedido), 
        USER()
    );
END //
DELIMITER ;

-- =====================================================================
-- PARTE 3.3 — SEGURANÇA DA INFORMAÇÃO (DCL)
-- =====================================================================

-- Limpa usuários antigos caso já tenham sido criados com senhas/regras anteriores
DROP USER IF EXISTS 'admin_dba'@'localhost';
DROP USER IF EXISTS 'gerente_comercial'@'localhost';
DROP USER IF EXISTS 'operador_pdv'@'localhost';

-- Criar Usuários com as senhas exatas da Sprint 3
CREATE USER 'admin_dba'@'localhost' IDENTIFIED BY 'Dba@Tech2026';
CREATE USER 'gerente_comercial'@'localhost' IDENTIFIED BY 'Gerente@2026';
CREATE USER 'operador_pdv'@'localhost' IDENTIFIED BY 'Pdv@2026';

-- Conceder Permissões
-- 1. Admin DBA: Controle total do banco + poder de repassar permissões
GRANT ALL PRIVILEGES ON db_techmart.* TO 'admin_dba'@'localhost' WITH GRANT OPTION;

-- 2. Gerente Comercial: Consultar tudo, alterar produtos e acionar rotinas
GRANT SELECT ON db_techmart.* TO 'gerente_comercial'@'localhost';
GRANT UPDATE ON db_techmart.produtos TO 'gerente_comercial'@'localhost';
GRANT EXECUTE ON PROCEDURE db_techmart.sp_aplicar_desconto_categoria TO 'gerente_comercial'@'localhost';
GRANT EXECUTE ON FUNCTION db_techmart.fn_classificar_fidelidade_cliente TO 'gerente_comercial'@'localhost';

-- 3. Operador PDV: Ver produtos/clientes; ver e inserir pedidos/itens
GRANT SELECT ON db_techmart.produtos TO 'operador_pdv'@'localhost';
GRANT SELECT ON db_techmart.clientes TO 'operador_pdv'@'localhost';
GRANT SELECT, INSERT ON db_techmart.pedidos TO 'operador_pdv'@'localhost';
GRANT SELECT, INSERT ON db_techmart.itens_pedido TO 'operador_pdv'@'localhost';

-- Ajuste de Auditoria: Remover permissão de alteração direta na tabela produtos do gerente
REVOKE UPDATE ON db_techmart.produtos FROM 'gerente_comercial'@'localhost';

FLUSH PRIVILEGES;

-- =====================================================================
-- COMANDOS DE TESTE E VALIDAÇÃO (MANTIDOS COMENTADOS)
-- =====================================================================
/*
-- Teste da Stored Procedure (Deve funcionar):
CALL sp_aplicar_desconto_categoria(2, 10.00);

-- Teste da Trava de Desconto (Deve dar erro):
CALL sp_aplicar_desconto_categoria(2, 60.00);

-- Teste da Function:
SELECT nome, fn_classificar_fidelidade_cliente(id_cliente) AS nivel_fidelidade FROM clientes;

-- Teste de Trigger (Estoque Insuficiente - Deve dar erro):
INSERT INTO itens_pedido (id_pedido, id_produto, quantidade, preco_unitario) VALUES (1, 5, 999, 2100.00);

-- Teste de Trigger (Preço zerado - Deve puxar o preço oficial automaticamente):
INSERT INTO itens_pedido (id_pedido, id_produto, quantidade, preco_unitario) VALUES (1, 1, 1, 0);
*/

-- =====================================================================
-- REGISTRO DE CONTINGÊNCIA (BACKUP E RESTORE)
-- =====================================================================
-- Comando de Backup executado: "C:\Program Files\MySQL\MySQL Server 8.0\bin\mysqldump.exe" -u root -p --routines --triggers --databases db_techmart -r backup_db_techmart_full.sql
-- Comando de Restore executado: "C:\Program Files\MySQL\MySQL Server 8.0\bin\mysql.exe" -u root -p < backup_db_techmart_full.sql
