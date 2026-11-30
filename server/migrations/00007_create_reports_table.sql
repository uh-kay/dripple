-- +goose Up
-- +goose StatementBegin
create table if not exists reports(
    id bigserial primary key,
    reportee varchar(255) not null references users(username),
    reporter varchar(255) not null references users(username),
    reason text not null,
    status text not null default 'pending',
    created_at bigint not null,
    unique (reporter, reportee)
);
-- +goose StatementEnd

-- +goose Down
-- +goose StatementBegin
drop table if exists reports;
-- +goose StatementEnd
