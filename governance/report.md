# Governance weak points

Generated daily by the governance agent's rebuild job from metadata only (access, schemas, lineage, specs); don't edit it by hand.

## High (18)

- PHONE_NUMBER found in gold `atlantean-land-415108.crm.customer_orders`, which the business rule `customer-phone-not-in-gold-or-exports` says must not reach it
- PHONE_NUMBER found in gold `atlantean-land-415108.sales.daily_branch_margin`, which the business rule `customer-phone-not-in-gold-or-exports` says must not reach it
- PHONE_NUMBER found in staging `atlantean-land-415108.stg_pos.pos_transactions`, which the business rule `customer-phone-not-in-staging` says must not reach it
- serviceAccount:537298433453-compute@developer.gserviceaccount.com has write access to `atlantean-land-415108.raw_pos` (default-grant; with personal or confidential data: `atlantean-land-415108.raw_pos.inventory`, `atlantean-land-415108.raw_pos.pos_transactions`) [bigquery-dev]
- serviceAccount:537298433453-compute@developer.gserviceaccount.com has write access to `atlantean-land-415108.sales` (default-grant; gold: `atlantean-land-415108.sales.daily_branch_margin`, `atlantean-land-415108.sales.dim_product`, `atlantean-land-415108.sales.stock_cover_alerts`) [bigquery-dev]
- serviceAccount:537298433453-compute@developer.gserviceaccount.com has write access to `atlantean-land-415108.stg_pos` (default-grant; with personal or confidential data: `atlantean-land-415108.stg_pos.inventory`, `atlantean-land-415108.stg_pos.pos_transactions`) [bigquery-dev]
- serviceAccount:537298433453@cloudservices.gserviceaccount.com has write access to `atlantean-land-415108.raw_pos` (default-grant; with personal or confidential data: `atlantean-land-415108.raw_pos.inventory`, `atlantean-land-415108.raw_pos.pos_transactions`) [bigquery-dev]
- serviceAccount:537298433453@cloudservices.gserviceaccount.com has write access to `atlantean-land-415108.sales` (default-grant; gold: `atlantean-land-415108.sales.daily_branch_margin`, `atlantean-land-415108.sales.dim_product`, `atlantean-land-415108.sales.stock_cover_alerts`) [bigquery-dev]
- serviceAccount:537298433453@cloudservices.gserviceaccount.com has write access to `atlantean-land-415108.stg_pos` (default-grant; with personal or confidential data: `atlantean-land-415108.stg_pos.inventory`, `atlantean-land-415108.stg_pos.pos_transactions`) [bigquery-dev]
- serviceAccount:atlantean-land-415108@appspot.gserviceaccount.com has write access to `atlantean-land-415108.raw_pos` (default-grant; with personal or confidential data: `atlantean-land-415108.raw_pos.inventory`, `atlantean-land-415108.raw_pos.pos_transactions`) [bigquery-dev]
- serviceAccount:atlantean-land-415108@appspot.gserviceaccount.com has write access to `atlantean-land-415108.sales` (default-grant; gold: `atlantean-land-415108.sales.daily_branch_margin`, `atlantean-land-415108.sales.dim_product`, `atlantean-land-415108.sales.stock_cover_alerts`) [bigquery-dev]
- serviceAccount:atlantean-land-415108@appspot.gserviceaccount.com has write access to `atlantean-land-415108.stg_pos` (default-grant; with personal or confidential data: `atlantean-land-415108.stg_pos.inventory`, `atlantean-land-415108.stg_pos.pos_transactions`) [bigquery-dev]
- serviceAccount:terrafor-dev@atlantean-land-415108.iam.gserviceaccount.com has admin access to `atlantean-land-415108.raw_pos` (default-grant; with personal or confidential data: `atlantean-land-415108.raw_pos.inventory`, `atlantean-land-415108.raw_pos.pos_transactions`) [bigquery-dev]
- serviceAccount:terrafor-dev@atlantean-land-415108.iam.gserviceaccount.com has admin access to `atlantean-land-415108.sales` (default-grant; gold: `atlantean-land-415108.sales.daily_branch_margin`, `atlantean-land-415108.sales.dim_product`, `atlantean-land-415108.sales.stock_cover_alerts`) [bigquery-dev]
- serviceAccount:terrafor-dev@atlantean-land-415108.iam.gserviceaccount.com has admin access to `atlantean-land-415108.stg_pos` (default-grant; with personal or confidential data: `atlantean-land-415108.stg_pos.inventory`, `atlantean-land-415108.stg_pos.pos_transactions`) [bigquery-dev]
- user:moustaf40m@gmail.com has admin access to `atlantean-land-415108.raw_pos` (default-grant; with personal or confidential data: `atlantean-land-415108.raw_pos.inventory`, `atlantean-land-415108.raw_pos.pos_transactions`) [bigquery-dev]
- user:moustaf40m@gmail.com has admin access to `atlantean-land-415108.sales` (default-grant; gold: `atlantean-land-415108.sales.daily_branch_margin`, `atlantean-land-415108.sales.dim_product`, `atlantean-land-415108.sales.stock_cover_alerts`) [bigquery-dev]
- user:moustaf40m@gmail.com has admin access to `atlantean-land-415108.stg_pos` (default-grant; with personal or confidential data: `atlantean-land-415108.stg_pos.inventory`, `atlantean-land-415108.stg_pos.pos_transactions`) [bigquery-dev]

## Medium (5)

- gold `atlantean-land-415108.sales.stock_cover_alerts` has no data quality check in a catalog
- the quality scan `sales-daily-branch-margin-dq` on `atlantean-land-415108.sales.daily_branch_margin` hasn't run since 2026-12-05 [dataplex-dev]
- the quality scan `sales-dim-product-dq` on `atlantean-land-415108.sales.dim_product` hasn't run since 2026-12-05 [dataplex-dev]
- the quality scan `stg-pos-pos-transactions-dq` on `atlantean-land-415108.stg_pos.pos_transactions` hasn't run since 2026-12-05 [dataplex-dev]
- the scanner `macie-dev` doesn't profile `897729105732`, so nothing says where its personal data is

## Low (2)

- the glossary names `atlantean-land-415108.raw_pos.pos_transactions.customer_phone` "Customer Phone Number", but the catalog links it to the term "Customer phone" [bigquery-dev]
- the glossary names `atlantean-land-415108.stg_pos.pos_transactions.customer_phone` "Customer Phone Number", but the catalog links it to the term "Customer phone" [bigquery-dev]
