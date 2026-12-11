USE museutrezemaio2;

-- PROPOSTA 1 : CHECK - impedir valores invalidos

-- SITUACAO IDENTIFICADA: eh possivel botar valores negativos ou sem sentido em certos itens 

UPDATE item_acervo SET numero_paginas = -10 WHERE id_item_acervo = 1;
SELECT * FROM item_acervo; -- 1: id_item_acervo 1 tera qtde de paginas = -10

UPDATE revista SET mes = 15 WHERE id_item_acervo = 501;
select * from revista; -- 2: revista (id_item_acervo 501) ficara com mes 15

UPDATE revista SET ano = -1000 WHERE id_item_acervo = 501;
select * from revista; -- 3: revista (id_item_acervo 501) ficara com ano -1000

-- SOLUCAO / IMPLEMENTACAO : adicionar cheks para fazer as restricoes 

/* OBS: antes de adicionar os CHECKs, os valores utilizados nos testes foram restaurados para
valores validos. As restricoes vao a impedir tanto a insercao quanto a atualizacao de 
registros com valores invalidos. */
UPDATE item_acervo SET numero_paginas = 100 WHERE id_item_acervo = 1;
UPDATE revista SET mes = 12 WHERE id_item_acervo = 501;
UPDATE revista SET ano = 2000 WHERE id_item_acervo = 501;

ALTER TABLE item_acervo
ADD CONSTRAINT chk_numero_paginas
CHECK (numero_paginas > 0);

ALTER TABLE revista
ADD CONSTRAINT chk_mes
CHECK (mes BETWEEN 1 AND 12);

ALTER TABLE revista
ADD CONSTRAINT chk_ano
CHECK (ano > 0);

-- VALIDACAO

UPDATE item_acervo SET numero_paginas = -10 WHERE id_item_acervo = 1;
UPDATE revista SET mes = 13 WHERE id_item_acervo = 502;
UPDATE revista SET ano = -1000 WHERE id_item_acervo = 501;

-- Agora nao eh mais possivel inserir esses valores invalidos

-- PROPOSTA 2 - VIEW - catalogo do acervo

/* SITUACAO IDENTIFICADA: como o banco organiza os materiais em diferentes tabelas, com as infos
gerais em item_acervo e as especificas nas tabelas Livro, Revista e Jornal, fazer consultas com 
diferentes tipos d materiais em uma lista so pode ser mais chato. */

/* SOLUCAO PROPOSTA: criar uma view que tenha as infos gerais da tabela item_acervo e o nome 
da editora, assim, da pra consultar os materiais do acervo em um unica lista. */

CREATE OR REPLACE VIEW vw_catalogo_acervo AS
SELECT
    ia.id_item_acervo,
    ia.titulo,
    ia.subtitulo,
    ia.tipo,
    ia.status,
    ia.idioma,
    ia.numero_paginas,
    ia.localizacao_acervo,
    e.nome AS editora
FROM item_acervo ia
LEFT JOIN editora e
ON ia.id_editora = e.id_editora;

-- EXECUCAO
SELECT * FROM vw_catalogo_acervo;

-- Tambem da pra filtar os resultados (Livro, Revista ou Jornal)
SELECT * FROM vw_catalogo_acervo
WHERE tipo = 'Livro';

-- PROPOSTA 3 : TRIGGER - historico de alteracoes

/* SITUACAO IDENTIFICADA: a tabela item_acervo tem informacoes importantes sobre os materiais do
museu, porem nao ha nada para registrar alteracoes em seus campo. */

/* SOLUCAO PROPOSTA: criar uma tabela chamada log_item_acervo para guardar as mudancas feitas no 
status e na localizacao dos matereias. Depois, criar um trigger que eh ativado depois de alteracoes
feitas na tabela item_acervo. */

-- CRIACAO DA TABELA

CREATE TABLE log_item_acervo (
    id_historico INT AUTO_INCREMENT PRIMARY KEY,
    id_item_acervo INT NOT NULL,
    status_anterior VARCHAR(255),
    status_novo VARCHAR(255),
    localizacao_anterior VARCHAR(255),
    localizacao_nova VARCHAR(255),
    data_hora DATETIME DEFAULT CURRENT_TIMESTAMP,

    FOREIGN KEY (id_item_acervo)
    REFERENCES item_acervo(id_item_acervo)
);

-- CRIACAO DO TRIGGER

DELIMITER $$

CREATE TRIGGER trg_for_novo_status_loc_item_acervo
AFTER UPDATE ON item_acervo
FOR EACH ROW
BEGIN
    IF OLD.status <> NEW.status -- -- verifica se o status anterior eh diferente do novo
       OR OLD.localizacao_acervo <> NEW.localizacao_acervo -- -- verifica se a loc anterior eh diferente da nova
    THEN
        INSERT INTO log_item_acervo (
            id_item_acervo,
            status_anterior,
            status_novo,
            localizacao_anterior,
            localizacao_nova
        )
        VALUES (
            OLD.id_item_acervo,
            OLD.status,
            NEW.status,
            OLD.localizacao_acervo,
            NEW.localizacao_acervo
        );
    END IF;
END$$

DELIMITER ;

-- VALIDACAO

-- Consulta de um item
SELECT * FROM item_acervo WHERE id_item_acervo = 1;
-- '1', ?, 'Trajetórias do Povo Negro: material do acervo do Museu Treze de Maio.', 'Espanhol', 'Biblioteca', NULL, '100', 'Ativo', NULL, 'Livro', 'Trajetórias do Povo Negro', '0', '13'

-- Alteracao da localizacao
UPDATE item_acervo
SET localizacao_acervo = 'Novo local'
WHERE id_item_acervo = 3;

-- Consultar o log
SELECT * FROM log_item_acervo
WHERE id_item_acervo = 1; -- somente para o id i

select * from log_item_acervo -- log da tabela inteira

-- Confirmar mudanca
SELECT * FROM item_acervo WHERE id_item_acervo = 1;