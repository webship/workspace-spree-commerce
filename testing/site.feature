Feature: The shop answers, sells to a guest, and shows the order to its admin
  As the owner of the shop
  I want its dashboard, its storefront and its checkout to work
  So that a build that came out broken is caught before anything else is tested

  # Placed by the workspace's testing setup as a starting point: it is yours to change. The admin account comes from
  # the users registry of cucumber.js; the products a scenario makes it deletes; a guest's order stays (a shop keeps
  # every order), with an address "webship-test-...@example.com".

  @critical
  Scenario: The admin signs in and out
    Given I am logged in to the dashboard as "administrator"
    When I open the "Products" section of the dashboard
    Then the product list should show "Electric Kettle 1.7L"
    When I log out of the dashboard
    Then I should not be logged in to the dashboard

  Scenario: A product is made, priced and deleted
    Given I am logged in to the dashboard as "administrator"
    When I start a new product
    And I fill in "Name" with "webship-test-site-product"
    And I set the price of the "Default" variant to "9.99"
    And I create the product
    Then the price of the "Default" variant should be "9.99"
    When I delete the product
    Then the product list should not show "webship-test-site-product"

  Scenario: A guest buys a kettle and the admin sees the order
    When I open the storefront page "products"
    And I open the product "Electric Kettle 1.7L" in the storefront
    And I add the product to the cart
    And I go to the checkout
    And I fill in the checkout with:
      | Email address     | webship-test-site@example.com |
      | Country           | United States                 |
      | First name        | Webship                       |
      | Last name         | Guest                         |
      | Address           | 123 Test St                   |
      | City              | New York                      |
      | State / Province  | New York                      |
      | ZIP / Postal code | 10001                         |
    And I choose the payment method "Check"
    And I place the order
    Then the order should be placed with "Electric Kettle 1.7L"
    Given I am logged in to the dashboard as "administrator"
    When I open the order I placed in the dashboard
    Then the order should show the customer "webship-test-site@example.com"
