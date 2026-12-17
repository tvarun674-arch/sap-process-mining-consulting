create table if not exists cases(id integer primary key,
requester integer not null check(requester>=0),
approver integer not null check(approver>=0),
approval_hour integer not null check(approval_hour>=0),
receipt_hour integer not null check(receipt_hour>=0),
payment_hour integer not null check(payment_hour>=0));
create table if not exists changes(stamp text, case_id int, action text, payload text);
create trigger if not exists log_insert after insert on cases
begin
  insert into changes values(datetime('now'),new.id,'insert',json_array(new.requester,new.approver,new.approval_hour,new.receipt_hour,new.payment_hour));
end;
create trigger if not exists log_update after update on cases
begin
  insert into changes values(datetime('now'),new.id,'update',json_array(new.requester,new.approver,new.approval_hour,new.receipt_hour,new.payment_hour));
end;
create view if not exists report as
with traces as (select *,case when approval_hour=0 then 'Bypass' when receipt_hour<approval_hour or payment_hour<receipt_hour then 'Out of sequence' when requester=approver then 'Role conflict' else 'Conformant' end status from cases)
select *,count(*) over(partition by status) variant_count,receipt_hour-approval_hour procurement_hours,payment_hour-receipt_hour payment_wait,
case when payment_hour-receipt_hour>max(approval_hour,receipt_hour-approval_hour) then 'Payment' when approval_hour>receipt_hour-approval_hour then 'Approval' else 'Receipt' end longest_step from traces;
