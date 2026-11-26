-- Re-letter the booth islands A to I in reading order (26 Nov 2026 layout).
-- Old -> new: K->A, F->B, H->C, E->D, A->E, D->F, J->G, G->H, I->I.
-- Changes island ids/names and each partner's island and booth numbers (e.g. F2 -> B2).
-- Run once in the Supabase SQL Editor. It does nothing if it has already run (no island K left).

update public.tracker t
set data = jsonb_set(jsonb_set(t.data,
  '{islands}', coalesce((
    select jsonb_agg(
      case when length(i->>'id') = 1 then
        i || jsonb_build_object(
          'id', translate(i->>'id', 'KFHEADJG', 'ABCDEFGH'),
          'name', case when (i->>'name') ~ '^Island [A-K]$'
                       then 'Island ' || translate(i->>'id', 'KFHEADJG', 'ABCDEFGH')
                       else i->>'name' end)
      else i end
      order by translate(i->>'id', 'KFHEADJG', 'ABCDEFGH'))
    from jsonb_array_elements(t.data->'islands') i), '[]'::jsonb)),
  '{partners}', coalesce((
    select jsonb_agg(
      p || jsonb_build_object(
        'island', case when length(coalesce(p->>'island', '')) = 1
                       then translate(p->>'island', 'KFHEADJG', 'ABCDEFGH') else coalesce(p->>'island', '') end,
        'boothNo', translate(upper(coalesce(p->>'boothNo', '')), 'KFHEADJG', 'ABCDEFGH'))
      order by ord)
    from jsonb_array_elements(t.data->'partners') with ordinality as x(p, ord)), '[]'::jsonb)),
  updated_at = now()
where t.key = 'commercial'
  and exists (select 1 from jsonb_array_elements(t.data->'islands') i where i->>'id' = 'K');

-- Check: should list islands A-I and partners with the new booth numbers.
select i->>'id' as island, i->>'name' as name, i->>'total' as total
from public.tracker, jsonb_array_elements(data->'islands') i where key = 'commercial';
