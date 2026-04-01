Feature: Confirm Addition works  

  Scenario: Addition of two small integers    
    Given the Calculator is running    
    When I enter the number "1"
    And I click the "Add" button
    And I enter the number "2"
    And I click the "Equals" button    
    Then I should see the result "3"

  Scenario: Addition of two larger integers    
    Given the Calculator is running    
    When I enter the number "123"
    And I click the "Add" button
    And I enter the number "456"
    And I click the "Equals" button    
    Then I should see the result "579"

  Scenario: Addition with zeros
    Given the Calculator is running
    When I enter the number "0"
    And I click the "Add" button
    And I enter the number "0"
    And I click the "Equals" button
    Then I should see the result "0"

  Scenario: Addition where second number is zero
    Given the Calculator is running
    When I enter the number "42"
    And I click the "Add" button
    And I enter the number "0"
    And I click the "Equals" button
    Then I should see the result "42"

  Scenario: Addition where first number is zero
    Given the Calculator is running
    When I enter the number "0"
    And I click the "Add" button
    And I enter the number "58"
    And I click the "Equals" button
    Then I should see the result "58"

  Scenario: Addition with carry across digits
    Given the Calculator is running
    When I enter the number "19"
    And I click the "Add" button
    And I enter the number "8"
    And I click the "Equals" button
    Then I should see the result "27"

  Scenario: Addition with same values
    Given the Calculator is running
    When I enter the number "75"
    And I click the "Add" button
    And I enter the number "75"
    And I click the "Equals" button
    Then I should see the result "150"

  Scenario: Addition with three digit values
    Given the Calculator is running
    When I enter the number "314"
    And I click the "Add" button
    And I enter the number "159"
    And I click the "Equals" button
    Then I should see the result "473"

  Scenario: Addition with uneven digit lengths
    Given the Calculator is running
    When I enter the number "9"
    And I click the "Add" button
    And I enter the number "123"
    And I click the "Equals" button
    Then I should see the result "132"

  Scenario: Addition with larger operands
    Given the Calculator is running
    When I enter the number "5000"
    And I click the "Add" button
    And I enter the number "4999"
    And I click the "Equals" button
    Then I should see the result "9999"
