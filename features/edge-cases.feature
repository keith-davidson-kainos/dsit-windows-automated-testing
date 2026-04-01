Feature: Confirm Calculator edge cases

  Scenario: Addition with zero
    Given the Calculator is running
    When I enter the number "0"
    And I click the "Add" button
    And I enter the number "27"
    And I click the "Equals" button
    Then I should see the result "27"

  Scenario: Subtraction resulting in zero
    Given the Calculator is running
    When I enter the number "99"
    And I click the "Subtract" button
    And I enter the number "99"
    And I click the "Equals" button
    Then I should see the result "0"

  Scenario: Multiplication by zero
    Given the Calculator is running
    When I enter the number "345"
    And I click the "Multiply" button
    And I enter the number "0"
    And I click the "Equals" button
    Then I should see the result "0"

  Scenario: Division by one
    Given the Calculator is running
    When I enter the number "777"
    And I click the "Divide" button
    And I enter the number "1"
    And I click the "Equals" button
    Then I should see the result "777"

  Scenario: Division with decimal result
    Given the Calculator is running
    When I enter the number "7"
    And I click the "Divide" button
    And I enter the number "2"
    And I click the "Equals" button
    Then I should see the result "3.5"

  Scenario: Zero divided by a number
    Given the Calculator is running
    When I enter the number "0"
    And I click the "Divide" button
    And I enter the number "9"
    And I click the "Equals" button
    Then I should see the result "0"

  Scenario: Subtraction crossing a power of ten
    Given the Calculator is running
    When I enter the number "1000"
    And I click the "Subtract" button
    And I enter the number "1"
    And I click the "Equals" button
    Then I should see the result "999"

  Scenario: Multiplication by one
    Given the Calculator is running
    When I enter the number "932"
    And I click the "Multiply" button
    And I enter the number "1"
    And I click the "Equals" button
    Then I should see the result "932"

  Scenario: Addition with large carry chain
    Given the Calculator is running
    When I enter the number "999"
    And I click the "Add" button
    And I enter the number "1"
    And I click the "Equals" button
    Then I should see the result "1000"

  Scenario: Division where dividend equals divisor
    Given the Calculator is running
    When I enter the number "88"
    And I click the "Divide" button
    And I enter the number "88"
    And I click the "Equals" button
    Then I should see the result "1"
