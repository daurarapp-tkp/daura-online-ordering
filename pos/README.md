# Daura POS + Waiter App (v1 starter)

This is a separate POS module inside the existing `daura-online-ordering` repository. It does not modify the customer ordering pages or their existing database tables.

## Current status
- Mobile-first waiter ordering PWA: `index.html`
- Public Supabase browser config: `config.js`
- PWA manifest and service worker
- Database schema and starter tables: `schema.sql`

## Required backend setup
The existing Supabase project `xcmyieefdpaaipngphym` was found in an INACTIVE state when this starter was prepared. Restore it in the Supabase dashboard before applying the schema. Do not apply schema until the owner confirms restoration.

1. In Supabase SQL Editor, run `schema.sql`.
2. Create staff users under Authentication > Users.
3. Set each user's **app_metadata** role to `waiter`, `cashier`, or `admin` using a trusted admin workflow. Never use user_metadata for permissions.
4. Insert matching rows in `pos_staff_profiles` with user_id, display_name and role.
5. Add menu items to `pos_menu_items`.
6. Publish this folder on HTTPS (GitHub Pages or Vercel). Waiters open `/pos/` and use Add to Home Screen.

## Current v1 limitation
The waiter app submits orders to the database. It does not yet include the cashier order board, bill/KOT print bridge, admin menu editor, or BOT/KOT routing. Browser printing can use the Windows print dialog, but automatic LAN ESC/POS printing requires a trusted local print bridge (for example QZ Tray) on the cashier PC and printer routing configuration.

## Important
Keep RLS enabled. Never put a Supabase service-role key in browser code. Test with separate waiter and admin accounts before using live service.