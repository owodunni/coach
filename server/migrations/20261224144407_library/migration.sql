CREATE TABLE `api_keys` (
	`name` text PRIMARY KEY,
	`hash` text NOT NULL UNIQUE,
	`may_delete` integer NOT NULL,
	`created_at` text NOT NULL
);
--> statement-breakpoint
CREATE TABLE `blocks` (
	`position` integer PRIMARY KEY,
	`id` text NOT NULL UNIQUE,
	`name` text NOT NULL,
	`retired` integer DEFAULT false NOT NULL,
	`created_at` text NOT NULL,
	`updated_at` text NOT NULL,
	`kind` text NOT NULL,
	`company` text NOT NULL,
	`prescription` text NOT NULL,
	`pairings` text NOT NULL
);
--> statement-breakpoint
CREATE TABLE `exercises` (
	`position` integer PRIMARY KEY,
	`id` text NOT NULL UNIQUE,
	`name` text NOT NULL,
	`retired` integer DEFAULT false NOT NULL,
	`created_at` text NOT NULL,
	`updated_at` text NOT NULL,
	`equipment` text NOT NULL,
	`summary` text NOT NULL,
	`steps` text NOT NULL,
	`skills` text NOT NULL,
	`scalings` text NOT NULL,
	`substitutes` text NOT NULL
);
--> statement-breakpoint
CREATE TABLE `revision` (
	`number` integer NOT NULL
);
--> statement-breakpoint
CREATE TABLE `workouts` (
	`position` integer PRIMARY KEY,
	`id` text NOT NULL UNIQUE,
	`name` text NOT NULL,
	`retired` integer DEFAULT false NOT NULL,
	`created_at` text NOT NULL,
	`updated_at` text NOT NULL,
	`blocks` text NOT NULL
);
