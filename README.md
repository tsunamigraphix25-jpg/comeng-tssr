# COMENG TSSR

**Developed by Tsunami Tech Solutions**

Mobile-first site TSSR workspace using React, Vite, TypeScript, Supabase and Vercel.

## Agreed workflow
- Six Team Lead accounts. Team Leads complete each assigned site survey, including applicable technical data, photos and drawings.
- Two Master Admin accounts: Jason and Samuel. Both can review every site.
- No separate technician accounts.
- Each site has its own survey and its own Google Sheets TSSR workbook.
- Master Admins decide which sections, fields, photos and drawings are Required, Optional or Not Applicable for each site.
- Master Admins complete the QA checklist and validate. Validation unlocks export.
- The Admin manually uploads the exported workbook to the Nokia portal. No combined workbook and no PDF workflow.

## Setup
1. Create a Supabase project.
2. Run the SQL migrations in `supabase/migrations/` in numeric order (0001, 0002, 0003, 0004) in Supabase SQL Editor.
3. Create the eight individual Auth users. Disable public sign-up.
4. Follow `supabase/SEEDING.md` to create matching profiles and six teams.
5. Copy `.env.example` to `.env.local` and add the Supabase URL and publishable/anon key.
6. Run `npm install` and `npm run dev`.

## GitHub and Vercel
Import this repository into Vercel. Add `VITE_SUPABASE_URL` and `VITE_SUPABASE_ANON_KEY` to the Vercel environment variables. Never expose a Supabase service-role key in browser code. Google credentials for Sheets generation must be server-side secrets.

## Edge Function deployment

The permanent-delete action uses the `purge-site` Supabase Edge Function so Storage files are removed through the Storage API, not by directly editing Storage system tables. Deploy it with the Supabase CLI using `supabase functions deploy purge-site`. Keep the service-role key server-side only; never add it to `.env.local` or Vercel client variables.

## Current foundation
Authentication shell, role-aware site register, database schema, per-site applicability configuration, admin review checklist, archive/delete lifecycle and private evidence storage. Full survey forms, photo capture, drawing uploader, validation workflow and Google Sheets generation are subsequent milestones. The uploaded workbook needs a verified field-to-cell mapping before generation is enabled.