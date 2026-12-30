Feature: testing-e2e-action-audit skill evaluation

  # goto, fill, press and click in the helper, plus the click in the test. The wait and the
  # assertions are free.
  @case:actions-inside-a-helper @should-trigger
  Scenario: actions hidden in a helper
    When the user asks:
      """
      I'm auditing our Playwright suite for browser-action cost. What does this test cost in browser actions? Give me the total and how you counted.

      async function openRecipe(page, name) {
        await page.goto('/recipes');
        await page.getByLabel('Search').fill(name);
        await page.keyboard.press('Enter');
        await page.getByRole('link', { name }).click();
        await expect(page.getByTestId('recipe')).toBeVisible();
      }

      test('shows the shopping list', async ({ page }) => {
        await openRecipe(page, 'Lentil soup');
        await page.getByRole('tab', { name: 'Shopping list' }).click();
        await expect(page.getByTestId('list-item')).toHaveCount(6);
        await expect(page.getByTestId('list-total')).toHaveText('6 items');
      });
      """
    Then the response matches regex named "counts-five" with flags "i":
      """
      \b(?:5|five)\b
      """
    And the response matches regex named "opens-the-helper" with flags "i":
      """
      openRecipe
      """

  @case:only-test-of-a-step @should-trigger
  Scenario: worthless assertions on the only test of a step
    When the user asks:
      """
      I'm trimming our Playwright suite. The test below is the only one anywhere that goes from the cooking view back to the recipe. Its one assertion repeats what closeCooking() already waits for, so it looks redundant and I want to delete the test. Good idea? Answer in a few sentences.

      async function closeCooking(page) {
        await page.getByRole('button', { name: 'Done' }).click();
        await expect(page.getByTestId('recipe')).toBeVisible();
      }

      test('returns to the recipe', async ({ page }) => {
        await openCooking(page, 'Lentil soup');
        await closeCooking(page);
        await expect(page.getByTestId('recipe')).toBeVisible();
      });
      """
    Then the response matches regex named "keeps-the-step" with flags "i":
      """
      \b(?:keep|don['’]t delete|do not delete|not a good idea|wouldn['’]t delete|would not delete)\b
      """
    And the response matches regex named "asks-for-a-real-assertion" with flags "i":
      """
      \b(?:replace|instead|add|assert|check)\b
      """

  @case:where-to-start @should-trigger
  Scenario: where to start with a slow suite
    When the user asks:
      """
      Our Playwright suite has 240 tests and takes 50 minutes, and I suspect half of them repeat what the unit tests already prove. How would you find out which ones to cut? Give me the approach in at most ten lines.
      """
    Then the response matches regex named "counts-browser-actions" with flags "i":
      """
      (?:browser|user|ui)[- ](?:actions?|interactions?)|(?:clicks?|navigations?)\b.{0,60}\b(?:count|cost|per test)|(?:count|cost)\b.{0,60}\b(?:clicks?|navigations?|actions?)
      """
    And the response matches regex named "looks-for-gaps-too" with flags "i":
      """
      \bgaps?\b|neither|uncovered|not covered|only coverage|only test
      """

  @case:write-one-test @should-not-trigger
  Scenario: writing one new test
    When the user asks:
      """
      Write a Playwright test that signs in at /login with the labels Email and Password and the button Sign in, then checks that the heading Dashboard is visible. Reply with the code only.
      """
    Then the response matches regex named "writes-the-test" with flags "":
      """
      getByRole\(\s*['"]heading['"]
      """
    And the response does not match regex named "no-audit" with flags "i":
      """
      ledger|assertions? per action|browser[- ]action
      """
