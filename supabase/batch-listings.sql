alter table public.listings
  add column if not exists listing_type text not null default 'single',
  add column if not exists smallest_package_weight numeric,
  add column if not exists largest_package_weight numeric,
  add column if not exists package_weight_unit text;

alter table public.listings drop constraint if exists listings_unit_check;
alter table public.listings add constraint listings_unit_check check (unit in ('kg', 'tons', 'bags'));
alter table public.listings drop constraint if exists listings_listing_type_check;
alter table public.listings add constraint listings_listing_type_check
  check (listing_type in ('single', 'batch'));

alter table public.listings drop constraint if exists listings_package_weight_unit_check;
alter table public.listings add constraint listings_package_weight_unit_check
  check (package_weight_unit is null or package_weight_unit = 'kg');

alter table public.listings drop constraint if exists listings_batch_weights_check;
alter table public.listings add constraint listings_batch_weights_check check (
  (listing_type = 'single' and smallest_package_weight is null and largest_package_weight is null and package_weight_unit is null)
  or
  (listing_type = 'batch'
    and smallest_package_weight is not null
    and largest_package_weight is not null
    and smallest_package_weight > 0
    and largest_package_weight >= smallest_package_weight
    and package_weight_unit is not null
    and (unit = 'bags' or largest_package_weight <= weight * case unit when 'tons' then 1000 else 1 end))
);

create or replace view public.marketplace_listings
with (security_barrier = true)
as
select listing.id, listing.produce_name, listing.weight, listing.unit, listing.price, listing.currency,
  listing.country, listing.region, listing.district, listing.image_path, listing.status, listing.created_at, listing.is_active,
  exists (
    select 1 from public.website_account_certificates as certificate
    where certificate.website_user_id = listing.website_user_id
      and certificate.status = 'approved'
  ) as verified_seller,
  listing.listing_type, listing.smallest_package_weight, listing.largest_package_weight, listing.package_weight_unit,
  listing.seller_price, listing.platform_fee_rate, listing.platform_fee_amount
from public.listings as listing
where listing.status = 'approved' and listing.is_active = true
  and (
    listing.website_user_id is null
    or exists (
      select 1 from public.website_accounts as account
      where account.id = listing.website_user_id and account.is_active = true
    )
  );

grant select on public.marketplace_listings to anon, authenticated;
grant select, insert, update, delete on public.listings, public.buy_requests to authenticated;
grant all privileges on public.listings, public.buy_requests to service_role;

create or replace view public.market_listing_feed
with (security_barrier = true)
as
select listing.*,
  exists (
    select 1 from public.website_account_certificates as certificate
    where certificate.website_user_id = listing.website_user_id
      and certificate.status = 'approved'
  ) as verified_seller
from public.listings as listing
where listing.status = 'approved' and listing.is_active = true
  and (
    listing.website_user_id is null
    or exists (
      select 1 from public.website_accounts as account
      where account.id = listing.website_user_id and account.is_active = true
    )
  );
grant select on public.market_listing_feed to anon, authenticated;
