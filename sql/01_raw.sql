-- =====================================================================
-- 01_raw.sql  |  Camada RAW: os CSVs exatamente como vieram
-- ---------------------------------------------------------------------
-- Tudo entra como TEXT. Por quê: se eu tipar na carga e um valor vier
-- fora do padrão (a base tem "?" no lugar de números, por exemplo), o
-- COPY inteiro falha e eu perco a linha sem saber o motivo. Carregando
-- como texto, a carga nunca quebra e a conversão vira uma etapa visível
-- e testável na camada seguinte.
-- A carga dos arquivos (COPY) é feita pelo script etl/carregar.py.
-- =====================================================================

DROP SCHEMA IF EXISTS raw CASCADE;
CREATE SCHEMA raw;

CREATE TABLE raw.district (
    a1 TEXT, a2 TEXT, a3 TEXT, a4 TEXT, a5 TEXT, a6 TEXT, a7 TEXT, a8 TEXT,
    a9 TEXT, a10 TEXT, a11 TEXT, a12 TEXT, a13 TEXT, a14 TEXT, a15 TEXT, a16 TEXT
);
CREATE TABLE raw.account (account_id TEXT, district_id TEXT, frequency TEXT, date TEXT);
CREATE TABLE raw.client  (client_id TEXT, birth_number TEXT, district_id TEXT);
CREATE TABLE raw.disp    (disp_id TEXT, client_id TEXT, account_id TEXT, type TEXT);
CREATE TABLE raw.loan    (loan_id TEXT, account_id TEXT, date TEXT, amount TEXT,
                          duration TEXT, payments TEXT, status TEXT);
CREATE TABLE raw.card    (card_id TEXT, disp_id TEXT, type TEXT, issued TEXT);
CREATE TABLE raw.orders  (order_id TEXT, account_id TEXT, bank_to TEXT, account_to TEXT,
                          amount TEXT, k_symbol TEXT);
CREATE TABLE raw.trans   (trans_id TEXT, account_id TEXT, date TEXT, type TEXT, operation TEXT,
                          amount TEXT, balance TEXT, k_symbol TEXT, bank TEXT, account TEXT);
