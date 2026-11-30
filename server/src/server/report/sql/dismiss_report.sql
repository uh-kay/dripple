update reports set status = 'dismissed'
where reporter = $1 and reportee = $2;
