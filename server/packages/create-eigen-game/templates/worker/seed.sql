-- Local sample data. The matching botActions functions choose the moves.
INSERT INTO bots (id, username, display_name, schema_version, type, rated_eligible, config, created_at)
VALUES ('00000000-0000-4000-8000-000000000001', 'example-bot', 'Practice bot', 1, 'engine', 0, '{}', unixepoch() * 1000)
ON CONFLICT DO NOTHING;
