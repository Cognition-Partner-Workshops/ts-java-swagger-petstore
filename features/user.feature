@user
Feature: User API
  As an API consumer
  I want to manage users and their sessions
  So that customers can log in and maintain their accounts in the Swagger Petstore

  Source: src/main/resources/openapi.yaml (OpenAPI 3.0.4)
  Note: createUser, updateUser and deleteUser are documented as
        "This can only be done by the logged in user."

  Background:
    Given the API base URL is "https://petstore3.swagger.io/api/v3"
    And the request header "Accept" is "application/json"

  # ---------------------------------------------------------------------------
  # POST /user (createUser)
  # ---------------------------------------------------------------------------

  @createUser @success
  Scenario: Create a user successfully
    Given a logged in user session
    And the request header "Content-Type" is "application/json"
    And the request body is:
      """
      {
        "id": 10,
        "username": "theUser",
        "firstName": "John",
        "lastName": "James",
        "email": "john@email.com",
        "password": "12345",
        "phone": "12345",
        "userStatus": 1
      }
      """
    When I send a POST request to "/user"
    Then the response status should be 200
    And the response body should match the "User" schema
    And the response body field "username" should equal "theUser"

  @createUser @success
  Scenario Outline: Create a user using <contentType>
    Given a logged in user session
    And the request header "Content-Type" is "<contentType>"
    And the request body is a valid "User" with username "user_<suffix>" encoded as "<contentType>"
    When I send a POST request to "/user"
    Then the response status should be 200

    Examples:
      | contentType                       | suffix |
      | application/json                  | json   |
      | application/xml                   | xml    |
      | application/x-www-form-urlencoded | form   |

  @createUser @invalid-input
  Scenario Outline: Create a user with an invalid payload (<case>)
    Given a logged in user session
    And the request header "Content-Type" is "application/json"
    And the request body is:
      """
      <body>
      """
    When I send a POST request to "/user"
    Then the response status should be one of "400,422"

    Examples:
      | case                   | body                                                  |
      | malformed JSON         | { "id": 20, "username": "broken",                     |
      | non-integer id         | { "id": "abc", "username": "badid" }                  |
      | non-integer userStatus | { "id": 21, "username": "bad", "userStatus": "active" } |
      | body is an array       | [ { "id": 22, "username": "arr" } ]                   |
      | body is a string       | "theUser"                                             |

  @createUser @invalid-input
  Scenario: Create a user with an empty request body
    Given a logged in user session
    And the request header "Content-Type" is "application/json"
    And the request body is empty
    When I send a POST request to "/user"
    Then the response status should be one of "400,422"

  @createUser @auth
  Scenario: Create a user without being logged in
    Given an unauthenticated client
    And the request header "Content-Type" is "application/json"
    And the request body is a valid "User" with username "anonUser"
    When I send a POST request to "/user"
    Then the response status should be one of "401,403"

  # ---------------------------------------------------------------------------
  # POST /user/createWithList (createUsersWithListInput)
  # ---------------------------------------------------------------------------

  @createUsersWithListInput @success
  Scenario: Create multiple users from a list
    Given an unauthenticated client
    And the request header "Content-Type" is "application/json"
    And the request body is:
      """
      [
        { "id": 101, "username": "listUser1", "firstName": "Ann", "lastName": "Lee", "email": "ann@email.com", "password": "pw1", "phone": "111", "userStatus": 1 },
        { "id": 102, "username": "listUser2", "firstName": "Bob", "lastName": "Ray", "email": "bob@email.com", "password": "pw2", "phone": "222", "userStatus": 1 }
      ]
      """
    When I send a POST request to "/user/createWithList"
    Then the response status should be 200
    And the response body should match the "User" schema
    And a subsequent GET request to "/user/listUser1" should return status 200
    And a subsequent GET request to "/user/listUser2" should return status 200

  @createUsersWithListInput @success
  Scenario: Create a single user from a one-element list
    Given an unauthenticated client
    And the request header "Content-Type" is "application/json"
    And the request body is:
      """
      [ { "id": 103, "username": "listUser3", "password": "pw3" } ]
      """
    When I send a POST request to "/user/createWithList"
    Then the response status should be 200

  @createUsersWithListInput @boundary
  Scenario: Create users from an empty list
    Given an unauthenticated client
    And the request header "Content-Type" is "application/json"
    And the request body is:
      """
      []
      """
    When I send a POST request to "/user/createWithList"
    Then the response status should be one of "200,400"

  @createUsersWithListInput @invalid-input
  Scenario Outline: Create users from a malformed list (<case>)
    Given an unauthenticated client
    And the request header "Content-Type" is "application/json"
    And the request body is:
      """
      <body>
      """
    When I send a POST request to "/user/createWithList"
    Then the response status should be one of "400,422"

    Examples:
      | case                     | body                                            |
      | unterminated array       | [ { "id": 104, "username": "u4" }               |
      | object instead of array  | { "id": 104, "username": "u4" }                 |
      | array of strings         | [ "u4", "u5" ]                                  |
      | array with null element  | [ { "id": 104, "username": "u4" }, null ]       |
      | element with bad id type | [ { "id": "abc", "username": "u4" } ]           |

  # ---------------------------------------------------------------------------
  # GET /user/login (loginUser)
  # ---------------------------------------------------------------------------

  @loginUser @success
  Scenario: Log in with valid credentials
    Given an unauthenticated client
    And a user exists with username "user1" and password "XXXXXXXXXXX"
    And the query parameters are:
      | username | user1       |
      | password | XXXXXXXXXXX |
    When I send a GET request to "/user/login"
    Then the response status should be 200
    And the response body should be a non-empty string session token
    And the response header "X-Rate-Limit" should be present
    And the response header "X-Rate-Limit" should be an int32 integer
    And the response header "X-Expires-After" should be present
    And the response header "X-Expires-After" should be a date-time in the future

  @loginUser @success
  Scenario: Log in and receive the session token as XML
    Given an unauthenticated client
    And a user exists with username "user1" and password "XXXXXXXXXXX"
    And the request header "Accept" is "application/xml"
    And the query parameters are:
      | username | user1       |
      | password | XXXXXXXXXXX |
    When I send a GET request to "/user/login"
    Then the response status should be 200
    And the response header "Content-Type" should contain "application/xml"

  @loginUser @invalid-input
  Scenario Outline: Log in with invalid credentials (<case>)
    Given an unauthenticated client
    And a user exists with username "user1" and password "XXXXXXXXXXX"
    And the query parameters are:
      | username | <username> |
      | password | <password> |
    When I send a GET request to "/user/login"
    Then the response status should be 400
    And the response header "X-Rate-Limit" should not be present

    Examples:
      | case             | username    | password      |
      | wrong password   | user1       | wrongpassword |
      | unknown username | nobody_here | XXXXXXXXXXX   |
      | both wrong       | nobody_here | wrongpassword |
      | case mismatch    | USER1       | XXXXXXXXXXX   |

  @loginUser @invalid-input
  Scenario Outline: Log in with missing credentials (<case>)
    Given an unauthenticated client
    And the query parameters are:
      | <presentParam> | <presentValue> |
    When I send a GET request to "/user/login"
    Then the response status should be 400

    Examples:
      | case             | presentParam | presentValue |
      | missing password | username     | user1        |
      | missing username | password     | XXXXXXXXXXX  |
      | empty username   | username     |              |
      | empty password   | password     |              |

  @loginUser @invalid-input
  Scenario: Log in with no credentials at all
    Given an unauthenticated client
    When I send a GET request to "/user/login"
    Then the response status should be 400

  # ---------------------------------------------------------------------------
  # GET /user/logout (logoutUser)
  # ---------------------------------------------------------------------------

  @logoutUser @success
  Scenario: Log out the current user session
    Given a logged in user session
    When I send a GET request to "/user/logout"
    Then the response status should be 200

  @logoutUser @success
  Scenario: Log out without an active session
    Given an unauthenticated client
    When I send a GET request to "/user/logout"
    Then the response status should be 200

  # ---------------------------------------------------------------------------
  # GET /user/{username} (getUserByName)
  # ---------------------------------------------------------------------------

  @getUserByName @success
  Scenario: Get a user by username
    Given an unauthenticated client
    And a user exists with username "user1"
    When I send a GET request to "/user/user1"
    Then the response status should be 200
    And the response body should match the "User" schema
    And the response body field "username" should equal "user1"

  @getUserByName @success
  Scenario: Get a user by username as XML
    Given an unauthenticated client
    And a user exists with username "user1"
    And the request header "Accept" is "application/xml"
    When I send a GET request to "/user/user1"
    Then the response status should be 200
    And the response header "Content-Type" should contain "application/xml"

  @getUserByName @invalid-input
  Scenario Outline: Get a user by an invalid username "<username>"
    Given an unauthenticated client
    When I send a GET request to "/user/<username>"
    Then the response status should be 400

    Examples:
      | username  |
      | %20       |
      | %00       |
      | user%0A1  |

  @getUserByName @not-found
  Scenario: Get a user that does not exist
    Given an unauthenticated client
    And no user exists with username "ghost_user_404"
    When I send a GET request to "/user/ghost_user_404"
    Then the response status should be 404

  # ---------------------------------------------------------------------------
  # PUT /user/{username} (updateUser)
  # ---------------------------------------------------------------------------

  @updateUser @success
  Scenario: Update an existing user
    Given a logged in user session for "user1"
    And a user exists with username "user1"
    And the request header "Content-Type" is "application/json"
    And the request body is:
      """
      {
        "id": 1,
        "username": "user1",
        "firstName": "Jane",
        "lastName": "Doe",
        "email": "jane@email.com",
        "password": "newpass",
        "phone": "99999",
        "userStatus": 2
      }
      """
    When I send a PUT request to "/user/user1"
    Then the response status should be 200
    And a subsequent GET request to "/user/user1" should return field "firstName" equal to "Jane"

  @updateUser @success
  Scenario Outline: Update an existing user using <contentType>
    Given a logged in user session for "user1"
    And a user exists with username "user1"
    And the request header "Content-Type" is "<contentType>"
    And the request body is a valid "User" with username "user1" encoded as "<contentType>"
    When I send a PUT request to "/user/user1"
    Then the response status should be 200

    Examples:
      | contentType                       |
      | application/json                  |
      | application/xml                   |
      | application/x-www-form-urlencoded |

  @updateUser @invalid-input
  Scenario Outline: Update a user with a bad request (<case>)
    Given a logged in user session for "user1"
    And a user exists with username "user1"
    And the request header "Content-Type" is "application/json"
    And the request body is:
      """
      <body>
      """
    When I send a PUT request to "/user/user1"
    Then the response status should be 400

    Examples:
      | case                   | body                                                     |
      | malformed JSON         | { "username": "user1",                                   |
      | non-integer id         | { "id": "abc", "username": "user1" }                     |
      | non-integer userStatus | { "id": 1, "username": "user1", "userStatus": "active" } |
      | body is an array       | [ { "id": 1, "username": "user1" } ]                     |

  @updateUser @invalid-input
  Scenario: Update a user with an empty request body
    Given a logged in user session for "user1"
    And a user exists with username "user1"
    And the request header "Content-Type" is "application/json"
    And the request body is empty
    When I send a PUT request to "/user/user1"
    Then the response status should be 400

  @updateUser @not-found
  Scenario: Update a user that does not exist
    Given a logged in user session
    And no user exists with username "ghost_user_404"
    And the request header "Content-Type" is "application/json"
    And the request body is a valid "User" with username "ghost_user_404"
    When I send a PUT request to "/user/ghost_user_404"
    Then the response status should be 404

  @updateUser @auth
  Scenario Outline: Update a user with <authCase>
    Given <authSetup>
    And a user exists with username "user1"
    And the request header "Content-Type" is "application/json"
    And the request body is a valid "User" with username "user1"
    When I send a PUT request to "/user/user1"
    Then the response status should be one of "401,403"
    And the user "user1" should be unchanged

    Examples:
      | authCase                        | authSetup                                 |
      | no session                      | an unauthenticated client                 |
      | an expired session token        | a client with an expired session token    |
      | a session for a different user  | a logged in user session for "user2"      |

  # ---------------------------------------------------------------------------
  # DELETE /user/{username} (deleteUser)
  # ---------------------------------------------------------------------------

  @deleteUser @success
  Scenario: Delete an existing user
    Given a logged in user session for "deleteMe"
    And a user exists with username "deleteMe"
    When I send a DELETE request to "/user/deleteMe"
    Then the response status should be 200
    And a subsequent GET request to "/user/deleteMe" should return status 404

  @deleteUser @invalid-input
  Scenario Outline: Delete a user with an invalid username "<username>"
    Given a logged in user session
    When I send a DELETE request to "/user/<username>"
    Then the response status should be 400

    Examples:
      | username |
      | %20      |
      | %00      |
      | user%0A1 |

  @deleteUser @not-found
  Scenario: Delete a user that does not exist
    Given a logged in user session
    And no user exists with username "ghost_user_404"
    When I send a DELETE request to "/user/ghost_user_404"
    Then the response status should be 404

  @deleteUser @auth
  Scenario Outline: Delete a user with <authCase>
    Given <authSetup>
    And a user exists with username "user1"
    When I send a DELETE request to "/user/user1"
    Then the response status should be one of "401,403"
    And a subsequent GET request to "/user/user1" should return status 200

    Examples:
      | authCase                       | authSetup                              |
      | no session                     | an unauthenticated client              |
      | an expired session token       | a client with an expired session token |
      | a session for a different user | a logged in user session for "user2"   |

  # ---------------------------------------------------------------------------
  # Boundary scenarios
  # ---------------------------------------------------------------------------

  @getUserByName @updateUser @deleteUser @boundary
  Scenario Outline: <method> "/user/{username}" with an empty username
    Given a logged in user session
    And the request header "Content-Type" is "application/json"
    And the request body is a valid "User" with username ""
    When I send a <method> request to "/user/"
    Then the response status should be one of "400,404,405"

    Examples:
      | method |
      | GET    |
      | PUT    |
      | DELETE |

  @getUserByName @createUser @boundary
  Scenario Outline: Get a user with a very long username (<length> characters)
    Given an unauthenticated client
    And a username consisting of <length> repeated "a" characters
    When I send a GET request to "/user/{generated username}"
    Then the response status should be one of "<statuses>"

    Examples:
      | length | statuses        |
      | 255    | 200,404         |
      | 256    | 400,404         |
      | 1024   | 400,404         |
      | 10000  | 400,404,414     |

  @createUser @boundary
  Scenario Outline: Create a user with a very long username (<length> characters)
    Given a logged in user session
    And a username consisting of <length> repeated "a" characters
    And the request header "Content-Type" is "application/json"
    And the request body is a valid "User" with the generated username
    When I send a POST request to "/user"
    Then the response status should be one of "<statuses>"

    Examples:
      | length | statuses    |
      | 255    | 200         |
      | 256    | 200,400,422 |
      | 10000  | 400,413,422 |

  @getUserByName @boundary
  Scenario Outline: Get a user with special characters in the username path param (<case>)
    Given an unauthenticated client
    When I send a GET request to "/user/<encodedUsername>"
    Then the response status should be one of "<statuses>"
    And the response status should not be 500

    Examples:
      | case              | encodedUsername          | statuses    |
      | dot               | john.doe                 | 200,404     |
      | hyphen            | john-doe                 | 200,404     |
      | underscore        | john_doe                 | 200,404     |
      | at sign           | john%40email.com         | 200,400,404 |
      | encoded space     | john%20doe               | 200,400,404 |
      | encoded slash     | john%2Fdoe               | 400,404     |
      | unicode           | j%C3%B6rg                | 200,400,404 |
      | emoji             | %F0%9F%90%B6             | 200,400,404 |
      | SQL injection     | admin'%20OR%20'1'%3D'1   | 400,404     |
      | script injection  | %3Cscript%3E             | 400,404     |
      | path traversal    | ..%2F..%2Fetc%2Fpasswd   | 400,404     |
      | percent sign      | 100%25                   | 200,400,404 |

  @updateUser @deleteUser @boundary
  Scenario Outline: <method> a user with special characters in the username path param (<case>)
    Given a logged in user session
    And the request header "Content-Type" is "application/json"
    And the request body is a valid "User" with username "<rawUsername>"
    When I send a <method> request to "/user/<encodedUsername>"
    Then the response status should be one of "200,400,404"
    And the response status should not be 500

    Examples:
      | method | case          | rawUsername   | encodedUsername        |
      | PUT    | unicode       | jörg          | j%C3%B6rg              |
      | PUT    | encoded space | john doe      | john%20doe             |
      | DELETE | SQL injection | admin' OR '1' | admin'%20OR%20'1'      |
      | DELETE | encoded slash | john/doe      | john%2Fdoe             |
