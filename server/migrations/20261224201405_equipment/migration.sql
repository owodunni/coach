CREATE TABLE `equipment` (
	`position` integer PRIMARY KEY,
	`id` text NOT NULL UNIQUE,
	`name` text NOT NULL,
	`retired` integer DEFAULT false NOT NULL,
	`created_at` text NOT NULL,
	`updated_at` text NOT NULL,
	`group` text NOT NULL
);
