-- =====================================================================
-- 02_dml_carga.sql
-- Povoamento inicial. Datas relativas a CURDATE()/NOW() para que os
-- lotes continuem "em período de venda" quando o script for executado.
-- Observação: este script roda ANTES das triggers/functions (03), por
-- isso estoque, totais e taxas são calculados ao final por UPDATEs.
-- =====================================================================
SET NAMES utf8mb4;
USE bd_eventos;

-- ---------------------------------------------------------------------
-- ORGANIZADORES
-- ---------------------------------------------------------------------
INSERT INTO organizador (id_organizador, tipo_pessoa, nome_razao_social, cpf_cnpj, email, telefone) VALUES
(1,'PJ','Vibe Produções e Eventos LTDA','12345678000190','contato@vibeeventos.com.br','1133334444'),
(2,'PJ','Núcleo de Extensão Universitária','98765432000110','extensao@nucleoedu.org.br','1147001122'),
(3,'PF','Mariana Alves Costa','12345678909','mariana.costa@email.com','11988887777'),
(4,'PJ','Arena Esportes Brasil ME','45678912000155','eventos@arenaesportes.com.br','1147556600');

-- ---------------------------------------------------------------------
-- LOCAIS
-- ---------------------------------------------------------------------
INSERT INTO local_evento (id_local, nome, logradouro, numero, complemento, bairro, cidade, uf, cep, capacidade_maxima) VALUES
(1,'Vibe Hall','Avenida Paulista','1578',NULL,'Bela Vista','São Paulo','SP','01310200',1200),
(2,'Auditório Central','Avenida Cândido Xavier','200','Bloco A','Centro','Mogi das Cruzes','SP','08780911',400),
(3,'Arena Mogi','Rua das Palmeiras','500',NULL,'Vila Oliveira','Mogi das Cruzes','SP','08710000',3000),
(4,'Teatro Municipal Alfa','Rua XV de Novembro','300',NULL,'Centro','Campinas','SP','13010000',600),
(5,'Centro de Convenções Horizonte','Avenida Brasil','2000','Pavilhão 2','Penha','Rio de Janeiro','RJ','20000000',1500);

-- ---------------------------------------------------------------------
-- EVENTOS (10)
-- ---------------------------------------------------------------------
INSERT INTO evento (id_evento, id_organizador, id_local, titulo, descricao, categoria, data_inicio, data_fim, status) VALUES
(1,1,3,'Festival Vibe Rock','Festival de rock com bandas nacionais em dois palcos.','Show',
   TIMESTAMP(CURDATE() + INTERVAL 45 DAY,'16:00:00'),TIMESTAMP(CURDATE() + INTERVAL 45 DAY,'23:59:00'),'Agendado'),
(2,1,1,'Noite do Samba','Roda de samba com convidados especiais.','Show',
   TIMESTAMP(CURDATE() + INTERVAL 20 DAY,'20:00:00'),TIMESTAMP(CURDATE() + INTERVAL 21 DAY,'01:00:00'),'Agendado'),
(3,2,2,'Workshop de Banco de Dados Relacional','Modelagem, SQL e programação no SGBD.','Workshop',
   TIMESTAMP(CURDATE() + INTERVAL 10 DAY,'09:00:00'),TIMESTAMP(CURDATE() + INTERVAL 10 DAY,'17:00:00'),'Agendado'),
(4,2,2,'Palestra: Inteligência Artificial na Educação','Impactos da IA no ensino superior.','Palestra',
   TIMESTAMP(CURDATE() + INTERVAL 5 DAY,'19:00:00'),TIMESTAMP(CURDATE() + INTERVAL 5 DAY,'21:30:00'),'Agendado'),
(5,4,3,'Maratona Mogi 10K','Corrida de rua de 10 km com kit do atleta.','Esporte',
   TIMESTAMP(CURDATE() + INTERVAL 60 DAY,'06:00:00'),TIMESTAMP(CURDATE() + INTERVAL 60 DAY,'11:00:00'),'Agendado'),
(6,4,5,'Copa Universitária de Futsal','Final do campeonato interuniversitário.','Esporte',
   TIMESTAMP(CURDATE() - INTERVAL 15 DAY,'14:00:00'),TIMESTAMP(CURDATE() - INTERVAL 15 DAY,'20:00:00'),'Encerrado'),
(7,3,4,'Workshop de Fotografia','Imersão de dois dias em fotografia de retrato.','Workshop',
   TIMESTAMP(CURDATE() - INTERVAL 1 DAY,'09:00:00'),TIMESTAMP(CURDATE() + INTERVAL 1 DAY,'18:00:00'),'Em Andamento'),
(8,3,4,'Stand-up Comedy Night','Noite de humor com cinco comediantes.','Show',
   TIMESTAMP(CURDATE() + INTERVAL 30 DAY,'21:00:00'),TIMESTAMP(CURDATE() + INTERVAL 30 DAY,'23:30:00'),'Agendado'),
(9,2,5,'Congresso de Tecnologia TechMogi','Três dias de palestras e networking.','Palestra',
   TIMESTAMP(CURDATE() + INTERVAL 90 DAY,'08:00:00'),TIMESTAMP(CURDATE() + INTERVAL 92 DAY,'18:00:00'),'Agendado'),
(10,1,1,'Show Acústico Exclusivo','Show cancelado por indisponibilidade do artista.','Show',
   TIMESTAMP(CURDATE() + INTERVAL 25 DAY,'21:00:00'),TIMESTAMP(CURDATE() + INTERVAL 25 DAY,'23:30:00'),'Cancelado');

-- ---------------------------------------------------------------------
-- LOTES (qtd_disponivel inicia = qtd_total; ajustada ao final)
-- Soma dos lotes de cada evento <= capacidade do local.
-- ---------------------------------------------------------------------
INSERT INTO lote (id_lote, id_evento, nome, preco_unitario, qtd_total, qtd_disponivel, venda_inicio, venda_fim) VALUES
(1 ,1,'1º Lote Pista',   120.00,1000,1000,NOW() - INTERVAL 30 DAY,NOW() + INTERVAL 20 DAY),
(2 ,1,'2º Lote Pista',   150.00,1000,1000,NOW() - INTERVAL 5 DAY ,NOW() + INTERVAL 40 DAY),
(3 ,1,'Lote VIP',        350.00, 500, 500,NOW() - INTERVAL 30 DAY,NOW() + INTERVAL 44 DAY),
(4 ,1,'Meia-Entrada',     60.00, 400, 400,NOW() - INTERVAL 30 DAY,NOW() + INTERVAL 44 DAY),
(5 ,2,'Pista',            80.00, 600, 600,NOW() - INTERVAL 15 DAY,NOW() + INTERVAL 19 DAY),
(6 ,2,'Camarote',        220.00, 200, 200,NOW() - INTERVAL 15 DAY,NOW() + INTERVAL 19 DAY),
(7 ,2,'Meia-Entrada',     40.00, 300, 300,NOW() - INTERVAL 15 DAY,NOW() + INTERVAL 19 DAY),
(8 ,3,'Estudante',        30.00, 150, 150,NOW() - INTERVAL 20 DAY,NOW() + INTERVAL  9 DAY),
(9 ,3,'Profissional',     90.00, 200, 200,NOW() - INTERVAL 20 DAY,NOW() + INTERVAL  9 DAY),
(10,4,'Lote Único',       20.00, 300, 300,NOW() - INTERVAL 10 DAY,NOW() + INTERVAL  4 DAY),
(11,5,'Kit Básico',       95.00,1500,1500,NOW() - INTERVAL 20 DAY,NOW() + INTERVAL 55 DAY),
(12,5,'Kit Premium',     180.00, 500, 500,NOW() - INTERVAL 20 DAY,NOW() + INTERVAL 55 DAY),
(13,6,'Arquibancada',     25.00, 800, 800,NOW() - INTERVAL 40 DAY,NOW() - INTERVAL 16 DAY),
(14,6,'Meia-Entrada',     12.50, 400, 400,NOW() - INTERVAL 40 DAY,NOW() - INTERVAL 16 DAY),
(15,7,'Vaga Única',      250.00,  40,  40,NOW() - INTERVAL 20 DAY,NOW() + INTERVAL  1 DAY),
(16,8,'Plateia',          70.00, 350, 350,NOW() - INTERVAL 10 DAY,NOW() + INTERVAL 29 DAY),
(17,8,'Meia-Entrada',     35.00, 150, 150,NOW() - INTERVAL 10 DAY,NOW() + INTERVAL 29 DAY),
(18,9,'Early Bird',      150.00, 500, 500,NOW() + INTERVAL 10 DAY,NOW() + INTERVAL 80 DAY),
(19,10,'Pista',          100.00, 300, 300,NOW() - INTERVAL 10 DAY,NOW() + INTERVAL 24 DAY);

-- ---------------------------------------------------------------------
-- PARTICIPANTES (13)
-- ---------------------------------------------------------------------
INSERT INTO participante (id_participante, nome, cpf, email, telefone, data_cadastro) VALUES
(1 ,'Ana Beatriz Souza'     ,'11122233344','ana.souza@email.com'      ,'11991110001',NOW() - INTERVAL 120 DAY),
(2 ,'Bruno Henrique Lima'   ,'22233344455','bruno.lima@email.com'     ,'11991110002',NOW() - INTERVAL 110 DAY),
(3 ,'Carla Fernandes'       ,'33344455566','carla.fernandes@email.com','11991110003',NOW() - INTERVAL 100 DAY),
(4 ,'Diego Martins'         ,'44455566677','diego.martins@email.com'  ,'11991110004',NOW() -  INTERVAL 90 DAY),
(5 ,'Eduarda Ribeiro'       ,'55566677788','eduarda.ribeiro@email.com',NULL         ,NOW() -  INTERVAL 80 DAY),
(6 ,'Felipe Andrade'        ,'66677788899','felipe.andrade@email.com' ,'11991110006',NOW() -  INTERVAL 70 DAY),
(7 ,'Gabriela Torres'       ,'77788899900','gabriela.torres@email.com','11991110007',NOW() -  INTERVAL 60 DAY),
(8 ,'Henrique Pacheco'      ,'88899900011','henrique.pacheco@email.com','11991110008',NOW() - INTERVAL 50 DAY),
(9 ,'Isabela Carvalho'      ,'99900011122','isabela.carvalho@email.com','11991110009',NOW() - INTERVAL 45 DAY),
(10,'João Pedro Nogueira'   ,'10120230340','joao.nogueira@email.com' ,'11991110010',NOW() -  INTERVAL 40 DAY),
(11,'Karina Moreira'        ,'20230340450','karina.moreira@email.com','11991110011',NOW() -  INTERVAL 30 DAY),
(12,'Lucas Oliveira'        ,'30340450560','lucas.oliveira@email.com','11991110012',NOW() -  INTERVAL 20 DAY),
(13,'Marcela Duarte'        ,'40450560670','marcela.duarte@email.com',NULL         ,NOW() -  INTERVAL 10 DAY);

-- ---------------------------------------------------------------------
-- PEDIDOS (14) - valor_total/taxa ajustados ao final
-- ---------------------------------------------------------------------
INSERT INTO pedido (id_pedido, id_participante, data_pedido, status) VALUES
(1 , 1,NOW() - INTERVAL 20 DAY,'Pago'),
(2 , 2,NOW() - INTERVAL 18 DAY,'Pago'),
(3 , 3,NOW() - INTERVAL 15 DAY,'Pago'),
(4 , 4,NOW() - INTERVAL 12 DAY,'Pago'),
(5 , 5,NOW() - INTERVAL  9 DAY,'Cancelado'),
(6 , 6,NOW() - INTERVAL  9 DAY,'Pago'),
(7 , 7,NOW() - INTERVAL  8 DAY,'Pendente'),
(8 , 8,NOW() - INTERVAL 35 DAY,'Pago'),
(9 , 9,NOW() - INTERVAL  6 DAY,'Pago'),
(10,10,NOW() - INTERVAL  5 DAY,'Estornado'),
(11, 1,NOW() - INTERVAL  4 DAY,'Pago'),
(12, 2,NOW() - INTERVAL  3 DAY,'Pago'),
(13, 3,NOW() - INTERVAL  2 DAY,'Pendente'),
(14,11,NOW() - INTERVAL  1 DAY,'Pago');

-- ---------------------------------------------------------------------
-- ITENS DOS PEDIDOS (21) - preco_unitario = preço do lote na compra
-- ---------------------------------------------------------------------
INSERT INTO item_pedido (id_pedido, id_lote, quantidade, preco_unitario) VALUES
(1 , 1,2,120.00),(1 , 3,1,350.00),
(2 , 2,4,150.00),
(3 , 5,2, 80.00),
(4 , 8,2, 30.00),(4 , 9,1, 90.00),
(5 ,16,2, 70.00),
(6 ,11,1, 95.00),(6 ,12,1,180.00),
(7 , 6,2,220.00),
(8 ,13,5, 25.00),(8 ,14,2, 12.50),
(9 ,10,3, 20.00),
(10,15,1,250.00),
(11,16,2, 70.00),(11,17,1, 35.00),
(12, 5,1, 80.00),(12, 7,2, 40.00),
(13, 4,2, 60.00),
(14, 1,1,120.00),(14,10,2, 20.00);

-- ---------------------------------------------------------------------
-- Ajustes finais (equivalem ao que as rotinas do script 03 fazem)
-- ---------------------------------------------------------------------
-- valor_total = soma dos itens; taxa: 10% até R$ 200,00 e 8% acima
UPDATE pedido p
   SET p.valor_total = COALESCE((SELECT SUM(ip.quantidade * ip.preco_unitario)
                                   FROM item_pedido ip WHERE ip.id_pedido = p.id_pedido), 0);
UPDATE pedido
   SET taxa_servico = ROUND(valor_total * IF(valor_total <= 200, 0.10, 0.08), 2);

-- Pagamentos dos pedidos que foram pagos (inclui o estornado, pago antes do estorno)
INSERT INTO pagamento (id_pedido, metodo, data_confirmacao, valor_liquidado)
SELECT p.id_pedido,
       CASE p.id_pedido WHEN 1 THEN 'PIX'  WHEN 2 THEN 'Cartão de Crédito' WHEN 3 THEN 'PIX'
                        WHEN 4 THEN 'Boleto' WHEN 6 THEN 'Cartão de Crédito' WHEN 8 THEN 'PIX'
                        WHEN 9 THEN 'PIX'   WHEN 10 THEN 'Cartão de Crédito' WHEN 11 THEN 'Cartão de Crédito'
                        WHEN 12 THEN 'PIX'  WHEN 14 THEN 'Boleto' END,
       p.data_pedido + INTERVAL 10 MINUTE,
       p.valor_total - p.taxa_servico
  FROM pedido p
 WHERE p.id_pedido IN (1,2,3,4,6,8,9,10,11,12,14);

-- Estoque: total - ingressos em pedidos Pendente/Pago
UPDATE lote l
   SET l.qtd_disponivel = l.qtd_total - COALESCE((
         SELECT SUM(ip.quantidade)
           FROM item_pedido ip JOIN pedido p ON p.id_pedido = ip.id_pedido
          WHERE ip.id_lote = l.id_lote AND p.status IN ('Pendente','Pago')), 0);

-- ---------------------------------------------------------------------
-- COMANDOS DE DEMONSTRAÇÃO (comentados) - integridade referencial
-- ---------------------------------------------------------------------
-- UPDATE 1: altera o preço de um lote (dispara trg_auditoria_preco_lote
--           e grava registro em log_alteracao_preco; exige script 03).
-- UPDATE lote SET preco_unitario = 130.00 WHERE id_lote = 1;

-- UPDATE 2: cancela um evento (ON UPDATE CASCADE preserva os vínculos).
-- UPDATE evento SET status = 'Cancelado' WHERE id_evento = 4;

-- DELETE 1: FALHA por integridade referencial (organizador possui eventos;
--           FK com ON DELETE RESTRICT -> erro 1451).
-- DELETE FROM organizador WHERE id_organizador = 1;

-- DELETE 2: SUCESSO, pois o participante 13 não possui pedidos.
-- DELETE FROM participante WHERE id_participante = 13;
