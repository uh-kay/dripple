select reportee from reports
where reporter = $1 and status = 'pending';
