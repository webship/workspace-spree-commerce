---
name: spree-commerce-scenarios
description: Write webship-js scenarios for a Spree Commerce shop in the Webship Workspace from phrases that exist — the step pack's steps by area (the admin dashboard and its sign-in, sections and notices; products made, priced, edited and deleted; the storefront as a guest, the cart, the checkout and the order placed; the order seen in the dashboard), the traps found on a real shop, and three features that pass on a shop built with its sample catalogue. Use when writing or fixing a scenario for the shop, choosing a step for the checkout or a product, or turning a manual check of the shop into a feature.
---

# spree-commerce-scenarios

Scenarios for a shop built with the Spree Commerce plugin (`bash cmd-spree-commerce-project.sh <site> --install --add-users`:
the back end with its admin dashboard at `https://<site>-admin.ddev.site/dashboard`, the storefront at
`https://<site>.ddev.site`) in a container-based workspace (DDEV by default), tested with webship-js and
`@webship-js/spree-commerce-steps` once `bash cmd-tools-testing.sh <site>` set the project up. Every phrase below
exists in the pack or in webship-js; a scenario names no platform.

## The dashboard

```gherkin
Given I am logged in to the dashboard as "administrator"
When I log in to the dashboard as "administrator" with the password "not-the-password"
Then the dashboard login should be refused with "Invalid email or password"
Then I should be logged in to the dashboard
When I log out of the dashboard
When I open the "Orders" section of the dashboard
Then the dashboard page heading should be "Orders"
Then I should see the dashboard notice "Product saved"
```

## Products

```gherkin
When I start a new product
And I fill in "Name" with "webship-test-kettle"
And I set the price of the "Default" variant to "12.50"
And I create the product
Then the price of the "Default" variant should be "12.50"
And the product status should be "Draft"
When I set the product status to "Active"
And I save the product
When I open the product "webship-test-kettle" in the dashboard
And I delete the product
Then the product list should not show "webship-test-kettle"
```

## The storefront, as a guest

```gherkin
When I open the storefront page "products"
Then the catalogue should show the product "Electric Kettle 1.7L"
When I open the product "Electric Kettle 1.7L" in the storefront
And I add the product to the cart
Then the cart should show "Electric Kettle 1.7L"
When I go to the checkout
And I choose the shipping method "Standard"
And I choose the payment method "Check"
And I place the order
Then the order should be placed with "Electric Kettle 1.7L"
```

The checkout's form is one step with a table of labels and values (`When I fill in the checkout with:`): `Email
address`, `Country`, `First name`, `Last name`, `Address`, `City`, `State / Province`, `ZIP / Postal code`.

## Orders

```gherkin
Then the order list should show the order I placed
When I open the order I placed in the dashboard
Then the order should show the item "Electric Kettle 1.7L"
And the order should show the customer "webship-test-guest@example.com"
```

## Traps found on a real shop

- The cells of the "Prices" grid are read-only until typed into; the step types as a person does.
- A new product is a "Draft"; the storefront's catalogue is cached (ten minutes), so a product made in a scenario is
  not on the storefront at once: browse the sample catalogue.
- The checkout saves the address when the form is left; the shipping methods show only then (the step waits for them).
- A shop keeps every order: name a guest's address `webship-test-…@example.com`, which the counts leave out.
- Never create or delete an account; never enter a card.

## Examples

Whole features that pass on a shop built with `--install --add-users`:

- `examples/session.feature`: signing in, a section, signing out, a refused password;
- `examples/products.feature`: a product made with its price, edited and deleted;
- `examples/checkout.feature`: a guest's order, then the order in the dashboard.

## The book

For any automated functional testing in this work (a Gherkin feature, a step definition, choosing a
step, a test run and its failures), read the book *Automated Functional Testing Recipes* first.

- **Where.** Use the first that exists: `.claude/automated-functional-testing-recipes/` in the project,
  `~/.claude/automated-functional-testing-recipes/` (installed by webship/webship-js-ai-agent,
  webship/webship-js-skills or webship/ai-agents), or
  https://github.com/webship/webship-js-ai-agent/tree/2.0.x/automated-functional-testing-recipes
- **How.** Its `README.md` first, then the chapter that matches the task (one file per chapter,
  named by its subject), not the single complete file.
- **Which wins.** The installed webship-js package and the step pack are the source of truth for
  step phrasing. When they differ from the book, follow them and say so.
- **For Spree Commerce.** Start with `ch06-form-testing-recipes.md` (the checkout's fields and lists),
  `ch07-waiting-dynamic-content.md` (waiting on the shop's own signals, never on the clock) and
  `ch10-authentication-authorization.md` (signing in to the dashboard).
