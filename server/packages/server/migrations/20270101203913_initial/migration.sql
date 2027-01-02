CREATE TABLE `bots` (
	`id` text PRIMARY KEY NOT NULL,
	`username` text NOT NULL UNIQUE,
	`display_name` text NOT NULL,
	`avatar_url` text,
	`schema_version` integer NOT NULL,
	`type` text NOT NULL,
	`webhook_url` text,
	`rated_eligible` integer NOT NULL,
	`config` text NOT NULL,
	`created_at` integer NOT NULL,
	CONSTRAINT "bots_webhook_matches_type" CHECK(("type" = 'external') = ("webhook_url" IS NOT NULL)),
	CONSTRAINT "bots_type_valid" CHECK("type" IN ('engine', 'external', 'local'))
);
--> statement-breakpoint
CREATE TABLE `commerce_capacity` (
	`id` text PRIMARY KEY NOT NULL,
	`user_id` text NOT NULL,
	`metric` text NOT NULL,
	`slot` integer NOT NULL,
	`game_id` text NOT NULL,
	`created_at` integer NOT NULL
);
--> statement-breakpoint
CREATE TABLE `commerce_checkout_operations` (
	`id` text PRIMARY KEY NOT NULL,
	`provider` text NOT NULL,
	`user_id` text NOT NULL,
	`operation_id` text NOT NULL,
	`offer_key` text NOT NULL,
	`fingerprint` text NOT NULL,
	`reserved_offer_key` text,
	`request` text NOT NULL,
	`result` text,
	`lease_until` integer,
	`expires_at` integer NOT NULL,
	`created_at` integer NOT NULL,
	CONSTRAINT `fk_commerce_checkout_operations_user_id_users_id_fk` FOREIGN KEY (`user_id`) REFERENCES `users`(`id`) ON DELETE CASCADE
);
--> statement-breakpoint
CREATE TABLE `commerce_events` (
	`id` text PRIMARY KEY NOT NULL,
	`provider` text NOT NULL,
	`provider_event_id` text NOT NULL,
	`notification` text,
	`reversal` text,
	`received_at` integer NOT NULL,
	`processed_at` integer,
	`next_attempt_at` integer,
	`failures` integer DEFAULT 0 NOT NULL,
	`error` text
);
--> statement-breakpoint
CREATE TABLE `commerce_provider_accounts` (
	`id` text PRIMARY KEY NOT NULL,
	`provider` text NOT NULL,
	`user_id` text NOT NULL,
	`provider_account_id` text NOT NULL,
	`created_at` integer NOT NULL,
	`updated_at` integer NOT NULL,
	CONSTRAINT `fk_commerce_provider_accounts_user_id_users_id_fk` FOREIGN KEY (`user_id`) REFERENCES `users`(`id`) ON DELETE CASCADE
);
--> statement-breakpoint
CREATE TABLE `commerce_recovery` (
	`provider` text NOT NULL,
	`feed` text NOT NULL,
	`since` integer NOT NULL,
	`until` integer,
	`cursor` text,
	`next_attempt_at` integer NOT NULL,
	`failures` integer DEFAULT 0 NOT NULL,
	CONSTRAINT `commerce_recovery_pk` PRIMARY KEY(`provider`, `feed`)
);
--> statement-breakpoint
CREATE TABLE `commerce_transactions` (
	`id` text PRIMARY KEY NOT NULL,
	`provider` text NOT NULL,
	`provider_transaction_id` text NOT NULL,
	`user_id` text,
	`provider_reference` text NOT NULL,
	`offer_key` text NOT NULL,
	`kind` text NOT NULL,
	`state` text NOT NULL,
	`purchased_at` integer NOT NULL,
	`valid_from` integer NOT NULL,
	`valid_until` integer,
	`sealed_provider_state` text,
	`acknowledgement_state` text NOT NULL,
	`next_check_at` integer,
	`last_reconciled_at` integer,
	`reconcile_attempted_at` integer,
	`reconcile_failures` integer DEFAULT 0 NOT NULL,
	`reconcile_error` text,
	`observed_at` integer NOT NULL,
	`revision` text NOT NULL,
	`created_at` integer NOT NULL,
	`updated_at` integer NOT NULL,
	CONSTRAINT `fk_commerce_transactions_user_id_users_id_fk` FOREIGN KEY (`user_id`) REFERENCES `users`(`id`)
);
--> statement-breakpoint
CREATE TABLE `commerce_usage` (
	`id` text PRIMARY KEY NOT NULL,
	`user_id` text NOT NULL,
	`metric` text NOT NULL,
	`period_key` text NOT NULL,
	`slot` integer NOT NULL,
	`operation_id` text NOT NULL,
	`created_at` integer NOT NULL
);
--> statement-breakpoint
CREATE TABLE `creation_operations` (
	`id` text PRIMARY KEY NOT NULL,
	`creator_id` text NOT NULL,
	`creation_id` text NOT NULL,
	`fingerprint` text NOT NULL,
	`game_id` text NOT NULL,
	`short_code` text NOT NULL,
	`created_at` integer NOT NULL
);
--> statement-breakpoint
CREATE TABLE `device_installations` (
	`fid` text PRIMARY KEY NOT NULL,
	`user_id` text NOT NULL,
	`platform` text NOT NULL,
	`updated_at` integer NOT NULL
);
--> statement-breakpoint
CREATE TABLE `entitlement_grants` (
	`id` text PRIMARY KEY NOT NULL,
	`user_id` text NOT NULL,
	`entitlement_key` text NOT NULL,
	`source_transaction_id` text NOT NULL,
	`valid_from` integer NOT NULL,
	`valid_until` integer,
	`revoked_at` integer,
	`created_at` integer NOT NULL,
	`updated_at` integer NOT NULL,
	CONSTRAINT `fk_entitlement_grants_user_id_users_id_fk` FOREIGN KEY (`user_id`) REFERENCES `users`(`id`) ON DELETE CASCADE
);
--> statement-breakpoint
CREATE TABLE `game_content` (
	`id` text PRIMARY KEY NOT NULL,
	`game_id` text NOT NULL,
	`collection` text NOT NULL,
	`item_id` text NOT NULL,
	`classification` text NOT NULL,
	`ownership` text NOT NULL
);
--> statement-breakpoint
CREATE TABLE `game_finishes` (
	`seq` integer PRIMARY KEY AUTOINCREMENT,
	`game_id` text NOT NULL UNIQUE
);
--> statement-breakpoint
CREATE TABLE `games` (
	`id` text PRIMARY KEY NOT NULL,
	`created_by` text,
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
	`short_code` text NOT NULL UNIQUE,
	`pending_players` text,
	`turn_deadline` integer,
	`outcomes` text,
	`seq` integer DEFAULT 0 NOT NULL,
	`finish_id` text,
	`finished_at` integer,
	`roster_seq` integer DEFAULT 0 NOT NULL,
	`checked_at` integer,
	`created_at` integer NOT NULL,
	`updated_at` integer NOT NULL,
	CONSTRAINT "games_origin_valid" CHECK("origin" IN ('online', 'local'))
);
--> statement-breakpoint
CREATE TABLE `participants` (
	`id` text PRIMARY KEY NOT NULL,
	`game_id` text NOT NULL,
	`user_id` text,
	`bot_id` text,
	`player_index` integer NOT NULL,
	`type` text NOT NULL,
	`created_at` integer NOT NULL
);
--> statement-breakpoint
CREATE TABLE `player_ratings` (
	`id` text PRIMARY KEY NOT NULL,
	`user_id` text,
	`bot_id` text,
	`pool` text NOT NULL,
	`mu` real NOT NULL,
	`sigma` real NOT NULL,
	`display_rating` integer NOT NULL,
	`revision` integer NOT NULL,
	`created_at` integer NOT NULL,
	`updated_at` integer NOT NULL
);
--> statement-breakpoint
CREATE TABLE `rating_history` (
	`id` text PRIMARY KEY NOT NULL,
	`user_id` text,
	`bot_id` text,
	`game_id` text NOT NULL,
	`pool` text NOT NULL,
	`finish_id` text NOT NULL,
	`revision_before` integer NOT NULL,
	`mu_before` real NOT NULL,
	`sigma_before` real NOT NULL,
	`display_before` integer NOT NULL,
	`mu_after` real NOT NULL,
	`sigma_after` real NOT NULL,
	`display_after` integer NOT NULL,
	`display_change` integer NOT NULL,
	`created_at` integer NOT NULL
);
--> statement-breakpoint
CREATE TABLE `relationships` (
	`id` text PRIMARY KEY NOT NULL,
	`user_id1` text NOT NULL,
	`user_id2` text NOT NULL,
	`initiated_by` text NOT NULL,
	`status` text NOT NULL,
	`created_at` integer NOT NULL,
	`updated_at` integer NOT NULL
);
--> statement-breakpoint
CREATE TABLE `users` (
	`id` text PRIMARY KEY NOT NULL,
	`username` text NOT NULL UNIQUE,
	`email` text UNIQUE,
	`display_name` text NOT NULL,
	`avatar_url` text,
	`preferences` text DEFAULT '{}' NOT NULL,
	`is_anonymous` integer NOT NULL,
	`created_at` integer NOT NULL,
	`updated_at` integer NOT NULL
);
--> statement-breakpoint
CREATE TABLE `auth_account` (
	`id` text PRIMARY KEY NOT NULL,
	`user_id` text NOT NULL,
	`account_id` text NOT NULL,
	`provider_id` text NOT NULL,
	`access_token` text,
	`refresh_token` text,
	`id_token` text,
	`access_token_expires_at` integer,
	`refresh_token_expires_at` integer,
	`scope` text,
	`password` text,
	`created_at` integer NOT NULL,
	`updated_at` integer NOT NULL,
	CONSTRAINT `fk_auth_account_user_id_auth_user_id_fk` FOREIGN KEY (`user_id`) REFERENCES `auth_user`(`id`) ON DELETE CASCADE
);
--> statement-breakpoint
CREATE TABLE `auth_rate_limit` (
	`id` text PRIMARY KEY NOT NULL,
	`key` text NOT NULL UNIQUE,
	`count` integer NOT NULL,
	`last_request` integer NOT NULL
);
--> statement-breakpoint
CREATE TABLE `auth_session` (
	`id` text PRIMARY KEY NOT NULL,
	`user_id` text NOT NULL,
	`token` text NOT NULL UNIQUE,
	`expires_at` integer NOT NULL,
	`ip_address` text,
	`user_agent` text,
	`created_at` integer NOT NULL,
	`updated_at` integer NOT NULL,
	CONSTRAINT `fk_auth_session_user_id_auth_user_id_fk` FOREIGN KEY (`user_id`) REFERENCES `auth_user`(`id`) ON DELETE CASCADE
);
--> statement-breakpoint
CREATE TABLE `auth_user` (
	`id` text PRIMARY KEY NOT NULL,
	`name` text NOT NULL,
	`email` text NOT NULL UNIQUE,
	`email_verified` integer NOT NULL,
	`image` text,
	`is_anonymous` integer DEFAULT false,
	`created_at` integer NOT NULL,
	`updated_at` integer NOT NULL
);
--> statement-breakpoint
CREATE TABLE `auth_verification` (
	`id` text PRIMARY KEY NOT NULL,
	`identifier` text NOT NULL UNIQUE,
	`value` text NOT NULL,
	`expires_at` integer NOT NULL,
	`created_at` integer NOT NULL,
	`updated_at` integer NOT NULL
);
--> statement-breakpoint
CREATE TABLE `player_identity` (
	`player_id` text PRIMARY KEY NOT NULL,
	`user_id` text NOT NULL UNIQUE,
	`deleting` integer DEFAULT false NOT NULL,
	CONSTRAINT `fk_player_identity_user_id_auth_user_id_fk` FOREIGN KEY (`user_id`) REFERENCES `auth_user`(`id`) ON DELETE CASCADE
);
--> statement-breakpoint
CREATE UNIQUE INDEX `idx_commerce_capacity_slot` ON `commerce_capacity` (`user_id`,`metric`,`slot`);--> statement-breakpoint
CREATE UNIQUE INDEX `idx_commerce_capacity_game` ON `commerce_capacity` (`game_id`);--> statement-breakpoint
CREATE INDEX `idx_commerce_capacity_user` ON `commerce_capacity` (`user_id`,`metric`);--> statement-breakpoint
CREATE UNIQUE INDEX `idx_commerce_checkout_operations_identity` ON `commerce_checkout_operations` (`provider`,`user_id`,`operation_id`);--> statement-breakpoint
CREATE UNIQUE INDEX `idx_commerce_checkout_operations_slot` ON `commerce_checkout_operations` (`user_id`,`reserved_offer_key`);--> statement-breakpoint
CREATE UNIQUE INDEX `idx_commerce_events_provider_id` ON `commerce_events` (`provider`,`provider_event_id`);--> statement-breakpoint
CREATE INDEX `idx_commerce_events_due` ON `commerce_events` (`provider`,`next_attempt_at`) WHERE "commerce_events"."next_attempt_at" is not null;--> statement-breakpoint
CREATE INDEX `idx_commerce_events_reversal` ON `commerce_events` (`provider`,`reversal`) WHERE "commerce_events"."reversal" is not null;--> statement-breakpoint
CREATE UNIQUE INDEX `idx_commerce_provider_accounts_user` ON `commerce_provider_accounts` (`provider`,`user_id`);--> statement-breakpoint
CREATE UNIQUE INDEX `idx_commerce_provider_accounts_provider_id` ON `commerce_provider_accounts` (`provider`,`provider_account_id`);--> statement-breakpoint
CREATE UNIQUE INDEX `idx_commerce_transactions_provider_id` ON `commerce_transactions` (`provider`,`provider_transaction_id`);--> statement-breakpoint
CREATE INDEX `idx_commerce_transactions_user` ON `commerce_transactions` (`user_id`);--> statement-breakpoint
CREATE INDEX `idx_commerce_transactions_due` ON `commerce_transactions` (`provider`,`next_check_at`) WHERE "commerce_transactions"."next_check_at" is not null;--> statement-breakpoint
CREATE UNIQUE INDEX `idx_commerce_usage_operation` ON `commerce_usage` (`user_id`,`metric`,`operation_id`);--> statement-breakpoint
CREATE UNIQUE INDEX `idx_commerce_usage_slot` ON `commerce_usage` (`user_id`,`metric`,`period_key`,`slot`);--> statement-breakpoint
CREATE INDEX `idx_commerce_usage_window` ON `commerce_usage` (`user_id`,`metric`,`period_key`);--> statement-breakpoint
CREATE UNIQUE INDEX `idx_creation_operations_creator_id` ON `creation_operations` (`creator_id`,`creation_id`);--> statement-breakpoint
CREATE UNIQUE INDEX `idx_creation_operations_game` ON `creation_operations` (`game_id`);--> statement-breakpoint
CREATE INDEX `idx_device_installations_user` ON `device_installations` (`user_id`);--> statement-breakpoint
CREATE UNIQUE INDEX `idx_entitlement_grants_source_key` ON `entitlement_grants` (`source_transaction_id`,`entitlement_key`);--> statement-breakpoint
CREATE INDEX `idx_entitlement_grants_user` ON `entitlement_grants` (`user_id`,`entitlement_key`);--> statement-breakpoint
CREATE UNIQUE INDEX `idx_game_content_item` ON `game_content` (`game_id`,`collection`,`item_id`,`ownership`);--> statement-breakpoint
CREATE INDEX `idx_game_content_game` ON `game_content` (`game_id`);--> statement-breakpoint
CREATE INDEX `idx_games_status_access` ON `games` (`status`,`access`);--> statement-breakpoint
CREATE INDEX `idx_games_created_by` ON `games` (`created_by`);--> statement-breakpoint
CREATE INDEX `idx_games_lobby` ON `games` (`created_at`) WHERE access = 'public' AND status IN ('waiting', 'ready');--> statement-breakpoint
CREATE UNIQUE INDEX `idx_participants_unique` ON `participants` (`game_id`,`user_id`) WHERE user_id IS NOT NULL;--> statement-breakpoint
CREATE UNIQUE INDEX `idx_participants_player_index` ON `participants` (`game_id`,`player_index`);--> statement-breakpoint
CREATE INDEX `idx_participants_user_id` ON `participants` (`user_id`);--> statement-breakpoint
CREATE INDEX `idx_participants_game_id` ON `participants` (`game_id`);--> statement-breakpoint
CREATE UNIQUE INDEX `idx_player_ratings_user_pool` ON `player_ratings` (`user_id`,`pool`) WHERE user_id IS NOT NULL;--> statement-breakpoint
CREATE UNIQUE INDEX `idx_player_ratings_bot_pool` ON `player_ratings` (`bot_id`,`pool`) WHERE bot_id IS NOT NULL;--> statement-breakpoint
CREATE UNIQUE INDEX `idx_rating_history_game_user` ON `rating_history` (`game_id`,`user_id`) WHERE user_id IS NOT NULL;--> statement-breakpoint
CREATE UNIQUE INDEX `idx_rating_history_game_bot` ON `rating_history` (`game_id`,`bot_id`) WHERE bot_id IS NOT NULL;--> statement-breakpoint
CREATE UNIQUE INDEX `idx_rating_history_user_cas` ON `rating_history` (`user_id`,`pool`,`revision_before`) WHERE user_id IS NOT NULL;--> statement-breakpoint
CREATE UNIQUE INDEX `idx_rating_history_bot_cas` ON `rating_history` (`bot_id`,`pool`,`revision_before`) WHERE bot_id IS NOT NULL;--> statement-breakpoint
CREATE UNIQUE INDEX `idx_relationships_pair` ON `relationships` (`user_id1`,`user_id2`);--> statement-breakpoint
CREATE INDEX `idx_relationships_user2` ON `relationships` (`user_id2`);--> statement-breakpoint
CREATE INDEX `idx_users_username` ON `users` (`username`);--> statement-breakpoint
CREATE UNIQUE INDEX `auth_provider_identity` ON `auth_account` (`provider_id`,`account_id`);--> statement-breakpoint
CREATE INDEX `auth_account_owner` ON `auth_account` (`user_id`);--> statement-breakpoint
CREATE INDEX `auth_session_owner` ON `auth_session` (`user_id`);