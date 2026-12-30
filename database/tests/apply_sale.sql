\set ON_ERROR_STOP on
insert into businesses values('00000000-0000-0000-0000-000000000001','T');
insert into stores(id,business_id,name,state_code) values('00000000-0000-0000-0000-000000000002','00000000-0000-0000-0000-000000000001','S','03');
insert into products values('00000000-0000-0000-0000-000000000003','00000000-0000-0000-0000-000000000001','P');
insert into product_variants values('00000000-0000-0000-0000-000000000004','00000000-0000-0000-0000-000000000003','SKU',null,'8471',100,18);
insert into inventory values('00000000-0000-0000-0000-000000000002','00000000-0000-0000-0000-000000000004',5,1);
do $$
declare s uuid:='00000000-0000-0000-0000-000000000002'; i jsonb:='[{"variant_id":"00000000-0000-0000-0000-000000000004","qty":3}]';
  a uuid:=gen_random_uuid();
begin
  assert apply_sale(a,s,'k1',i)='synced';
  assert apply_sale(a,s,'k1',i)='duplicate';
  assert apply_sale(gen_random_uuid(),s,'k1',i)='conflict';
  assert apply_sale(gen_random_uuid(),s,'k2',i)='conflict';
  assert (select on_hand from inventory)=2;
  assert (select count(*) from sales)=1;
  assert (select count(*) from sync_conflicts)=2;
  raise notice 'ALL SQL TESTS PASSED';
end $$;
