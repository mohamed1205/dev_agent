# Governance weak points

Generated daily by the governance agent's rebuild job from metadata only (access, schemas, lineage, specs); don't edit it by hand.

## High (28)

- PHONE_NUMBER found in gold `atlantean-land-415108.sales.daily_branch_margin.contact_phone`, which the business rule `customer-phone-not-in-gold-or-exports` says must not reach it
- PHONE_NUMBER found in staging `atlantean-land-415108.stg_pos.pos_transactions.customer_phone`, which the business rule `customer-phone-not-in-staging` says must not reach it
- `atlantean-land-415108.raw_pos.inventory.branch_code` is classified personal in the catalog, but has no policy tag, so nothing limits who reads it
- `atlantean-land-415108.raw_pos.pos_transactions.branch_code` is classified personal in the catalog, but has no policy tag, so nothing limits who reads it
- `atlantean-land-415108.raw_pos.pos_transactions.customer_phone` is classified personal in the catalog, but has no policy tag, so nothing limits who reads it
- `atlantean-land-415108.raw_pos.pos_transactions.transaction_id` is classified personal in the catalog, but has no policy tag, so nothing limits who reads it
- `atlantean-land-415108.sales.daily_branch_margin.branch_code` is classified personal in the catalog, but has no policy tag, so nothing limits who reads it
- `atlantean-land-415108.sales.daily_branch_margin.contact_phone` is classified personal in the catalog, but has no policy tag, so nothing limits who reads it
- `atlantean-land-415108.sales.stock_cover_alerts.branch_code` is classified personal in the catalog, but has no policy tag, so nothing limits who reads it
- `atlantean-land-415108.stg_pos.inventory.branch_code` is classified personal in the catalog, but has no policy tag, so nothing limits who reads it
- `atlantean-land-415108.stg_pos.pos_transactions.branch_code` is classified personal in the catalog, but has no policy tag, so nothing limits who reads it
- `atlantean-land-415108.stg_pos.pos_transactions.customer_phone` is classified personal in the catalog, but has no policy tag, so nothing limits who reads it
- `atlantean-land-415108.stg_pos.pos_transactions.transaction_id` is classified personal in the catalog, but has no policy tag, so nothing limits who reads it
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

## Medium (11)

- gold `atlantean-land-415108.sales.stock_cover_alerts` has no data quality check in a catalog
- the glossary says `atlantean-land-415108.raw_pos.inventory.branch_code` is internal, but a scanner found PERSON_NAME in it (personal) [bigquery-dev]
- the glossary says `atlantean-land-415108.raw_pos.pos_transactions.branch_code` is internal, but a scanner found PERSON_NAME in it (personal) [bigquery-dev]
- the glossary says `atlantean-land-415108.raw_pos.pos_transactions.transaction_id` is internal, but a scanner found PERSON_NAME in it (personal) [bigquery-dev]
- the glossary says `atlantean-land-415108.sales.daily_branch_margin.branch_code` is internal, but a scanner found PERSON_NAME in it (personal) [bigquery-dev]
- the glossary says `atlantean-land-415108.sales.stock_cover_alerts.branch_code` is internal, but a scanner found PERSON_NAME in it (personal) [bigquery-dev]
- the glossary says `atlantean-land-415108.stg_pos.inventory.branch_code` is internal, but a scanner found PERSON_NAME in it (personal) [bigquery-dev]
- the glossary says `atlantean-land-415108.stg_pos.pos_transactions.branch_code` is internal, but a scanner found PERSON_NAME in it (personal) [bigquery-dev]
- the glossary says `atlantean-land-415108.stg_pos.pos_transactions.transaction_id` is internal, but a scanner found PERSON_NAME in it (personal) [bigquery-dev]
- the quality check `sku/uniqueness_expectation/uniqueness` (unique) fails on gold `atlantean-land-415108.sales.dim_product.sku`, last run 2026-12-14T14:44:19.732796970Z [dataplex-dev]; a person closed issue #63 as completed on 2026-12-14; the check failed again on 2026-12-14, after that
- the scanner `macie-dev` doesn't profile `897729105732`, so nothing says where its personal data is

## Read, reaching no data

- `897729105732`: 3 principals whose account-level roles were read reach no data, so the access review doesn't list them; among them the agents' identity role:arn:aws:iam::897729105732:role/maint-agent
- `atlantean-land-415108`: 10 principals whose account-level roles were read reach no data, so the access review doesn't list them; among them the agents' identity serviceAccount:maint-agent@atlantean-land-415108.iam.gserviceaccount.com and the detector's identity serviceAccount:maint-detector@atlantean-land-415108.iam.gserviceaccount.com
