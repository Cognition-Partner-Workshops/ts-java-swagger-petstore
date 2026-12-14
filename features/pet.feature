@pet
Feature: Pet API
  As an API consumer
  I want to manage pets in the Swagger Petstore
  So that I can add, find, update, delete and upload images for pets

  Source: src/main/resources/openapi.yaml (OpenAPI 3.0.4)
  Security: petstore_auth (OAuth2 implicit, scopes write:pets, read:pets);
            GET /pet/{petId} additionally accepts api_key (header).

  Background:
    Given the API base URL is "https://petstore3.swagger.io/api/v3"
    And the request header "Accept" is "application/json"

  # ---------------------------------------------------------------------------
  # PUT /pet (updatePet)
  # ---------------------------------------------------------------------------

  @updatePet @success
  Scenario: Update an existing pet successfully
    Given an authenticated client with OAuth scopes "write:pets,read:pets"
    And a pet exists with id 10
    And the request header "Content-Type" is "application/json"
    And the request body is:
      """
      {
        "id": 10,
        "name": "doggie-updated",
        "category": { "id": 1, "name": "Dogs" },
        "photoUrls": ["https://example.com/doggie.png"],
        "tags": [{ "id": 1, "name": "tag1" }],
        "status": "sold"
      }
      """
    When I send a PUT request to "/pet"
    Then the response status should be 200
    And the response body should match the "Pet" schema
    And the response body field "id" should equal 10
    And the response body field "name" should equal "doggie-updated"
    And the response body field "status" should equal "sold"

  @updatePet @success
  Scenario Outline: Update an existing pet using <contentType>
    Given an authenticated client with OAuth scopes "write:pets,read:pets"
    And a pet exists with id 10
    And the request header "Content-Type" is "<contentType>"
    And the request body is a valid "Pet" with id 10 encoded as "<contentType>"
    When I send a PUT request to "/pet"
    Then the response status should be 200

    Examples:
      | contentType                       |
      | application/json                  |
      | application/xml                   |
      | application/x-www-form-urlencoded |

  @updatePet @invalid-input
  Scenario: Update a pet with an invalid ID
    Given an authenticated client with OAuth scopes "write:pets,read:pets"
    And the request header "Content-Type" is "application/json"
    And the request body is:
      """
      { "id": "not-a-number", "name": "doggie", "photoUrls": ["https://example.com/doggie.png"] }
      """
    When I send a PUT request to "/pet"
    Then the response status should be 400

  @updatePet @not-found
  Scenario: Update a pet that does not exist
    Given an authenticated client with OAuth scopes "write:pets,read:pets"
    And no pet exists with id 987654321
    And the request header "Content-Type" is "application/json"
    And the request body is:
      """
      { "id": 987654321, "name": "ghost", "photoUrls": ["https://example.com/ghost.png"] }
      """
    When I send a PUT request to "/pet"
    Then the response status should be 404

  @updatePet @validation
  Scenario Outline: Update a pet with a body failing validation (<case>)
    Given an authenticated client with OAuth scopes "write:pets,read:pets"
    And a pet exists with id 10
    And the request header "Content-Type" is "application/json"
    And the request body is:
      """
      <body>
      """
    When I send a PUT request to "/pet"
    Then the response status should be 422

    Examples:
      | case                     | body                                                                    |
      | missing name             | { "id": 10, "photoUrls": ["https://example.com/doggie.png"] }           |
      | missing photoUrls        | { "id": 10, "name": "doggie" }                                          |
      | missing name & photoUrls | { "id": 10, "status": "available" }                                     |
      | photoUrls not an array   | { "id": 10, "name": "doggie", "photoUrls": "https://example.com/x.png" } |

  @updatePet @auth
  Scenario Outline: Update a pet with <authCase>
    Given <authSetup>
    And a pet exists with id 10
    And the request header "Content-Type" is "application/json"
    And the request body is a valid "Pet" with id 10
    When I send a PUT request to "/pet"
    Then the response status should be <status>

    Examples:
      | authCase                   | authSetup                                                    | status |
      | no OAuth token             | an unauthenticated client                                    | 401    |
      | an expired OAuth token     | a client with an expired OAuth token                         | 401    |
      | an invalid OAuth token     | a client with an invalid OAuth token                         | 401    |
      | missing write:pets scope   | an authenticated client with OAuth scopes "read:pets"        | 403    |

  # ---------------------------------------------------------------------------
  # POST /pet (addPet)
  # ---------------------------------------------------------------------------

  @addPet @success
  Scenario: Add a new pet successfully
    Given an authenticated client with OAuth scopes "write:pets,read:pets"
    And the request header "Content-Type" is "application/json"
    And the request body is:
      """
      {
        "id": 1001,
        "name": "rex",
        "category": { "id": 1, "name": "Dogs" },
        "photoUrls": ["https://example.com/rex.png"],
        "tags": [{ "id": 2, "name": "tag2" }],
        "status": "available"
      }
      """
    When I send a POST request to "/pet"
    Then the response status should be 200
    And the response body should match the "Pet" schema
    And the response body field "name" should equal "rex"
    And the response body field "status" should equal "available"

  @addPet @success
  Scenario Outline: Add a new pet using <contentType>
    Given an authenticated client with OAuth scopes "write:pets,read:pets"
    And the request header "Content-Type" is "<contentType>"
    And the request body is a valid "Pet" with id 1002 encoded as "<contentType>"
    When I send a POST request to "/pet"
    Then the response status should be 200

    Examples:
      | contentType                       |
      | application/json                  |
      | application/xml                   |
      | application/x-www-form-urlencoded |

  @addPet @invalid-input
  Scenario Outline: Add a pet with invalid input (<case>)
    Given an authenticated client with OAuth scopes "write:pets,read:pets"
    And the request header "Content-Type" is "application/json"
    And the request body is:
      """
      <body>
      """
    When I send a POST request to "/pet"
    Then the response status should be 400

    Examples:
      | case               | body                                                                  |
      | malformed JSON     | { "id": 1003, "name": "rex", "photoUrls": [                           |
      | non-integer id     | { "id": "abc", "name": "rex", "photoUrls": ["https://example.com/r"] } |
      | body is not object | "just a string"                                                       |

  @addPet @invalid-input
  Scenario: Add a pet with an empty request body
    Given an authenticated client with OAuth scopes "write:pets,read:pets"
    And the request header "Content-Type" is "application/json"
    And the request body is empty
    When I send a POST request to "/pet"
    Then the response status should be 400

  @addPet @validation
  Scenario Outline: Add a pet with a body failing validation (<case>)
    Given an authenticated client with OAuth scopes "write:pets,read:pets"
    And the request header "Content-Type" is "application/json"
    And the request body is:
      """
      <body>
      """
    When I send a POST request to "/pet"
    Then the response status should be 422

    Examples:
      | case                | body                                                                                   |
      | missing name        | { "id": 1004, "photoUrls": ["https://example.com/r.png"] }                             |
      | missing photoUrls   | { "id": 1004, "name": "rex" }                                                          |
      | invalid status enum | { "id": 1004, "name": "rex", "photoUrls": ["https://example.com/r.png"], "status": "lost" } |

  @addPet @auth
  Scenario Outline: Add a pet with <authCase>
    Given <authSetup>
    And the request header "Content-Type" is "application/json"
    And the request body is a valid "Pet" with id 1005
    When I send a POST request to "/pet"
    Then the response status should be <status>

    Examples:
      | authCase                 | authSetup                                             | status |
      | no OAuth token           | an unauthenticated client                             | 401    |
      | an expired OAuth token   | a client with an expired OAuth token                  | 401    |
      | missing write:pets scope | an authenticated client with OAuth scopes "read:pets" | 403    |

  # ---------------------------------------------------------------------------
  # GET /pet/findByStatus (findPetsByStatus)
  # ---------------------------------------------------------------------------

  @findPetsByStatus @success
  Scenario Outline: Find pets by a single status "<status>"
    Given an authenticated client with OAuth scopes "write:pets,read:pets"
    And the query parameter "status" is "<status>"
    When I send a GET request to "/pet/findByStatus"
    Then the response status should be 200
    And the response body should be an array of "Pet"
    And every item in the response body should have field "status" equal to "<status>"

    Examples:
      | status    |
      | available |
      | pending   |
      | sold      |

  @findPetsByStatus @success
  Scenario Outline: Find pets by multiple comma-separated statuses "<statuses>"
    Given an authenticated client with OAuth scopes "write:pets,read:pets"
    And the query parameter "status" is "<statuses>"
    When I send a GET request to "/pet/findByStatus"
    Then the response status should be 200
    And the response body should be an array of "Pet"
    And every item in the response body should have field "status" in "<statuses>"

    Examples:
      | statuses               |
      | available,pending      |
      | pending,sold           |
      | available,pending,sold |

  @findPetsByStatus @success
  Scenario: Find pets by status using repeated (exploded) query parameters
    Given an authenticated client with OAuth scopes "write:pets,read:pets"
    And the query parameter "status" has values "available" and "sold"
    When I send a GET request to "/pet/findByStatus"
    Then the response status should be 200
    And every item in the response body should have field "status" in "available,sold"

  @findPetsByStatus @invalid-input
  Scenario Outline: Find pets by an invalid status value "<status>"
    Given an authenticated client with OAuth scopes "write:pets,read:pets"
    And the query parameter "status" is "<status>"
    When I send a GET request to "/pet/findByStatus"
    Then the response status should be 400

    Examples:
      | status            |
      | lost              |
      | AVAILABLE         |
      | available,unknown |
      | 123               |

  @findPetsByStatus @invalid-input
  Scenario: Find pets by status without the required "status" parameter
    Given an authenticated client with OAuth scopes "write:pets,read:pets"
    When I send a GET request to "/pet/findByStatus"
    Then the response status should be 400

  @findPetsByStatus @boundary
  Scenario: Find pets by status with an empty "status" parameter
    Given an authenticated client with OAuth scopes "write:pets,read:pets"
    And the query parameter "status" is ""
    When I send a GET request to "/pet/findByStatus"
    Then the response status should be 400

  @findPetsByStatus @auth
  Scenario Outline: Find pets by status with <authCase>
    Given <authSetup>
    And the query parameter "status" is "available"
    When I send a GET request to "/pet/findByStatus"
    Then the response status should be <status>

    Examples:
      | authCase                | authSetup                                              | status |
      | no OAuth token          | an unauthenticated client                              | 401    |
      | an expired OAuth token  | a client with an expired OAuth token                   | 401    |
      | missing read:pets scope | an authenticated client with OAuth scopes "write:pets" | 403    |

  # ---------------------------------------------------------------------------
  # GET /pet/findByTags (findPetsByTags)
  # ---------------------------------------------------------------------------

  @findPetsByTags @success
  Scenario: Find pets by a single tag
    Given an authenticated client with OAuth scopes "write:pets,read:pets"
    And the query parameter "tags" is "tag1"
    When I send a GET request to "/pet/findByTags"
    Then the response status should be 200
    And the response body should be an array of "Pet"
    And every item in the response body should have a tag named "tag1"

  @findPetsByTags @success
  Scenario Outline: Find pets by multiple tags "<tags>"
    Given an authenticated client with OAuth scopes "write:pets,read:pets"
    And the query parameter "tags" is "<tags>"
    When I send a GET request to "/pet/findByTags"
    Then the response status should be 200
    And the response body should be an array of "Pet"
    And every item in the response body should have at least one tag named in "<tags>"

    Examples:
      | tags           |
      | tag1,tag2      |
      | tag1,tag2,tag3 |

  @findPetsByTags @success
  Scenario: Find pets by tags using repeated (exploded) query parameters
    Given an authenticated client with OAuth scopes "write:pets,read:pets"
    And the query parameter "tags" has values "tag1" and "tag2"
    When I send a GET request to "/pet/findByTags"
    Then the response status should be 200
    And the response body should be an array of "Pet"

  @findPetsByTags @invalid-input
  Scenario Outline: Find pets by an invalid tag value "<tags>"
    Given an authenticated client with OAuth scopes "write:pets,read:pets"
    And the query parameter "tags" is "<tags>"
    When I send a GET request to "/pet/findByTags"
    Then the response status should be 400

    Examples:
      | tags         |
      | ,            |
      | tag1,,tag2   |
      | %00          |

  @findPetsByTags @invalid-input
  Scenario: Find pets by tags without the required "tags" parameter
    Given an authenticated client with OAuth scopes "write:pets,read:pets"
    When I send a GET request to "/pet/findByTags"
    Then the response status should be 400

  @findPetsByTags @auth
  Scenario Outline: Find pets by tags with <authCase>
    Given <authSetup>
    And the query parameter "tags" is "tag1"
    When I send a GET request to "/pet/findByTags"
    Then the response status should be <status>

    Examples:
      | authCase                | authSetup                                              | status |
      | no OAuth token          | an unauthenticated client                              | 401    |
      | an expired OAuth token  | a client with an expired OAuth token                   | 401    |
      | missing read:pets scope | an authenticated client with OAuth scopes "write:pets" | 403    |

  # ---------------------------------------------------------------------------
  # GET /pet/{petId} (getPetById)
  # ---------------------------------------------------------------------------

  @getPetById @success
  Scenario: Get a pet by ID using OAuth (petstore_auth)
    Given an authenticated client with OAuth scopes "write:pets,read:pets"
    And a pet exists with id 10
    When I send a GET request to "/pet/10"
    Then the response status should be 200
    And the response body should match the "Pet" schema
    And the response body field "id" should equal 10

  @getPetById @success
  Scenario: Get a pet by ID using an API key (api_key)
    Given a client with the "api_key" header set to a valid API key
    And a pet exists with id 10
    When I send a GET request to "/pet/10"
    Then the response status should be 200
    And the response body should match the "Pet" schema
    And the response body field "id" should equal 10

  @getPetById @success
  Scenario: Get a pet by ID as XML
    Given an authenticated client with OAuth scopes "write:pets,read:pets"
    And a pet exists with id 10
    And the request header "Accept" is "application/xml"
    When I send a GET request to "/pet/10"
    Then the response status should be 200
    And the response header "Content-Type" should contain "application/xml"

  @getPetById @invalid-input
  Scenario Outline: Get a pet by an invalid ID "<petId>"
    Given an authenticated client with OAuth scopes "write:pets,read:pets"
    When I send a GET request to "/pet/<petId>"
    Then the response status should be 400

    Examples:
      | petId |
      | abc   |
      | 1.5   |
      | -1    |
      | 10abc |
      | true  |

  @getPetById @not-found
  Scenario: Get a pet that does not exist
    Given an authenticated client with OAuth scopes "write:pets,read:pets"
    And no pet exists with id 987654321
    When I send a GET request to "/pet/987654321"
    Then the response status should be 404

  @getPetById @auth
  Scenario Outline: Get a pet by ID with <authCase>
    Given <authSetup>
    And a pet exists with id 10
    When I send a GET request to "/pet/10"
    Then the response status should be <status>

    Examples:
      | authCase                            | authSetup                                                | status |
      | no credentials at all               | an unauthenticated client                                | 401    |
      | an invalid api_key header           | a client with the "api_key" header set to "invalid-key"  | 401    |
      | an empty api_key header             | a client with the "api_key" header set to ""             | 401    |
      | an expired OAuth token              | a client with an expired OAuth token                     | 401    |
      | an invalid OAuth token              | a client with an invalid OAuth token                     | 401    |
      | OAuth token without read:pets scope | an authenticated client with OAuth scopes "write:pets"   | 403    |

  # ---------------------------------------------------------------------------
  # POST /pet/{petId} (updatePetWithForm)
  # ---------------------------------------------------------------------------

  @updatePetWithForm @success
  Scenario Outline: Update a pet with form data (<case>)
    Given an authenticated client with OAuth scopes "write:pets,read:pets"
    And a pet exists with id 10
    And the query parameters are:
      | name   | <name>   |
      | status | <status> |
    When I send a POST request to "/pet/10"
    Then the response status should be 200
    And the response body should match the "Pet" schema
    And the response body field "name" should equal "<expectedName>"
    And the response body field "status" should equal "<expectedStatus>"

    Examples:
      | case             | name    | status    | expectedName | expectedStatus |
      | name and status  | buddy   | pending   | buddy        | pending        |
      | status sold      | buddy   | sold      | buddy        | sold           |
      | status available | doggie  | available | doggie       | available      |

  @updatePetWithForm @success
  Scenario: Update only the name of a pet with form data
    Given an authenticated client with OAuth scopes "write:pets,read:pets"
    And a pet exists with id 10
    And the query parameter "name" is "max"
    When I send a POST request to "/pet/10"
    Then the response status should be 200
    And the response body field "name" should equal "max"

  @updatePetWithForm @success
  Scenario: Update only the status of a pet with form data
    Given an authenticated client with OAuth scopes "write:pets,read:pets"
    And a pet exists with id 10
    And the query parameter "status" is "sold"
    When I send a POST request to "/pet/10"
    Then the response status should be 200
    And the response body field "status" should equal "sold"

  @updatePetWithForm @invalid-input
  Scenario Outline: Update a pet with form data and invalid input (<case>)
    Given an authenticated client with OAuth scopes "write:pets,read:pets"
    And the query parameter "status" is "<status>"
    When I send a POST request to "/pet/<petId>"
    Then the response status should be 400

    Examples:
      | case                | petId | status    |
      | non-integer petId   | abc   | available |
      | negative petId      | -5    | available |
      | invalid status enum | 10    | lost      |

  @updatePetWithForm @auth
  Scenario Outline: Update a pet with form data with <authCase>
    Given <authSetup>
    And a pet exists with id 10
    And the query parameter "name" is "buddy"
    When I send a POST request to "/pet/10"
    Then the response status should be <status>

    Examples:
      | authCase                 | authSetup                                             | status |
      | no OAuth token           | an unauthenticated client                             | 401    |
      | an expired OAuth token   | a client with an expired OAuth token                  | 401    |
      | missing write:pets scope | an authenticated client with OAuth scopes "read:pets" | 403    |

  # ---------------------------------------------------------------------------
  # DELETE /pet/{petId} (deletePet)
  # ---------------------------------------------------------------------------

  @deletePet @success
  Scenario: Delete a pet successfully
    Given an authenticated client with OAuth scopes "write:pets,read:pets"
    And a pet exists with id 2001
    When I send a DELETE request to "/pet/2001"
    Then the response status should be 200
    And a subsequent GET request to "/pet/2001" should return status 404

  @deletePet @success
  Scenario: Delete a pet with the optional api_key header
    Given an authenticated client with OAuth scopes "write:pets,read:pets"
    And a pet exists with id 2002
    And the request header "api_key" is "special-key"
    When I send a DELETE request to "/pet/2002"
    Then the response status should be 200

  @deletePet @invalid-input
  Scenario Outline: Delete a pet with an invalid pet value "<petId>"
    Given an authenticated client with OAuth scopes "write:pets,read:pets"
    When I send a DELETE request to "/pet/<petId>"
    Then the response status should be 400

    Examples:
      | petId |
      | abc   |
      | 1.5   |
      | -1    |

  @deletePet @auth
  Scenario Outline: Delete a pet with <authCase>
    Given <authSetup>
    And a pet exists with id 2003
    When I send a DELETE request to "/pet/2003"
    Then the response status should be <status>
    And the pet with id 2003 should still exist

    Examples:
      | authCase                      | authSetup                                                   | status |
      | no OAuth token                | an unauthenticated client                                   | 401    |
      | only an api_key header        | a client with the "api_key" header set to a valid API key   | 401    |
      | an expired OAuth token        | a client with an expired OAuth token                        | 401    |
      | missing write:pets scope      | an authenticated client with OAuth scopes "read:pets"       | 403    |

  # ---------------------------------------------------------------------------
  # POST /pet/{petId}/uploadImage (uploadFile)
  # ---------------------------------------------------------------------------

  @uploadFile @success
  Scenario: Upload an image for a pet
    Given an authenticated client with OAuth scopes "write:pets,read:pets"
    And a pet exists with id 10
    And the request header "Content-Type" is "application/octet-stream"
    And the request body is the binary contents of file "fixtures/doggie.png"
    When I send a POST request to "/pet/10/uploadImage"
    Then the response status should be 200
    And the response body should match the "ApiResponse" schema

  @uploadFile @success
  Scenario: Upload an image for a pet with additional metadata
    Given an authenticated client with OAuth scopes "write:pets,read:pets"
    And a pet exists with id 10
    And the query parameter "additionalMetadata" is "front-profile"
    And the request header "Content-Type" is "application/octet-stream"
    And the request body is the binary contents of file "fixtures/doggie.png"
    When I send a POST request to "/pet/10/uploadImage"
    Then the response status should be 200
    And the response body should match the "ApiResponse" schema
    And the response body field "message" should contain "front-profile"

  @uploadFile @invalid-input
  Scenario: Upload an image without a file
    Given an authenticated client with OAuth scopes "write:pets,read:pets"
    And a pet exists with id 10
    And the request header "Content-Type" is "application/octet-stream"
    And the request body is empty
    When I send a POST request to "/pet/10/uploadImage"
    Then the response status should be 400

  @uploadFile @not-found
  Scenario: Upload an image for a pet that does not exist
    Given an authenticated client with OAuth scopes "write:pets,read:pets"
    And no pet exists with id 987654321
    And the request header "Content-Type" is "application/octet-stream"
    And the request body is the binary contents of file "fixtures/doggie.png"
    When I send a POST request to "/pet/987654321/uploadImage"
    Then the response status should be 404

  @uploadFile @auth
  Scenario Outline: Upload an image with <authCase>
    Given <authSetup>
    And a pet exists with id 10
    And the request header "Content-Type" is "application/octet-stream"
    And the request body is the binary contents of file "fixtures/doggie.png"
    When I send a POST request to "/pet/10/uploadImage"
    Then the response status should be <status>

    Examples:
      | authCase                 | authSetup                                             | status |
      | no OAuth token           | an unauthenticated client                             | 401    |
      | an expired OAuth token   | a client with an expired OAuth token                  | 401    |
      | missing write:pets scope | an authenticated client with OAuth scopes "read:pets" | 403    |

  # ---------------------------------------------------------------------------
  # Boundary scenarios
  # ---------------------------------------------------------------------------

  @getPetById @boundary
  Scenario Outline: Get a pet with boundary petId <petId>
    Given an authenticated client with OAuth scopes "write:pets,read:pets"
    When I send a GET request to "/pet/<petId>"
    Then the response status should be one of "<statuses>"

    Examples:
      | petId                | statuses | note                                  |
      | 0                    | 400,404  | zero is not a valid pet ID            |
      | -1                   | 400      | negative ID                           |
      | -9223372036854775808 | 400      | int64 minimum                         |
      | 9223372036854775807  | 200,404  | int64 maximum is a valid integer      |
      | 9223372036854775808  | 400      | int64 maximum + 1 overflows           |
      | 99999999999999999999 | 400      | far beyond int64                      |

  @deletePet @boundary
  Scenario Outline: Delete a pet with boundary petId <petId>
    Given an authenticated client with OAuth scopes "write:pets,read:pets"
    When I send a DELETE request to "/pet/<petId>"
    Then the response status should be one of "<statuses>"

    Examples:
      | petId               | statuses |
      | 0                   | 400,404  |
      | -1                  | 400      |
      | 9223372036854775807 | 200,404  |
      | 9223372036854775808 | 400      |

  @addPet @boundary
  Scenario Outline: Add a pet with boundary id <id>
    Given an authenticated client with OAuth scopes "write:pets,read:pets"
    And the request header "Content-Type" is "application/json"
    And the request body is:
      """
      { "id": <id>, "name": "edge", "photoUrls": ["https://example.com/edge.png"] }
      """
    When I send a POST request to "/pet"
    Then the response status should be one of "<statuses>"

    Examples:
      | id                   | statuses    |
      | 0                    | 200,400,422 |
      | -1                   | 400,422     |
      | 9223372036854775807  | 200         |
      | 9223372036854775808  | 400,422     |

  @addPet @boundary
  Scenario: Add a pet with an empty photoUrls array
    Given an authenticated client with OAuth scopes "write:pets,read:pets"
    And the request header "Content-Type" is "application/json"
    And the request body is:
      """
      { "id": 3001, "name": "nophoto", "photoUrls": [] }
      """
    When I send a POST request to "/pet"
    Then the response status should be 200
    And the response body field "photoUrls" should be an empty array

  @updatePet @boundary
  Scenario: Update a pet with an empty photoUrls array
    Given an authenticated client with OAuth scopes "write:pets,read:pets"
    And a pet exists with id 10
    And the request header "Content-Type" is "application/json"
    And the request body is:
      """
      { "id": 10, "name": "doggie", "photoUrls": [] }
      """
    When I send a PUT request to "/pet"
    Then the response status should be 200
    And the response body field "photoUrls" should be an empty array

  @addPet @updatePet @boundary @validation
  Scenario Outline: <method> a pet with an invalid status enum "<status>" in the request body
    Given an authenticated client with OAuth scopes "write:pets,read:pets"
    And a pet exists with id 10
    And the request header "Content-Type" is "application/json"
    And the request body is:
      """
      { "id": 10, "name": "doggie", "photoUrls": ["https://example.com/doggie.png"], "status": "<status>" }
      """
    When I send a <method> request to "/pet"
    Then the response status should be one of "400,422"

    Examples:
      | method | status    |
      | POST   | lost      |
      | POST   | AVAILABLE |
      | POST   |           |
      | PUT    | adopted   |
      | PUT    | Sold      |
