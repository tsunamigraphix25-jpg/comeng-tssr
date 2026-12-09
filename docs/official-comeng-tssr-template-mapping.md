# Official COMENG TSSR workbook integration

## Source of truth

- Official workbook supplied by COMENG: `TSSR - ZM6340.xlsx`
- It is the approved master layout for every site.
- It contains 23 worksheets, 35 embedded images on `Site information`, and additional embedded drawings/photos on other sheets.
- The uploaded file is a populated ZM6340 / Kampinda example, not a clean blank template. It must not be used to generate other sites without clearing sample values and replacing site-specific media.
- The workbook contains 106 formula cells whose formula text includes broken references/errors (for example `=#REF!`, `=#NAME?`, and `=#VALUE!`). These must be audited before treating calculated outputs as reliable.

## Workbook inventory

| Worksheet | Purpose / integration treatment |
|---|---|
| Site Data(Infra) | One-row infrastructure summary; 56 columns A:BD. Populate from site + detailed survey data. |
| Checklist | 23 numbered requirements, cells A6:C28. Populate statuses from the survey checklist and evidence completeness. |
| RFM Power Requirement | RRU load, cable length and breaker calculations; linked to Site Data(Infra). Validate formulas and source fields. |
| Antenna Database | Sector rows and frequency-specific antenna specifications; requires structured antenna records, not a single free-text field. |
| Site information | Main Technical Site Survey Report, sections A–N; primary mapped report. Contains 35 embedded images. |
| Antenna sector view | Tower/sector and tilt evidence; currently includes one embedded image. |
| Photo of Rectifier | Rectifier photo evidence. |
| Photo of free MCB on PDB | PDB/free-MCB photo evidence. |
| General Site Plan | Dimensioned site plan/drawing evidence. |
| Existing Shelter Layout | Existing shelter layout drawing/evidence. |
| Proposed BTS SM & RFM Position | Proposed System Module and RF Module positions; four embedded images in sample. |
| Proposed Cable Mgt Sys Layout | Cable-management layout; one embedded image in sample. |
| Photo of Existing 2G &_3GBTS | Existing 2G/3G equipment evidence; eight embedded images in sample. |
| MW Data | Microwave and transmission evidence/data; two embedded images in sample. |
| Photos of existing H-Frame | Existing H-frame evidence. |
| Panorama Photos | Panorama and Google Earth/site context; twelve embedded images in sample. |
| Photo of Commercial Supply | Commercial AC supply evidence; two embedded images in sample. |
| General Site Photos (Tower) | Shelter, tower, sectors, genset and compound evidence; nine embedded images in sample. |
| data | Template helper/boolean values; inspect formulas and named ranges before changing. |
| Materialisatie | Materialisation/quantities; multiple broken references currently present and must be repaired or recalculated. |
| SITE ACCESS | Site access-road photographs; three embedded images in sample. |
| Photo of ExterAlarm Termination | OVP and rectifier external-alarm termination evidence. |
| Template Changes | Template change notes; preserve unless the template owner approves changes. |

## Site Data(Infra) row mapping

The summary row is row 3; its headers are row 2.

| Cell | Official field |
|---|---|
| A3 | TI PARTNER |
| B3 | Scope of Work |
| C3 | TSSR Date |
| D3 | Site ID |
| E3 | Site Name |
| F3 | Site Owner and Access |
| G3 | Site Type (Greenfield/Rooftop/Pole) |
| H3 | Tower Height |
| I3 | Scope Summary |
| J3 | Planned Sectors |
| K3 | New RRU module to be added |
| L3 | New BBU to be added |
| M3 | Existing BBU cabinet mount-space availability |
| N3 | Existing BBU model(s) |
| O3 | Required cabinet for new BBU |
| P3 | Cable tray required and length |
| Q3:U3 | Existing/new RRU equipment by band (G900, G1800, U2100, L800, L1800) |
| V3:Z3 | RRU module heights by band |
| AA3 | Existing transmission equipment |
| AB3 | Free Ethernet/optical ports |
| AC3 | Existing LAN cable type and length |
| AD3 | Required LAN cable length |
| AE3 | Rectifier type |
| AF3 | Number of rectifier modules |
| AG3 | Number/rating of free MCBs |
| AH3 | Space for extra MCBs |
| AI3 | Number/rating of free MCBs (additional DCDB/PDU block) |
| AJ3 | Space for extra MCBs (additional DCDB/PDU block) |
| AK3 | Power cable size/length between rectifier and DCDB |
| AL3 | Number/rating of new MCBs |
| AM3 | New DCDB required |
| AN3 | RFM power source (SPD/PDU) |
| AO3 | Power cable length from DCDB/rectifier to new RRU units |
| AP3 | Yellow/green cable required for new RRU |
| AQ3:AT3 | BBU power cable, cable required for BBU, PDU required, SPD required |
| AU3 | Existing antenna pole/H-frame height |
| AV3 | H-frame availability by sector |
| AW3 | Available space on existing H-frame |
| AX3 | RF Module mounting pole required/height |
| AY3 | H-frame required/height |
| AZ3 | Available space on existing pole/H-frame |
| BA3 | Existing RFM jumper length |
| BB3 | Jumper length required for 2600 RFM |
| BC3 | Existing antenna port type |
| BD3 | Comments |

## Main report cell anchors

The `Site information` sheet is the report body. The following labelled anchors were verified in the supplied workbook:

- Header/site identity: project name C4; survey date C5; surveyed by G5; site number K4; site name K5.
- A. General information: address C13; town C14; tower owner C15; longitude I13; latitude I14; tower height K21; rooftop building height K23.
- B. Travelling information: travel origin C31; reference C30; distance I30; time K30.
- C. Access: road dimensions/kind E37:G37; truck/crane access A41; lift/elevator access A43; remote access details B45.
- D. Site Environment: tree/debris A52; strong wind A54; flooding A56; airport/air-traffic presence A58 and distance E58.
- E. New Tower: expected height D63; width/length D65; foundation space A66; underground type A68; site clearing and works A70.
- F. Existing Greenfield Tower: tower/support/owner/constructor and condition/safety fields from rows 76–104.
- G. Existing Rooftop: building/floor/roof/support and condition/safety fields from rows 109–144.
- H. BTS Information: indoor/outdoor BTS, slab space, air conditioning, swap proposal and system/RF module mounting from rows 149–188.
- I. Transmission Information: DDF, capacity, E1/LAN, cable lengths, IP capability, IDU location and rack relocation from rows 191–205.
- J. AC Power: mains, voltage, generator, PDB breakers and comments from rows 210–221.
- K. DC Power: rectifier, modules, batteries, breaker availability/ratings, cable sizes/lengths, grounding and comments from rows 227–263.
- L. Detailed Antenna System Information: antenna sector table A275:Q284, feeder details rows 301–305 and jumper details rows 312–315; this needs structured sector/frequency records.
- M. Cable Management System: Roxtec, cable tray, re-routing and cover details from rows 320–331.
- N. External Alarm Cable: alarm cable reach and extension length from rows 334–337.

## Current application coverage and gaps

The current `src/TSSRWorkspace.tsx` stores section fields in `surveys.data` using normalized labels and stores the 23 checklist statuses in `surveys.data.__checklist`. It already stores evidence metadata in `evidence_files` and private objects in the `site-evidence` bucket.

The current form is not yet a complete data model for the official workbook. In particular:
- The app's A–N questions are a simplified/free-text representation and do not map one-to-one to every report cell.
- There is no structured sector/frequency antenna table for the Antenna Database and report antenna matrix.
- MW/Transmission, RFM power, detailed DC/AC breaker schedules, materialisation quantities and some drawing/photo categories are not fully represented as structured records.
- The evidence upload UI currently maps uploads to the 23 checklist categories. Several official photo tabs need their own evidence categories and placement rules.
- The sample workbook contains site-specific values and embedded images, so a clean, controlled master copy is required for safe generation.

## Implementation sequence

1. Store an approved clean master workbook in a private Supabase Storage bucket (separate from site evidence), version it, and make it available to the generator.
2. Expand the survey data model/UI to capture every required field and structured repeating data (antenna sectors/frequencies, MW links, breakers, materialisation, drawings and photo categories).
3. Create an explicit cell mapping for each worksheet; never infer target cells from label text at runtime.
4. Generate a draft workbook from a copy of the master template. Replace all sample-site values, retain formatting/merged cells/print settings, place evidence into the correct tabs, and validate required fields.
5. Validate the workbook with Excel-compatible recalculation and compare key cells/media against the source template.
6. Generate an approved version only after Master Admin validation; store the XLSX/PDF artifact and link it to the survey/version record.

## Important implementation constraint

Do not use a spreadsheet library or export path that silently strips existing workbook drawings, embedded images, merged formatting, or print layouts. The chosen generation engine must be tested against this actual 23-sheet workbook before it is integrated into production.
