ALTER TABLE `blocks` ADD `video` text;--> statement-breakpoint
ALTER TABLE `blocks` ADD `sources` text DEFAULT '[]' NOT NULL;--> statement-breakpoint
ALTER TABLE `workouts` ADD `video` text;--> statement-breakpoint
ALTER TABLE `workouts` ADD `sources` text DEFAULT '[]' NOT NULL;