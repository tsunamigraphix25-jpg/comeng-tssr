# COMENG TSSR

**Developed by Tsunami Tech Solutions**

Mobile-first site TSSR workspace using React, Vite, TypeScript, Supabase and Vercel.

## Agreed workflow
- Six Team Lead accounts. Team Leads complete each assigned site survey, including applicable technical data, photos and drawings.
- Two Master Admin accounts: Jason and Samuel. Both can review every site.
- No separate technician accounts.
- Each site has its own survey and its own Google Sheets TSSR workbook.
- Master Admins decide which sections, fields, photos and drawings are Required, Optional or Not Applicable for each site.
- Team Leads can flag a configured requirement as "Not Necessary" and submit a reason. This creates a pending exception request; it does not silently waive the requirement.
- Master Admins can approve or reject each exception, change site applicability, and record an override reason where a controlled exception is needed.
- Master Admins complete the QA checklist and validate. Validation unlocks export.
- The Admin manually uploads the exported workbook to the Nokia portal. No combined workbook and no PDF workflow.

## Exception and troubleshooting workflow
1. A Team Lead can request that a section, field, photo or drawing be treated as not necessary for that site. The request records the site, item, requester, timestamp, reason, optional supporting note/evidence and status.
2. Request states are Pending, Approved, Rejected and Withdrawn. A pending request remains visible and does not count as completed.
3. On approval, the item is marked Not Applicable for that site, with the approving Master Admin, timestamp and decision note retained in the audit trail. On rejection, the requirement remains active and the Master Admin's explanation is shown to the Team Lead.
4. Master Admins can also edit applicability directly. Every change is logged with before/after values, actor, timestamp and reason.
5. If a Team Lead is blocked from continuing, show a human-readable blocker panel: exact section/item, why it is blocking, current applicability, missing data/evidence, pending exception requests and the next action required.
6. Provide a Master Admin Troubleshooting view per site showing incomplete requirements, unresolved applicability decisions, pending/rejected exception requests, failed uploads, validation errors and the last relevant activity.
7. Include a safe "Recheck requirements" action that reruns validation and refreshes the blocker list without deleting or changing survey answers.
8. Provide a controlled Admin override for exceptional cases. Require a reason, identify the affected requirement, show a confirmation step, and write an immutable audit event. Overrides must never bypass role permissions or conceal missing evidence.
9. Never let a pending request or a technical/system error silently mark a requirement complete. Distinguish Not Applicable from Not Provided, Pending Review, Upload Failed and System Error.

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
Authentication shell, role-aware site register, database schema, per-site applicability configuration, admin review checklist, archive/delete lifecycle and private evidence storage. Full survey forms, Team Lead exception-request UI, Master Admin troubleshooting dashboard, photo capture, drawing uploader, validation workflow and Google Sheets generation are subsequent milestones. The uploaded workbook needs a verified field-to-cell mapping before generation is enabled.
