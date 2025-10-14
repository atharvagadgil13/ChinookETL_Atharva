USE DATABASE CHINOOK_WKSP;
USE SCHEMA DW;
USE WAREHOUSE WH_XS;
ALTER TABLE DW.CUSTOMER_DIM
  ADD COLUMN IF NOT EXISTS CUSTOMER_HASH VARCHAR(128);
UPDATE DW.CUSTOMER_DIM d
SET CUSTOMER_HASH = SHA2_HEX(
  CONCAT(
    NVL(d.FIRST_NAME,'~'),'|', NVL(d.LAST_NAME,'~'),'|', NVL(d.COMPANY_NAME,'~'),'|',
    NVL(d.CITY,'~'),'|', NVL(d.STATE,'~'),'|', NVL(d.COUNTRY,'~'),'|',
    NVL(d.ZIP_CODE,'~'),'|', NVL(TO_VARCHAR(d.EMPLOYEE_ID),'~')
  ), 256
);
MERGE INTO DW.CUSTOMER_DIM d
USING (
  SELECT
    c.CustomerId,
    c.FirstName,
    c.LastName,
    c.Company,
    c.City,
    c.State,
    c.Country,
    c.PostalCode,
    c.SupportRepId,
    -- HASH of the business columns we care about (null-safe and order-stable)
    SHA2_HEX(
      CONCAT(
        NVL(c.FirstName,'~'),'|', NVL(c.LastName,'~'),'|', NVL(c.Company,'~'),'|',
        NVL(c.City,'~'),'|', NVL(c.State,'~'),'|', NVL(c.Country,'~'),'|',
        NVL(c.PostalCode,'~'),'|', NVL(TO_VARCHAR(c.SupportRepId),'~')
      ), 256
    ) AS NEW_HASH
  FROM STAGE.CUSTOMER c
) s
ON d.CUSTOMER_ID = s.CustomerId

WHEN MATCHED AND NVL(d.CUSTOMER_HASH,'!') <> s.NEW_HASH THEN
  UPDATE SET
    d.FIRST_NAME         = s.FirstName,
    d.LAST_NAME          = s.LastName,
    d.COMPANY_NAME       = s.Company,
    d.CITY               = s.City,
    d.STATE              = s.State,
    d.COUNTRY            = s.Country,
    d.ZIP_CODE           = s.PostalCode,
    d.EMPLOYEE_ID        = s.SupportRepId,
    d.SOURCE_ID          = 'ADF',
    d.CUSTOMER_HASH      = s.NEW_HASH,
    d.DATE_TO_WAREHOUSE  = CURRENT_TIMESTAMP()

WHEN NOT MATCHED THEN
  INSERT (
    CUSTOMER_KEY, CUSTOMER_ID,
    FIRST_NAME, LAST_NAME, COMPANY_NAME, CITY, STATE, COUNTRY, ZIP_CODE,
    EMPLOYEE_ID, IS_ACTIVE, SOURCE_ID, CUSTOMER_HASH, DATE_TO_WAREHOUSE
  )
  VALUES (
    DW.CUSTOMER_DIM_SEQ.NEXTVAL, s.CustomerId,
    s.FirstName, s.LastName, s.Company, s.City, s.State, s.Country, s.PostalCode,
    s.SupportRepId, 'Y', 'ADF', s.NEW_HASH, CURRENT_TIMESTAMP()
  );


  MERGE INTO DW.SALES_FACT f
USING (
  SELECT
    i.InvoiceId,
    cd.CUSTOMER_KEY,
    dd.DATE_KEY     AS DATE_DIM_KEY,
    i.Total         AS TOTAL_SALE_AMT
  FROM STAGE.INVOICE i
  JOIN DW.CUSTOMER_DIM cd
    ON cd.CUSTOMER_ID = i.CustomerId
  JOIN DW.DATE_DIM dd
    ON dd.FULL_DATE = CAST(i.InvoiceDate AS DATE)  -- align to date
) s
ON f.INVOICE_ID = s.InvoiceId   -- use your preferred natural key(s)

WHEN MATCHED THEN
  UPDATE SET
    f.CUSTOMER_KEY       = s.CUSTOMER_KEY,
    f.DATE_DIM_KEY       = s.DATE_DIM_KEY,
    f.TOTAL_SALE_AMT     = s.TOTAL_SALE_AMT,
    f.SOURCE_ID          = 1,
    f.DATE_TO_WAREHOUSE  = CURRENT_TIMESTAMP()

WHEN NOT MATCHED THEN
  INSERT (SALES_KEY, CUSTOMER_KEY, INVOICE_ID, DATE_DIM_KEY, TOTAL_SALE_AMT, SOURCE_ID, DATE_TO_WAREHOUSE)
  VALUES (DW.SALES_FACT_SEQ.NEXTVAL, s.CUSTOMER_KEY, s.InvoiceId, s.DATE_DIM_KEY, s.TOTAL_SALE_AMT, 1, CURRENT_TIMESTAMP());