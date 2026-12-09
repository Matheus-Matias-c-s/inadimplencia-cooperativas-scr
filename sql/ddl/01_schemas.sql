-- =============================================================================
-- 01_schemas.sql
-- Camadas do data warehouse:
--   staging : cópia fiel dos CSVs do SCR.data, tudo como texto (nada se perde na carga)
--   dw      : modelo estrela tipado, que o Power BI e as análises consultam
-- =============================================================================
CREATE SCHEMA IF NOT EXISTS staging;
CREATE SCHEMA IF NOT EXISTS dw;
