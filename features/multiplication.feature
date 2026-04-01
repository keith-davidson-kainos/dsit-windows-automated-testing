Feature: Confirm Multiplication works  

  Scenario: Multiplication with two small integers    
    Given the Calculator is running    
    When I enter the number "3"
    And I click the "Multiply" button
    And I enter the number "4"
    And I click the "Equals" button    
    Then I should see the result "12"

  Scenario: Multiplication with two larger integers    
    Given the Calculator is running    
    When I enter the number "125"
    And I click the "Multiply" button
    And I enter the number "8"
    And I click the "Equals" button    
    Then I should see the result "1000"

  Scenario: Multiplication with zero left operand
    Given the Calculator is running
    When I enter the number "0"
    And I click the "Multiply" button
    And I enter the number "73"
    And I click the "Equals" button
    Then I should see the result "0"

  Scenario: Multiplication with zero right operand
    Given the Calculator is running
    When I enter the number "64"
    And I click the "Multiply" button
    And I enter the number "0"
    And I click the "Equals" button
    Then I should see the result "0"

  Scenario: Multiplication by one
    Given the Calculator is running
    When I enter the number "91"
    And I click the "Multiply" button
    And I enter the number "1"
    And I click the "Equals" button
    Then I should see the result "91"

  Scenario: Multiplication with double digits
    Given the Calculator is running
    When I enter the number "12"
    And I click the "Multiply" button
    And I enter the number "11"
    And I click the "Equals" button
    Then I should see the result "132"

  Scenario: Multiplication with three digit number
    Given the Calculator is running
    When I enter the number "123"
    And I click the "Multiply" button
    And I enter the number "3"
    And I click the "Equals" button
    Then I should see the result "369"

  Scenario: Multiplication with larger by smaller
    Given the Calculator is running
    When I enter the number "250"
    And I click the "Multiply" button
    And I enter the number "4"
    And I click the "Equals" button
    Then I should see the result "1000"

  Scenario: Multiplication with repeated digits
    Given the Calculator is running
    When I enter the number "22"
    And I click the "Multiply" button
    And I enter the number "22"
    And I click the "Equals" button
    Then I should see the result "484"

  Scenario: Multiplication with medium values
    Given the Calculator is running
    When I enter the number "48"
    And I click the "Multiply" button
    And I enter the number "25"
    And I click the "Equals" button
    Then I should see the result "1200"
