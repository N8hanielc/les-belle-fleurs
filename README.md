# Les Belle Fleurs

Website for Les Belle Fleurs: handmade seasonal wreaths and floral décor from Potomac, MD.

## Current state

Phase 1 preview: a static, clickable demo (`index.html` + `img/`) with placeholder photos and wording. It includes the home, shop, product, custom orders, story and contact pages, plus the cart, the 30-minute checkout hold and the custom request form with the past-work picker.

## Next phases

1. Move to Next.js and connect Supabase (schema in `supabase/schema.sql`)
2. Admin dashboard for products, custom requests, orders, subscribers, site content and settings
3. Stripe Checkout and Invoices, plus webhooks
4. Resend email notifications and drop alerts

Note: "authenticated" RLS policies in the schema give full access to any signed-in user. Keep sign-ups disabled so only the owner account can log in.
