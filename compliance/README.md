# Compliance Documentation

## Purpose

Ties the Terraform in [terraform/evidence-vault](../terraform/evidence-vault)
to HITRUST CSF control objectives, and defines what runtime evidence must
be captured to prove those controls actually hold in a deployed account —
not just in source.

This is a lab, not a certification artifact. See the `Limitation` section
of [implementation-statement.md](implementation-statement.md).

## Documents

### hitrust-control-map.yaml

Maps each control area to the specific Terraform resources that implement
it and the evidence file that proves it at runtime. Includes a `status`
field (`implemented` / `not_implemented`) so gaps are visible rather than
silently omitted.

### implementation-statement.md

Explains, in prose, how the technical controls satisfy the HITRUST-aligned
control objective for Access Control, who owns the control, and how often
it is evaluated.

### evidence-requirements.md

Defines the exact artifacts that must be captured after each deployment,
where each one comes from (Terraform or AWS CLI), and what it demonstrates.

## How auditors use these documents

1. Start with `hitrust-control-map.yaml` to see which control areas are
   claimed as implemented and which Terraform resources back that claim.
2. Cross-reference each resource against `terraform/evidence-vault/*.tf`
   to confirm the source matches the claim.
3. Use `evidence-requirements.md` to see what runtime evidence should
   exist for each control, and regenerate it locally if you need a fresh,
   dated set (evidence is not committed to this repository — see that
   document for why).
4. Read `implementation-statement.md` for the narrative explanation and
   control ownership behind the Access Control objective.