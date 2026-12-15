---
name: prusa-materials
description: "Read before choosing a filament, a build sheet or slicer settings for a print on a Prusa CORE One, or when a part must bolt to metal or live in a warm enclosure. Covers the 254 x 241 mm sheet size, why PETG welds itself to the stock smooth PEI sheet and needs a separator or a textured sheet, when ASA is the right choice, the 0.4-0.8% ASA shrinkage that must be compensated for bolted parts, and never cleaning a textured powder-coated sheet with acetone."
---

# Materials and sheets for the CORE One

Sheets are the 254 x 241 mm MK3/MK4 size. The printer shipped with the **smooth
PEI** sheet.

## PETG welds itself to smooth PEI

Prusa's own documentation warns that removal can damage the sheet. Either use a
glue stick as a **separator**, or print PETG on a textured/satin sheet. This is
the stock sheet, so it is the default case, not an edge case.

## ASA for warm enclosures and sustained load

ASA is the choice for parts that live in a warm enclosure - Tg around 100 °C, and
it resists creep under sustained load in a way PETG does not.

**ASA shrinks 0.4-0.8%.** For anything that bolts to metal, print a test piece,
measure it, and set XY shrinkage compensation in PrusaSlicer. Over a 70 mm hole
pitch that is up to 0.42 mm of error, against roughly 0.15 mm of radial slop on
an M3 clearance hole - so the holes simply will not line up without
compensation.

ASA adhesion depends on **one part, centred** on the sheet far more than on which
sheet it is; the cheap sheet is not the variable.

## Cleaning

Never clean a **textured powder-coated** sheet with acetone - it microfractures
the PEI. IPA is fine. Smooth sheets tolerate acetone.
