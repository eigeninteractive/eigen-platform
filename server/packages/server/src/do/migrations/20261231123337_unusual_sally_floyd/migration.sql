ALTER TABLE `transitions` ADD `optional` text DEFAULT '[]' NOT NULL;--> statement-breakpoint
ALTER TABLE `transitions` ADD `decision_version` integer DEFAULT 0 NOT NULL;