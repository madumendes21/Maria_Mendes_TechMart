USE db_techmart;

-- 1. Comprova que os dados e a Function voltaram funcionando:
SELECT nome, fn_classificar_fidelidade_cliente(id_cliente) AS selo_fidelidade FROM clientes;

-- 2. Comprova que o log de auditoria voltou intacto:
SELECT * FROM log_auditoria_operacoes;

-- 3. Comprova que a trava de segurança da Procedure voltou (vai exibir o alerta vermelho esperado!):
CALL sp_aplicar_desconto_categoria(1, 60);
