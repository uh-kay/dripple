-- +goose Up
-- +goose StatementBegin
CREATE TABLE IF NOT EXISTS conversations (
    id bigserial primary key,
    user1_id bigint not null references users(id) on delete cascade,
    user2_id bigint not null references users(id) on delete cascade,
    created_at bigint not null,
    updated_at bigint not null,
    CONSTRAINT conversations_ordered_users CHECK (user1_id < user2_id),
    CONSTRAINT conversations_unique_pair UNIQUE (user1_id, user2_id)
);

CREATE INDEX IF NOT EXISTS idx_conversations_user1_updated
    ON conversations (user1_id, updated_at DESC, id DESC);

CREATE INDEX IF NOT EXISTS idx_conversations_user2_updated
    ON conversations (user2_id, updated_at DESC, id DESC);

CREATE TABLE IF NOT EXISTS direct_messages (
    id bigserial primary key,
    conversation_id bigint not null references conversations(id) on delete cascade,
    sender_id bigint not null references users(id) on delete cascade,
    body text not null,
    post_id bigint references posts(id) on delete set null,
    read_at bigint,
    created_at bigint not null
);

CREATE INDEX IF NOT EXISTS idx_direct_messages_conversation_created
    ON direct_messages (conversation_id, created_at DESC, id DESC);

CREATE INDEX IF NOT EXISTS idx_direct_messages_unread
    ON direct_messages (conversation_id, sender_id)
    WHERE read_at IS NULL;
-- +goose StatementEnd

-- +goose Down
-- +goose StatementBegin
DROP TABLE IF EXISTS direct_messages;
DROP TABLE IF EXISTS conversations;
-- +goose StatementEnd
