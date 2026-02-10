# EduMarket API Contracts

> **Version**: 1.0  
> **Base URL**: `/api/v1`  
> **Content-Type**: `application/json`

---

## Common Error Response Schema

All error responses follow this structure:

```json
{
  "detail": "string"
}
```

**Swift Model**:
```swift
struct APIError: Decodable {
    let detail: String
}
```

---

## 1. POST /api/v1/auth/register

**Description**: Register a new user

### Headers
| Header | Value | Required |
|--------|-------|----------|
| Content-Type | application/json | Yes |

### Request Body Schema
```json
{
  "email": "string",           // required, valid email format
  "password": "string",        // required
  "full_name": "string",       // required
  "birth_date": "YYYY-MM-DD",  // required, ISO date string
  "grade": "string"            // optional, nullable
}
```

### Success Response Schema (201 Created)
```json
{
  "id": 0,              // required, Int
  "email": "string",    // required, String
  "full_name": "string", // required, String
  "role": "string"      // required, String (STUDENT | PROVIDER | ADMIN)
}
```

### HTTP Status Codes
| Status | Meaning |
|--------|---------|
| 201 | Created successfully |
| 400 | Email already exists |
| 422 | Invalid data format |

---

## 2. POST /api/v1/auth/login

**Description**: Login, returns JWT token

### Headers
| Header | Value | Required |
|--------|-------|----------|
| Content-Type | application/json | Yes |

### Request Body Schema
```json
{
  "email": "string",    // required
  "password": "string"  // required
}
```

### Success Response Schema (200 OK)
```json
{
  "access_token": "string",  // required, JWT token
  "token_type": "string"     // required, always "bearer"
}
```

### HTTP Status Codes
| Status | Meaning |
|--------|---------|
| 200 | Login successful |
| 401 | Invalid email/password |
| 422 | Invalid format |

---

## 3. GET /api/v1/auth/me

**Description**: Get current authenticated user

### Headers
| Header | Value | Required |
|--------|-------|----------|
| Authorization | Bearer \<token\> | Yes |

### Success Response Schema (200 OK)
```json
{
  "id": 0,                   // required, Int
  "email": "string",         // required, String
  "full_name": "string",     // required, String
  "role": "string",          // required, String (STUDENT | PROVIDER | ADMIN)
  "birth_date": "YYYY-MM-DD", // optional, nullable, String (ISO date)
  "grade": "string"          // optional, nullable, String
}
```

### HTTP Status Codes
| Status | Meaning |
|--------|---------|
| 200 | Success |
| 401 | Token invalid/expired |

---

## 4. GET /api/v1/providers

**Description**: Get list of all providers (schools and tutors)

### Headers
| Header | Value | Required |
|--------|-------|----------|
| Content-Type | application/json | No |

### Query Parameters
| Name | Type | Required | Description |
|------|------|----------|-------------|
| type | string | No | Filter by type: `SCHOOL` or `TUTOR` |
| city | string | No | Filter by city name |
| subject_id | int | No | Filter by subject ID |

### Success Response Schema (200 OK)
```json
[
  {
    "id": 0,           // required, Int
    "name": "string",  // required, String
    "type": "string",  // required, String (SCHOOL | TUTOR)
    "city": "string",  // optional, nullable, String
    "rating": 0.0      // optional, nullable, Double
  }
]
```

### HTTP Status Codes
| Status | Meaning |
|--------|---------|
| 200 | Success |
| 400 | Invalid filter parameters |

---

## 5. GET /api/v1/providers/{provider_id}

**Description**: Get detailed provider information

### Headers
| Header | Value | Required |
|--------|-------|----------|
| Content-Type | application/json | No |

### Path Parameters
| Name | Type | Required | Description |
|------|------|----------|-------------|
| provider_id | int | Yes | Provider ID |

### Success Response Schema (200 OK)
```json
{
  "id": 0,               // required, Int
  "name": "string",      // required, String
  "type": "string",      // required, String (SCHOOL | TUTOR)
  "city": "string",      // optional, nullable, String
  "latitude": 0.0,       // optional, nullable, Double
  "longitude": 0.0,      // optional, nullable, Double
  "bio_short": "string", // optional, nullable, String
  "rating": 0.0,         // optional, nullable, Double
  "reviews_count": 0     // optional, Int (default 0)
}
```

### HTTP Status Codes
| Status | Meaning |
|--------|---------|
| 200 | Success |
| 404 | Provider not found |

---

## 6. GET /api/v1/providers/{provider_id}/courses

**Description**: Get list of courses for a provider

### Headers
| Header | Value | Required |
|--------|-------|----------|
| Content-Type | application/json | No |

### Path Parameters
| Name | Type | Required | Description |
|------|------|----------|-------------|
| provider_id | int | Yes | Provider ID |

### Success Response Schema (200 OK)
```json
[
  {
    "id": 0,            // required, Int
    "title": "string",  // required, String
    "subject": {        // optional, nullable, nested object
      "id": 0,          // required, Int
      "name": "string"  // required, String
    },
    "mode": "string",   // required, String (ONLINE | OFFLINE)
    "is_active": true   // required, Bool
  }
]
```

### HTTP Status Codes
| Status | Meaning |
|--------|---------|
| 200 | Success |
| 404 | Provider not found |

---

## 7. GET /api/v1/courses/{course_id}

**Description**: Get detailed course information

### Headers
| Header | Value | Required |
|--------|-------|----------|
| Content-Type | application/json | No |

### Path Parameters
| Name | Type | Required | Description |
|------|------|----------|-------------|
| course_id | int | Yes | Course ID |

### Success Response Schema (200 OK)
```json
{
  "id": 0,                   // required, Int
  "title": "string",         // required, String
  "description": "string",   // optional, nullable, String
  "subject": {               // optional, nullable, nested object
    "id": 0,                 // required, Int
    "name": "string"         // required, String
  },
  "provider": {              // optional, nullable, nested object
    "id": 0,                 // required, Int
    "name": "string",        // required, String
    "type": "string"         // required, String (SCHOOL | TUTOR)
  },
  "mode": "string",          // required, String (ONLINE | OFFLINE)
  "is_active": true          // required, Bool
}
```

### HTTP Status Codes
| Status | Meaning |
|--------|---------|
| 200 | Success |
| 404 | Course not found |

---

## 8. GET /api/v1/courses/{course_id}/schedules

**Description**: Get schedule entries for a course

### Headers
| Header | Value | Required |
|--------|-------|----------|
| Content-Type | application/json | No |

### Path Parameters
| Name | Type | Required | Description |
|------|------|----------|-------------|
| course_id | int | Yes | Course ID |

### Success Response Schema (200 OK)
```json
[
  {
    "day_of_week": 0,      // required, Int (1-7, Monday=1)
    "time_from": "HH:mm",  // required, String (24h format)
    "time_to": "HH:mm"     // required, String (24h format)
  }
]
```

### HTTP Status Codes
| Status | Meaning |
|--------|---------|
| 200 | Success |
| 404 | Course not found |

---

## 9. GET /api/v1/courses/{course_id}/lessons

**Description**: Get list of course lessons

### Headers
| Header | Value | Required |
|--------|-------|----------|
| Content-Type | application/json | No |

### Path Parameters
| Name | Type | Required | Description |
|------|------|----------|-------------|
| course_id | int | Yes | Course ID |

### Success Response Schema (200 OK)
```json
[
  {
    "id": 0,                  // required, Int
    "title": "string",        // required, String
    "content_type": "string", // required, String (VIDEO | TEXT | PDF)
    "content_url": "string",  // optional, nullable, String (URL)
    "position": 0             // required, Int (order in course)
  }
]
```

### HTTP Status Codes
| Status | Meaning |
|--------|---------|
| 200 | Success |
| 404 | Course not found |

---

## 10. GET /api/v1/courses/{course_id}/assessments

**Description**: Get assessments/tests for a course

### Headers
| Header | Value | Required |
|--------|-------|----------|
| Content-Type | application/json | No |

### Path Parameters
| Name | Type | Required | Description |
|------|------|----------|-------------|
| course_id | int | Yes | Course ID |

### Success Response Schema (200 OK)
```json
[
  {
    "id": 0,             // required, Int
    "title": "string",   // required, String
    "type": "string",    // required, String (QUIZ | TEST | ASSIGNMENT)
    "max_score": 0       // required, Int
  }
]
```

### HTTP Status Codes
| Status | Meaning |
|--------|---------|
| 200 | Success |
| 404 | Course not found |

---

## 11. GET /api/v1/courses/{course_id}/reviews

**Description**: Get user reviews for a course

### Headers
| Header | Value | Required |
|--------|-------|----------|
| Content-Type | application/json | No |

### Path Parameters
| Name | Type | Required | Description |
|------|------|----------|-------------|
| course_id | int | Yes | Course ID |

### Success Response Schema (200 OK)
```json
[
  {
    "id": 0,                          // required, Int
    "user": {                         // required, nested object
      "id": 0,                        // required, Int
      "full_name": "string"           // required, String
    },
    "rating": 0,                      // required, Int (1-5)
    "comment": "string",              // optional, nullable, String
    "created_at": "ISO8601 datetime"  // required, String
  }
]
```

### HTTP Status Codes
| Status | Meaning |
|--------|---------|
| 200 | Success |
| 404 | Course not found |

---

## 12. POST /api/v1/enrollments

**Description**: Enroll current user in a course

### Headers
| Header | Value | Required |
|--------|-------|----------|
| Authorization | Bearer \<token\> | Yes |
| Content-Type | application/json | Yes |

### Request Body Schema
```json
{
  "course_id": 0  // required, Int
}
```

### Success Response Schema (201 Created)
```json
{
  "id": 0,                           // required, Int
  "user_id": 0,                      // required, Int
  "course_id": 0,                    // required, Int
  "status": "string",                // required, String (ACTIVE | CANCELLED | COMPLETED)
  "enrolled_at": "ISO8601 datetime"  // required, String
}
```

### HTTP Status Codes
| Status | Meaning |
|--------|---------|
| 201 | Created successfully |
| 401 | Unauthorized |
| 403 | No active subscription |
| 404 | Course not found |
| 409 | Already enrolled |

---

## 13. GET /api/v1/me/enrollments

**Description**: Get current user's enrollments

### Headers
| Header | Value | Required |
|--------|-------|----------|
| Authorization | Bearer \<token\> | Yes |

### Success Response Schema (200 OK)
```json
[
  {
    "id": 0,                           // required, Int
    "course": {                        // required, nested object
      "id": 0,                         // required, Int
      "title": "string",               // required, String
      "mode": "string"                 // required, String (ONLINE | OFFLINE)
    },
    "status": "string",                // required, String (ACTIVE | CANCELLED | COMPLETED)
    "enrolled_at": "ISO8601 datetime"  // required, String
  }
]
```

### HTTP Status Codes
| Status | Meaning |
|--------|---------|
| 200 | Success |
| 401 | Unauthorized |

---

## 14. DELETE /api/v1/enrollments/{enrollment_id}

**Description**: Cancel enrollment (unsubscribe from course)

### Headers
| Header | Value | Required |
|--------|-------|----------|
| Authorization | Bearer \<token\> | Yes |

### Path Parameters
| Name | Type | Required | Description |
|------|------|----------|-------------|
| enrollment_id | int | Yes | Enrollment ID |

### Success Response Schema (204 No Content)
*No response body*

### HTTP Status Codes
| Status | Meaning |
|--------|---------|
| 204 | Deleted successfully |
| 401 | Unauthorized |
| 403 | Enrollment doesn't belong to user |
| 404 | Enrollment not found |

---

## 15. GET /api/v1/me/subscription

**Description**: Get current user's subscription

### Headers
| Header | Value | Required |
|--------|-------|----------|
| Authorization | Bearer \<token\> | Yes |

### Success Response Schema (200 OK)
```json
{
  "id": 0,                           // required, Int
  "user_id": 0,                      // required, Int
  "tier": "string",                  // required, String (BASIC | PREMIUM)
  "is_active": true,                 // required, Bool
  "starts_at": "ISO8601 datetime",   // required, String
  "expires_at": "ISO8601 datetime"   // required, String
}
```

### HTTP Status Codes
| Status | Meaning |
|--------|---------|
| 200 | Success |
| 401 | Unauthorized |
| 404 | No subscription found |

---

## 16. POST /api/v1/subscriptions

**Description**: Create or renew subscription

### Headers
| Header | Value | Required |
|--------|-------|----------|
| Authorization | Bearer \<token\> | Yes |
| Content-Type | application/json | Yes |

### Request Body Schema
```json
{
  "tier": "string",         // required, String (BASIC | PREMIUM)
  "duration_months": 0      // required, Int
}
```

### Success Response Schema (201 Created / 200 OK)
```json
{
  "id": 0,                           // required, Int
  "user_id": 0,                      // required, Int
  "tier": "string",                  // required, String (BASIC | PREMIUM)
  "is_active": true,                 // required, Bool
  "starts_at": "ISO8601 datetime",   // required, String
  "expires_at": "ISO8601 datetime"   // required, String
}
```

### HTTP Status Codes
| Status | Meaning |
|--------|---------|
| 200 | Updated existing subscription |
| 201 | Created new subscription |
| 400 | Invalid data |
| 401 | Unauthorized |

---

## 17. POST /api/v1/courses/{course_id}/reviews

**Description**: Create a review for a course

### Headers
| Header | Value | Required |
|--------|-------|----------|
| Authorization | Bearer \<token\> | Yes |
| Content-Type | application/json | Yes |

### Path Parameters
| Name | Type | Required | Description |
|------|------|----------|-------------|
| course_id | int | Yes | Course ID |

### Request Body Schema
```json
{
  "rating": 0,       // required, Int (1-5)
  "comment": "string" // required, String
}
```

### Success Response Schema (201 Created)
```json
{
  "id": 0,                           // required, Int
  "user_id": 0,                      // required, Int
  "course_id": 0,                    // required, Int
  "rating": 0,                       // required, Int (1-5)
  "comment": "string",               // required, String
  "created_at": "ISO8601 datetime"   // required, String
}
```

### HTTP Status Codes
| Status | Meaning |
|--------|---------|
| 201 | Created successfully |
| 401 | Unauthorized |
| 403 | Not enrolled in course |
| 404 | Course not found |
| 409 | Review already exists |

---

## 18. POST /api/v1/courses/{course_id}/assessments/{assessment_id}/submit

**Description**: Submit assessment result

### Headers
| Header | Value | Required |
|--------|-------|----------|
| Authorization | Bearer \<token\> | Yes |
| Content-Type | application/json | Yes |

### Path Parameters
| Name | Type | Required | Description |
|------|------|----------|-------------|
| course_id | int | Yes | Course ID |
| assessment_id | int | Yes | Assessment ID |

### Request Body Schema
```json
{
  "score": 0  // required, Int
}
```

### Success Response Schema (200 OK)
```json
{
  "id": 0,                           // required, Int
  "assessment_id": 0,                // required, Int
  "user_id": 0,                      // required, Int
  "score": 0,                        // required, Int
  "passed": true,                    // required, Bool
  "created_at": "ISO8601 datetime"   // required, String
}
```

### HTTP Status Codes
| Status | Meaning |
|--------|---------|
| 200 | Submitted successfully |
| 401 | Unauthorized |
| 403 | Not enrolled in course |
| 404 | Course or assessment not found |
| 409 | Result already submitted |

---

## 19. GET /api/v1/subjects

**Description**: Get list of all subjects

### Headers
| Header | Value | Required |
|--------|-------|----------|
| Content-Type | application/json | No |

### Success Response Schema (200 OK)
```json
[
  {
    "id": 0,             // required, Int
    "name": "string",    // required, String
    "category": "string" // optional, nullable, String
  }
]
```

### HTTP Status Codes
| Status | Meaning |
|--------|---------|
| 200 | Success |
| 500 | Internal server error |

---

## Swift Type Mappings

| JSON Type | Swift Type | Notes |
|-----------|------------|-------|
| `int` (required) | `Int` | |
| `int` (optional) | `Int?` | |
| `string` (required) | `String` | |
| `string` (optional) | `String?` | |
| `number` (required) | `Double` | For decimals like rating |
| `number` (optional) | `Double?` | |
| `boolean` (required) | `Bool` | |
| `boolean` (optional) | `Bool?` | |
| `ISO8601 datetime` | `Date` | Use `.iso8601` strategy |
| `YYYY-MM-DD` | `String` | Parse manually or custom decoder |
| `HH:mm` | `String` | Time string, parse as needed |
| `array` | `[T]` | Empty array `[]` if no items |
| `nested object` (required) | `T` | Nested Codable struct |
| `nested object` (optional) | `T?` | |

---

## Enums for Swift

```swift
enum UserRole: String, Codable {
    case student = "STUDENT"
    case provider = "PROVIDER"
    case admin = "ADMIN"
}

enum ProviderType: String, Codable {
    case school = "SCHOOL"
    case tutor = "TUTOR"
}

enum CourseMode: String, Codable {
    case online = "ONLINE"
    case offline = "OFFLINE"
}

enum EnrollmentStatus: String, Codable {
    case active = "ACTIVE"
    case cancelled = "CANCELLED"
    case completed = "COMPLETED"
}

enum SubscriptionTier: String, Codable {
    case basic = "BASIC"
    case premium = "PREMIUM"
}

enum AssessmentType: String, Codable {
    case quiz = "QUIZ"
    case test = "TEST"
    case assignment = "ASSIGNMENT"
}

enum ContentType: String, Codable {
    case video = "VIDEO"
    case text = "TEXT"
    case pdf = "PDF"
}
```

---

## JSONDecoder Configuration

```swift
let decoder = JSONDecoder()
decoder.keyDecodingStrategy = .convertFromSnakeCase
decoder.dateDecodingStrategy = .iso8601
```

> **Important**: With `.convertFromSnakeCase`, do NOT add explicit `CodingKeys` for snake_case fields. The decoder handles conversion automatically.
