SET NAMES utf8mb4;
USE bd_eventos;

SELECT id_lote, preco_unitario
FROM lote
WHERE id_lote = 1;

SELECT COUNT(*) AS log_antes
FROM log_alteracao_preco
WHERE id_lote = 1;

START TRANSACTION;

UPDATE lote
SET preco_unitario = 999.00
WHERE id_lote = 1;

SELECT 'Dentro da transação' AS momento,
       id_lote,
       preco_unitario
FROM lote
WHERE id_lote = 1;

SELECT COUNT(*) AS log_dentro_transacao
FROM log_alteracao_preco
WHERE id_lote = 1;

ROLLBACK;

SELECT 'Após ROLLBACK' AS momento,
       id_lote,
       preco_unitario
FROM lote
WHERE id_lote = 1;

SELECT COUNT(*) AS log_apos_rollback
FROM log_alteracao_preco
WHERE id_lote = 1;

START TRANSACTION;
UPDATE lote SET preco_unitario = 130.00 WHERE id_lote = 1;        
SAVEPOINT apos_lote1;
UPDATE lote SET preco_unitario = 160.00 WHERE id_lote = 2;          
ROLLBACK TO SAVEPOINT apos_lote1;
COMMIT;
SELECT * FROM log_alteracao_preco;                                 
-- Restaura o preço original (gera novo registro de auditoria)
UPDATE lote SET preco_unitario = 120.00 WHERE id_lote = 1;
SELECT * FROM log_alteracao_preco;

INSERT INTO pedido (id_participante, status) VALUES (12, 'Pendente');
SET @pedido_teste = LAST_INSERT_ID();

SELECT id_lote, qtd_total, qtd_disponivel FROM lote WHERE id_lote IN (1,3);   
CALL sp_registrar_item_pedido(@pedido_teste, 1, 3);   -- 3 ingressos Pista
CALL sp_registrar_item_pedido(@pedido_teste, 3, 1);   -- 1 ingresso VIP
SELECT id_lote, qtd_total, qtd_disponivel FROM lote WHERE id_lote IN (1,3);   
SELECT id_pedido, status, valor_total, taxa_servico FROM pedido WHERE id_pedido = @pedido_teste;
SELECT id_item, id_lote, quantidade, preco_unitario FROM item_pedido WHERE id_pedido = @pedido_teste;

CALL sp_cancelar_pedido(@pedido_teste);
SELECT id_lote, qtd_total, qtd_disponivel FROM lote WHERE id_lote IN (1,3);  
SELECT id_pedido, status FROM pedido WHERE id_pedido = @pedido_teste;

SELECT fn_calcular_taxa_servico(150.00) AS taxa_150,   -- 10%  -> 15.00
       fn_calcular_taxa_servico(200.00) AS taxa_200,   -- 10%  -> 20.00
       fn_calcular_taxa_servico(500.00) AS taxa_500,   --  8%  -> 40.00
       fn_lotacao_percentual_evento(1)  AS lotacao_evento_1;