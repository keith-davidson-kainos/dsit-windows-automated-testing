Feature: Confirm Division works  

  Scenario: Division with two small integers    
    Given the Calculator is running    
    When I enter the number "8"
    And I click the "Divide" button
    And I enter the number "2"
    And I click the "Equals" button    
    Then I should see the result "4"

  Scenario: Division with two larger integers    
    Given the Calculator is running    
    When I enter the number "144"
    And I click the "Divide" button
    And I enter the number "12"
    And I click the "Equals" button    
    Then I should see the result "12"

  Scenario: Division by one
    Given the Calculator is running
    When I enter the number "57"
    And I click the "Divide" button
    And I enter the number "1"
    And I click the "Equals" button
    Then I should see the result "57"

  Scenario: Zero divided by a positive integer
    Given the Calculator is running
    When I enter the number "0"
    And I click the "Divide" button
    And I enter the number "7"
    And I click the "Equals" button
    Then I should see the result "0"

  Scenario: Division yielding whole number
    Given the Calculator is running
    When I enter the number "81"
    And I click the "Divide" button
    And I enter the number "9"
    And I click the "Equals" button
    Then I should see the result "9"

  Scenario: Division yielding decimal result
    Given the Calculator is running
    When I enter the number "7"
    And I click the "Divide" button
    And I enter the number "2"
    And I click the "Equals" button
    Then I should see the result "3.5"

  Scenario: Division with larger dividend
    Given the Calculator is running
    When I enter the number "1000"
    And I click the "Divide" button
    And I enter the number "8"
    And I click the "Equals" button
    Then I should see the result "125"

  Scenario: Division where dividend equals divisor
    Given the Calculator is running
    When I enter the number "49"
    And I click the "Divide" button
    And I enter the number "49"
    And I click the "Equals" button
    Then I should see the result "1"

  Scenario: Division with exact tens result
    Given the Calculator is running
    When I enter the number "960"
    And I click the "Divide" button
    And I enter the number "12"
    And I click the "Equals" button
    Then I should see the result "80"

  Scenario: Division with multi-digit divisor
    Given the Calculator is running
    When I enter the number "324"
    And I click the "Divide" button
    And I enter the number "27"
    And I click the "Equals" button
    Then I should see the result "12"
