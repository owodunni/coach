CREATE TABLE `changes` (
	`number` integer PRIMARY KEY,
	`collection` text NOT NULL,
	`id` text NOT NULL,
	CONSTRAINT `changes_collection_id_unique` UNIQUE(`collection`,`id`)
);
--> statement-breakpoint
CREATE TABLE `uses` (
	`collection` text NOT NULL,
	`id` text NOT NULL,
	`used_collection` text NOT NULL,
	`used_id` text NOT NULL,
	`to_be_read` integer NOT NULL,
	CONSTRAINT `uses_pk` PRIMARY KEY(`collection`, `id`, `used_collection`, `used_id`)
);
--> statement-breakpoint
ALTER TABLE `revision` ADD `series` text DEFAULT '' NOT NULL;--> statement-breakpoint
CREATE INDEX `uses_by_used` ON `uses` (`used_collection`,`used_id`);