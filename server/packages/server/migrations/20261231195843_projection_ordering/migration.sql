ALTER TABLE `games` ADD `roster_seq` integer DEFAULT 0 NOT NULL;--> statement-breakpoint
ALTER TABLE `games` ADD `checked_at` integer;--> statement-breakpoint
ALTER TABLE `games` DROP COLUMN `archived_at`;