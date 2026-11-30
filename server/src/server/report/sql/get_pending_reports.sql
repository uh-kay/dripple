select
    id, reporter, reportee, reason, status, created_at
from reports
where status = 'pending'
