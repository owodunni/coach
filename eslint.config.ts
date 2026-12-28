import js from "@eslint/js";
import playwright from "eslint-plugin-playwright";
import { defineConfig, globalIgnores, includeIgnoreFile } from "eslint/config";
import type { Linter } from "eslint";
import { fileURLToPath } from "node:url";
import tseslint from "typescript-eslint";

function layer(files: string[], group: string[]): Linter.Config {
  return {
    files,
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
  {
    files: ["src/**/*.ts"],
    ignores: ["src/native.ts"],
    rules: {
      "no-restricted-imports": [
        "error",
        {
          name: "@tauri-apps/api/core",
          importNames: ["invoke"],
          message: "Use `call`, which knows the commands.",
        },
      ],
    },
  },
  // The server's layers: the routes ask the logic, and the logic asks the repository.
  layer(
    ["server/library/routes.ts"],
    ["**/repository.ts", "**/schema.ts", "drizzle-orm*"],
  ),
  layer(["server/library/logic.ts"], ["**/routes.ts", "hono*", "drizzle-orm*"]),
  layer(
    ["server/library/repository.ts"],
    ["**/routes.ts", "**/logic.ts", "hono*"],
  ),
  {
    files: ["e2e/**/*.ts"],
    extends: [playwright.configs["flat/recommended"]],
  },
);
