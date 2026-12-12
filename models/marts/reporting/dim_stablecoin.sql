-- Stablecoin dimension for Power BI, joins to stablecoin_activity_per_day on token_address

select
    lower(contract_address) as token_address,
    symbol,
    type,
    decimals
from {{ ref('stablecoins') }}
