CREATE TABLE `frames` (
	`version` integer NOT NULL,
	`player_index` integer NOT NULL,
	`data` text NOT NULL,
	`pending_players` text NOT NULL,
	CONSTRAINT `frames_pk` PRIMARY KEY(`version`, `player_index`)
);
--> statement-breakpoint
CREATE TABLE `meta` (
	`id` integer PRIMARY KEY,
	`game_id` text NOT NULL,
	`status` text NOT NULL,
	`access` text NOT NULL,
	`origin` text DEFAULT 'online' NOT NULL,
	`schema_version` integer NOT NULL,
	`config` text NOT NULL,
	`turn_seconds` integer,
	`budget_seconds` integer,
	`increment_seconds` integer,
	`rated` integer NOT NULL,
	`rating_pool` text,
	`min_players` integer NOT NULL,
	`max_players` integer NOT NULL,
	`created_by` text,
	`rng_seed` text,
	`short_code` text NOT NULL,
	`outcomes` text,
	`seq` integer NOT NULL,
	`activity_at` integer DEFAULT 0 NOT NULL,
	CONSTRAINT "meta_origin_valid" CHECK("origin" IN ('online', 'local'))
);
--> statement-breakpoint
CREATE TABLE `outbox` (
	`finish_id` text PRIMARY KEY NOT NULL,
	`outcomes` text NOT NULL,
	`created_at` integer NOT NULL
);
--> statement-breakpoint
CREATE TABLE `roster` (
	`player_index` integer PRIMARY KEY,
	`user_id` text,
	`bot_id` text,
	`type` text NOT NULL
);
--> statement-breakpoint
CREATE TABLE `transitions` (
	`version` integer PRIMARY KEY,
	`state` text NOT NULL,
	`action` text,
	`pending` text NOT NULL,
	`optional` text DEFAULT '[]' NOT NULL,
	`decision_version` integer DEFAULT 0 NOT NULL,
	`deadline` integer,
	`player_times` text,
	`turn_started_at` integer
);
