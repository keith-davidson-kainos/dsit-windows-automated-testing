Feature: Confirm Subtraction works  

  Scenario: Subtraction with two small integers    
    Given the Calculator is running    
    When I enter the number "4"
    And I click the "Subtract" button
    And I enter the number "1"
    And I click the "Equals" button    
    Then I should see the result "3"

  Scenario: Subtraction with two larger integers    
    Given the Calculator is running    
    When I enter the number "4234"
    And I click the "Subtract" button
    And I enter the number "1856"
    And I click the "Equals" button    
    Then I should see the result "2378"

  Scenario: Subtraction resulting in zero
    Given the Calculator is running
    When I enter the number "25"
    And I click the "Subtract" button
    And I enter the number "25"
    And I click the "Equals" button
    Then I should see the result "0"

  Scenario: Subtraction where second number is zero
    Given the Calculator is running
    When I enter the number "81"
    And I click the "Subtract" button
    And I enter the number "0"
    And I click the "Equals" button
    Then I should see the result "81"

  Scenario: Subtraction with borrow
    Given the Calculator is running
    When I enter the number "50"
    And I click the "Subtract" button
    And I enter the number "27"
    And I click the "Equals" button
    Then I should see the result "23"

  Scenario: Subtraction with uneven digit lengths
    Given the Calculator is running
    When I enter the number "100"
    And I click the "Subtract" button
    And I enter the number "9"
    And I click the "Equals" button
    Then I should see the result "91"

  Scenario: Subtraction by one
    Given the Calculator is running
    When I enter the number "1000"
    And I click the "Subtract" button
    And I enter the number "1"
    And I click the "Equals" button
    Then I should see the result "999"

  Scenario: Subtraction with middle-digit borrow
    Given the Calculator is running
    When I enter the number "2003"
    And I click the "Subtract" button
    And I enter the number "57"
    And I click the "Equals" button
    Then I should see the result "1946"

  Scenario: Subtraction with close values
    Given the Calculator is running
    When I enter the number "501"
    And I click the "Subtract" button
    And I enter the number "499"
    And I click the "Equals" button
    Then I should see the result "2"

  Scenario: Subtraction with larger operands
    Given the Calculator is running
    When I enter the number "9999"
    And I click the "Subtract" button
    And I enter the number "1234"
    And I click the "Equals" button
    Then I should see the result "8765"