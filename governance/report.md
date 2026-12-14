# Governance weak points

Generated daily by the governance agent's rebuild job from metadata only (access, schemas, lineage, specs); don't edit it by hand.

## High (15)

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

## Medium (4)

- gold `atlantean-land-415108.sales.stock_cover_alerts` has no data quality check in a catalog
- the quality check `sku/uniqueness_expectation/uniqueness` (unique) fails on gold `atlantean-land-415108.sales.dim_product.sku`, last run 2026-12-14T14:44:19.732796970Z [dataplex-dev]; a person closed issue #63 as completed on 2026-12-14; the check failed again on 2026-12-14, after that
- the scanner `macie-dev` doesn't profile `897729105732`, so nothing says where its personal data is
- the scanner `sdp-dev` couldn't read its columns profiles for `atlantean-land-415108`, so they are not checked
