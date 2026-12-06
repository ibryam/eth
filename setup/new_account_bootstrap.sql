-- Bootstrap for Snowflake account KNWSKJA-ET85587 (run in a Snowsight worksheet as ACCOUNTADMIN)

USE ROLE ACCOUNTADMIN;

-- 1. Key-pair auth: public key of C:/Users/Ibryam/rsa_key.p8
ALTER USER IBRYAM SET RSA_PUBLIC_KEY='MIIBIjANBgkqhkiG9w0BAQEFAAOCAQ8AMIIBCgKCAQEAz7LqbY9BOI9HPRcg7S/fHeOZCf9RbRtBXkVq+BNzVu4ZDziFBj0ZS496pKjZg9cB8TatXjWFW8I0ZNpmSfht+OtOyKduWcRg+vCymR9njPJtmRw0+ero6K/axarZL0HD5lKbmGHt9WugQAOg9u6V9LJGj5CbtTDDsgE27eOg2q6M404Hrth3iKm06kOmMYpSlZD0r+PxNbyv0GN9Mcb3Tb4CCz1KPB5TZ/nQ4T4tLzhQN0dIPaxvPhejxBp6FtjoOdCRM5QHCpJJVbs+P43axjWq+gmgL9aix3eCpjFFrdEBBMV4sH3+Ymla0EpwAhXTd+nEdvRfP34q7VCxNL1IKQIDAQAB';
-- RSA_PUBLIC_KEY_FP should be SHA256:Q8eyxyCZkjVcLnG14nGuqOSZK3Bk8Ci4ncwjiFqzO7U=
DESC USER IBRYAM;

-- 2. Objects referenced by profiles.yml, dbt_project.yml and model grants
ALTER WAREHOUSE COMPUTE_WH SET AUTO_SUSPEND = 60;
CREATE DATABASE IF NOT EXISTS DBT;
CREATE DATABASE IF NOT EXISTS CI;
CREATE DATABASE IF NOT EXISTS PROD;
CREATE DATABASE IF NOT EXISTS SEEDS;
CREATE DATABASE IF NOT EXISTS ETH;
CREATE SCHEMA IF NOT EXISTS ETH.ETH_SCHEMA;
CREATE ROLE IF NOT EXISTS TESTER;
CREATE ROLE IF NOT EXISTS BA;

-- 3. Raw data from the AWS Public Blockchain dataset (s3://aws-public-blockchain/v1.0/eth/)
USE WAREHOUSE COMPUTE_WH;
USE SCHEMA ETH.ETH_SCHEMA;

CREATE FILE FORMAT IF NOT EXISTS parquet_ff TYPE = PARQUET;
CREATE STAGE IF NOT EXISTS aws_eth
  URL = 's3://aws-public-blockchain/v1.0/eth/'
  FILE_FORMAT = parquet_ff;

CREATE TABLE IF NOT EXISTS transactions USING TEMPLATE (
  SELECT ARRAY_AGG(OBJECT_CONSTRUCT('COLUMN_NAME', UPPER(COLUMN_NAME), 'TYPE', TYPE, 'NULLABLE', NULLABLE)) FROM TABLE(INFER_SCHEMA(
    LOCATION => '@aws_eth/transactions/date=2026-11-01/', FILE_FORMAT => 'parquet_ff')));
CREATE TABLE IF NOT EXISTS token_transfers USING TEMPLATE (
  SELECT ARRAY_AGG(OBJECT_CONSTRUCT('COLUMN_NAME', UPPER(COLUMN_NAME), 'TYPE', TYPE, 'NULLABLE', NULLABLE)) FROM TABLE(INFER_SCHEMA(
    LOCATION => '@aws_eth/token_transfers/date=2026-11-01/', FILE_FORMAT => 'parquet_ff')));
CREATE TABLE IF NOT EXISTS contracts USING TEMPLATE (
  SELECT ARRAY_AGG(OBJECT_CONSTRUCT('COLUMN_NAME', UPPER(COLUMN_NAME), 'TYPE', TYPE, 'NULLABLE', NULLABLE)) FROM TABLE(INFER_SCHEMA(
    LOCATION => '@aws_eth/contracts/date=2026-11-01/', FILE_FORMAT => 'parquet_ff')));

-- Load window: November 2026 (~460 MB/day for transactions). Widen the date pattern to load more.
ALTER WAREHOUSE COMPUTE_WH SET WAREHOUSE_SIZE = 'SMALL';

COPY INTO transactions FROM @aws_eth/transactions/
  PATTERN = '.*date=2026-11-.*[.]parquet' MATCH_BY_COLUMN_NAME = CASE_INSENSITIVE;
COPY INTO token_transfers FROM @aws_eth/token_transfers/
  PATTERN = '.*date=2026-11-.*[.]parquet' MATCH_BY_COLUMN_NAME = CASE_INSENSITIVE;
COPY INTO contracts FROM @aws_eth/contracts/
  PATTERN = '.*date=2026-11-.*[.]parquet' MATCH_BY_COLUMN_NAME = CASE_INSENSITIVE;

-- Parquet stores DATE as text; models/contracts expect DATE
CREATE OR REPLACE TABLE transactions    COPY GRANTS AS SELECT * REPLACE (TO_DATE(date) AS date) FROM transactions;
CREATE OR REPLACE TABLE token_transfers COPY GRANTS AS SELECT * REPLACE (TO_DATE(date) AS date) FROM token_transfers;
CREATE OR REPLACE TABLE contracts       COPY GRANTS AS SELECT * REPLACE (TO_DATE(date) AS date) FROM contracts;

ALTER WAREHOUSE COMPUTE_WH SET WAREHOUSE_SIZE = 'XSMALL';

-- Declared in models/sources.yml
CREATE TABLE IF NOT EXISTS contracts_clone CLONE contracts;

-- 4. Sanity check
SELECT 'transactions' t, COUNT(*) n, MIN(date) mn, MAX(date) mx FROM transactions
UNION ALL SELECT 'token_transfers', COUNT(*), MIN(date), MAX(date) FROM token_transfers
UNION ALL SELECT 'contracts', COUNT(*), MIN(date), MAX(date) FROM contracts;
