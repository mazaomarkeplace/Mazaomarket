alter table public.marketplace_settings
  add column if not exists marketplace_card_appearance jsonb not null default
    '{"seller":{"alignment":"spread","titleColor":null,"titleDesktopSize":null,"titlePhoneSize":null,"priceColor":null,"priceDesktopSize":null,"pricePhoneSize":null,"detailsColor":null,"detailsDesktopSize":null,"detailsPhoneSize":null},"buyer":{"alignment":"spread","titleColor":null,"titleDesktopSize":null,"titlePhoneSize":null,"priceColor":null,"priceDesktopSize":null,"pricePhoneSize":null,"detailsColor":null,"detailsDesktopSize":null,"detailsPhoneSize":null}}'::jsonb;

notify pgrst, 'reload schema';
