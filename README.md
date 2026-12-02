# Plataforma de Gestão de Eventos e Ingressos

## Integrantes do Grupo
- Joyce de Souza Ramos (RGM: 11261103606)
- Leonardo Fernandes (RGM: 11261106360)
- Miguel Capaccioli Ragoy (RGM:11261103507)
- Samuel Souza Malta (RGM: 11261103499)

## Ambiente Utilizado
- SGBD: MySQL 8.0.46
- Ferramenta: MySQL Workbench / DBeaver

## Ordem de Execução dos Scripts
1. Executar `01_ddl_estrutura.sql` para criar o schema e tabelas.
2. Executar `02_dml_carga.sql` para popular os dados iniciais.
3. Executar `03_objetos_prog.sql` para criar Views, Functions, Procedures e Triggers.
4. Executar `04_dql_consultas.sql` para visualizar os relatórios analíticos.
5. (Opcional) Executar `05_dtl_testes.sql` para testar transações, procedures e triggers.

## Justificativa dos Índices Criados
- `idx_evento_data_status`: criado nas colunas `(data_inicio, status)` da tabela `evento` para acelerar buscas de eventos futuros ativos na tela inicial e consultas que filtram eventos por data e status.
- `idx_pedido_participante`: criado na coluna `id_participante` da tabela `pedido` para otimizar o histórico de compras do usuário e consultas que buscam pedidos vinculados a participantes.