import js from "@eslint/js";
import playwright from "eslint-plugin-playwright";
import { defineConfig, globalIgnores, includeIgnoreFile } from "eslint/config";
import type { Linter } from "eslint";
import { fileURLToPath } from "node:url";
import tseslint from "typescript-eslint";

function layer(files: string, group: string[]): Linter.Config {
  return {
    files: [files],
    rules: { "no-restricted-imports": ["error", { patterns: [{ group }] }] },
  };
}

export default defineConfig(
  includeIgnoreFile(fileURLToPath(new URL(".gitignore", import.meta.url))),
  globalIgnores(["src-tauri/target"]),
  {
    linterOptions: {
      reportUnusedDisableDirectives: "error",
      reportUnusedInlineConfigs: "error",
    },
  },
  js.configs.recommended,
  tseslint.configs.strictTypeChecked,
  tseslint.configs.stylisticTypeChecked,
  {
    languageOptions: {
      parserOptions: {
        projectService: true,
        tsconfigRootDir: import.meta.dirname,
      },
    },
    rules: {
      eqeqeq: "error",
      "no-console": "error",
      "@typescript-eslint/consistent-type-imports": "error",
      "@typescript-eslint/explicit-function-return-type": "error",
      "@typescript-eslint/explicit-module-boundary-types": "error",
      "@typescript-eslint/prefer-readonly": "error",
      "@typescript-eslint/strict-boolean-expressions": "error",
      "@typescript-eslint/switch-exhaustiveness-check": "error",
    },
  },
  // The server's layers: api asks logic, and logic asks repositories.
  layer("server/api/**/*.ts", ["**/repositories/*", "drizzle-orm*"]),
  layer("server/logic/**/*.ts", ["**/api/*", "hono*", "drizzle-orm*"]),
  layer("server/repositories/**/*.ts", ["**/api/*", "**/logic/*", "hono*"]),
  {
    files: ["e2e/**/*.ts"],
    extends: [playwright.configs["flat/recommended"]],
  },
);
