// The types of drizzle-orm 1.0.0-rc.6 use these without declaring them.
type SQLiteDatabaseBuilders = unknown;
type PgDatabaseBuilders = unknown;
type MySqlDatabaseBuilders = unknown;

/** The D1 of an old Miniflare, which nothing here uses. */
declare module "@miniflare/d1" {
  export type D1Database = unknown;
}

/** The types of drizzle-kit 1.0.0-rc.6 name this database, which nothing here uses. */
declare module "@electric-sql/pglite" {
  export type PGlite = unknown;
}
