@store
Feature: Store API
  As an API consumer
  I want to view inventory and manage purchase orders
  So that I can buy pets from the Swagger Petstore

  Source: src/main/resources/openapi.yaml (OpenAPI 3.0.4)
  Security: GET /store/inventory requires api_key (header);
            order endpoints declare no security requirement.

  Background:
    Given the API base URL is "https://petstore3.swagger.io/api/v3"
    And the request header "Accept" is "application/json"

  # ---------------------------------------------------------------------------
  # GET /store/inventory (getInventory)
  # ---------------------------------------------------------------------------

  @getInventory @success
  Scenario: Get pet inventory by status
    Given a client with the "api_key" header set to a valid API key
    When I send a GET request to "/store/inventory"
    Then the response status should be 200
    And the response body should be a JSON object
    And every value in the response body should be an int32 integer
    And the response body may contain the keys "available,pending,sold"

  @getInventory @auth
  Scenario Outline: Get pet inventory with <authCase>
    Given <authSetup>
    When I send a GET request to "/store/inventory"
    Then the response status should be 401

    Examples:
      | authCase                        | authSetup                                                 |
      | no api_key header               | an unauthenticated client                                 |
      | an invalid api_key header       | a client with the "api_key" header set to "invalid-key"   |
      | an empty api_key header         | a client with the "api_key" header set to ""              |
      | api_key sent as query parameter | a client with the query parameter "api_key" set to a valid API key |

  # ---------------------------------------------------------------------------
  # POST /store/order (placeOrder)
  # ---------------------------------------------------------------------------

  @placeOrder @success
  Scenario: Place an order successfully
    Given an unauthenticated client
    And the request header "Content-Type" is "application/json"
    And the request body is:
      """
      {
        "id": 10,
        "petId": 198772,
        "quantity": 7,
        "shipDate": "2026-12-14T10:00:00.000Z",
        "status": "approved",
        "complete": true
      }
      """
    When I send a POST request to "/store/order"
    Then the response status should be 200
    And the response body should match the "Order" schema
    And the response body field "id" should equal 10
    And the response body field "status" should equal "approved"

  @placeOrder @success
  Scenario Outline: Place an order with status "<status>"
    Given an unauthenticated client
    And the request header "Content-Type" is "application/json"
    And the request body is:
      """
      { "id": 11, "petId": 198772, "quantity": 1, "status": "<status>", "complete": false }
      """
    When I send a POST request to "/store/order"
    Then the response status should be 200
    And the response body field "status" should equal "<status>"

    Examples:
      | status    |
      | placed    |
      | approved  |
      | delivered |

  @placeOrder @success
  Scenario Outline: Place an order using <contentType>
    Given an unauthenticated client
    And the request header "Content-Type" is "<contentType>"
    And the request body is a valid "Order" with id 12 encoded as "<contentType>"
    When I send a POST request to "/store/order"
    Then the response status should be 200

    Examples:
      | contentType                       |
      | application/json                  |
      | application/xml                   |
      | application/x-www-form-urlencoded |

  @placeOrder @invalid-input
  Scenario Outline: Place an order with invalid input (<case>)
    Given an unauthenticated client
    And the request header "Content-Type" is "application/json"
    And the request body is:
      """
      <body>
      """
    When I send a POST request to "/store/order"
    Then the response status should be 400

    Examples:
      | case                 | body                                                    |
      | malformed JSON       | { "id": 13, "petId": 198772,                            |
      | non-integer id       | { "id": "abc", "petId": 198772, "quantity": 1 }         |
      | non-integer petId    | { "id": 13, "petId": "dog", "quantity": 1 }             |
      | non-integer quantity | { "id": 13, "petId": 198772, "quantity": "seven" }      |
      | non-boolean complete | { "id": 13, "petId": 198772, "complete": "yes" }        |
      | body is an array     | [ { "id": 13, "petId": 198772 } ]                       |

  @placeOrder @invalid-input
  Scenario: Place an order with an empty request body
    Given an unauthenticated client
    And the request header "Content-Type" is "application/json"
    And the request body is empty
    When I send a POST request to "/store/order"
    Then the response status should be 400

  @placeOrder @validation
  Scenario Outline: Place an order with an invalid status enum "<status>"
    Given an unauthenticated client
    And the request header "Content-Type" is "application/json"
    And the request body is:
      """
      { "id": 14, "petId": 198772, "quantity": 1, "status": "<status>" }
      """
    When I send a POST request to "/store/order"
    Then the response status should be 422

    Examples:
      | status    |
      | shipped   |
      | cancelled |
      | PLACED    |
      | Approved  |

  @placeOrder @validation
  Scenario Outline: Place an order with a malformed shipDate "<shipDate>"
    Given an unauthenticated client
    And the request header "Content-Type" is "application/json"
    And the request body is:
      """
      { "id": 15, "petId": 198772, "quantity": 1, "shipDate": "<shipDate>", "status": "placed" }
      """
    When I send a POST request to "/store/order"
    Then the response status should be 422

    Examples:
      | shipDate             |
      | not-a-date           |
      | 2026-13-01T00:00:00Z |
      | 2026-12-32T00:00:00Z |
      | 2026-12-14 10:00     |
      | 14/12/2026           |
      | 2026-12-14T25:00:00Z |

  # ---------------------------------------------------------------------------
  # GET /store/order/{orderId} (getOrderById)
  # Spec: valid response for integer IDs <= 5 or > 10; other values raise errors.
  # ---------------------------------------------------------------------------

  @getOrderById @success
  Scenario Outline: Get an order by a valid ID <orderId>
    Given an unauthenticated client
    And an order exists with id <orderId>
    When I send a GET request to "/store/order/<orderId>"
    Then the response status should be 200
    And the response body should match the "Order" schema
    And the response body field "id" should equal <orderId>

    Examples:
      | orderId |
      | 1       |
      | 3       |
      | 5       |
      | 11      |
      | 100     |

  @getOrderById @success
  Scenario: Get an order by ID as XML
    Given an unauthenticated client
    And an order exists with id 3
    And the request header "Accept" is "application/xml"
    When I send a GET request to "/store/order/3"
    Then the response status should be 200
    And the response header "Content-Type" should contain "application/xml"

  @getOrderById @error
  Scenario Outline: Get an order by an ID in the error range 6-10 (<orderId>)
    Given an unauthenticated client
    When I send a GET request to "/store/order/<orderId>"
    Then the response status should be one of "400,404"

    Examples:
      | orderId |
      | 6       |
      | 7       |
      | 8       |
      | 9       |
      | 10      |

  @getOrderById @invalid-input
  Scenario Outline: Get an order by a non-integer ID "<orderId>"
    Given an unauthenticated client
    When I send a GET request to "/store/order/<orderId>"
    Then the response status should be 400

    Examples:
      | orderId |
      | abc     |
      | 1.5     |
      | 5abc    |
      | true    |

  @getOrderById @not-found
  Scenario: Get an order that does not exist
    Given an unauthenticated client
    And no order exists with id 4
    When I send a GET request to "/store/order/4"
    Then the response status should be 404

  # ---------------------------------------------------------------------------
  # DELETE /store/order/{orderId} (deleteOrder)
  # Spec: valid response for integer IDs < 1000; >= 1000 or non-integers error.
  # ---------------------------------------------------------------------------

  @deleteOrder @success
  Scenario Outline: Delete an order with a valid ID <orderId>
    Given an unauthenticated client
    And an order exists with id <orderId>
    When I send a DELETE request to "/store/order/<orderId>"
    Then the response status should be 200
    And a subsequent GET request to "/store/order/<orderId>" should return status 404

    Examples:
      | orderId |
      | 1       |
      | 5       |
      | 500     |

  @deleteOrder @error
  Scenario Outline: Delete an order with an ID at or above 1000 (<orderId>)
    Given an unauthenticated client
    When I send a DELETE request to "/store/order/<orderId>"
    Then the response status should be one of "400,404"

    Examples:
      | orderId             |
      | 1000                |
      | 1001                |
      | 50000               |
      | 9223372036854775807 |

  @deleteOrder @invalid-input
  Scenario Outline: Delete an order with a non-integer ID "<orderId>"
    Given an unauthenticated client
    When I send a DELETE request to "/store/order/<orderId>"
    Then the response status should be 400

    Examples:
      | orderId |
      | abc     |
      | 1.5     |
      | 10abc   |

  @deleteOrder @not-found
  Scenario: Delete an order that does not exist
    Given an unauthenticated client
    And no order exists with id 999
    When I send a DELETE request to "/store/order/999"
    Then the response status should be 404

  # ---------------------------------------------------------------------------
  # Boundary scenarios
  # ---------------------------------------------------------------------------

  @getOrderById @boundary
  Scenario Outline: Get an order at the boundary ID <orderId>
    Given an unauthenticated client
    And an order exists with id <orderId>
    When I send a GET request to "/store/order/<orderId>"
    Then the response status should be one of "<statuses>"

    Examples:
      | orderId | statuses | note                              |
      | 5       | 200      | upper edge of the valid low range  |
      | 6       | 400,404  | lower edge of the error range      |
      | 10      | 400,404  | upper edge of the error range      |
      | 11      | 200      | lower edge of the valid high range |
      | 0       | 200,404  | zero (<= 5)                        |
      | -1      | 400,404  | negative ID                        |

  @deleteOrder @boundary
  Scenario Outline: Delete an order at the boundary ID <orderId>
    Given an unauthenticated client
    And an order exists with id <orderId>
    When I send a DELETE request to "/store/order/<orderId>"
    Then the response status should be one of "<statuses>"

    Examples:
      | orderId | statuses | note                         |
      | 999     | 200      | largest valid ID (< 1000)    |
      | 1000    | 400,404  | smallest invalid ID (>= 1000) |
      | 0       | 200,404  | zero                         |
      | -1      | 400,404  | negative ID                  |

  @placeOrder @boundary
  Scenario Outline: Place an order with boundary quantity <quantity>
    Given an unauthenticated client
    And the request header "Content-Type" is "application/json"
    And the request body is:
      """
      { "id": 16, "petId": 198772, "quantity": <quantity>, "status": "placed" }
      """
    When I send a POST request to "/store/order"
    Then the response status should be one of "<statuses>"

    Examples:
      | quantity    | statuses    | note                          |
      | 0           | 200,400,422 | zero quantity                 |
      | -1          | 400,422     | negative quantity             |
      | -100        | 400,422     | large negative quantity       |
      | 1           | 200         | smallest positive quantity    |
      | 2147483647  | 200,400,422 | int32 maximum                 |
      | 2147483648  | 400,422     | int32 maximum + 1 overflows   |
