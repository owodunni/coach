import { testAccessibility } from "./accessibility.ts";

testAccessibility("an exercise", async (page) => {
  await page.goto("/exercises/double-under");
});
