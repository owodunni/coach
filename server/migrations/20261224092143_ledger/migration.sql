CREATE TABLE `keys` (
	`name` text PRIMARY KEY,
	`hash` text NOT NULL UNIQUE,
	`created_at` text NOT NULL,
	`revoked_at` text
);
--> statement-breakpoint
CREATE TABLE `publications` (
	`position` integer PRIMARY KEY AUTOINCREMENT,
	`id` text NOT NULL UNIQUE,
	`published_at` text NOT NULL,
	`published_by` text NOT NULL,
	`description` text NOT NULL,
	`reverses` text UNIQUE,
	`idempotency_key` text NOT NULL,
	`fingerprint` text NOT NULL,
	CONSTRAINT `fk_publications_reverses_publications_id_fk` FOREIGN KEY (`reverses`) REFERENCES `publications`(`id`),
	CONSTRAINT `publications_published_by_idempotency_key_unique` UNIQUE(`published_by`,`idempotency_key`)
);
--> statement-breakpoint
CREATE TABLE `versions` (
	`position` integer PRIMARY KEY AUTOINCREMENT,
	`publication` text NOT NULL,
	`collection` text NOT NULL,
	`id` text NOT NULL,
	`version` integer NOT NULL,
	`status` text NOT NULL,
	`content` text NOT NULL,
	CONSTRAINT `fk_versions_publication_publications_id_fk` FOREIGN KEY (`publication`) REFERENCES `publications`(`id`),
	CONSTRAINT `versions_collection_id_version_unique` UNIQUE(`collection`,`id`,`version`),
	CONSTRAINT "a_known_collection" CHECK("collection" IN ('exercises', 'blocks', 'workouts')),
	CONSTRAINT "a_known_status" CHECK("status" IN ('active', 'retired')),
	CONSTRAINT "content_is_json" CHECK(json_valid("content"))
);
--> statement-breakpoint
CREATE INDEX `publications_by_day` ON `publications` (`published_by`,`published_at`);--> statement-breakpoint
CREATE INDEX `versions_by_publication` ON `versions` (`publication`);