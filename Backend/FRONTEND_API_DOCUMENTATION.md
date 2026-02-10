# Frontend API Documentation

This document describes backend API behavior for frontend developers. Follow these specifications exactly. Ambiguity is considered a bug — if something is unclear, ask before implementing.

---

## 1. AI LESSON GENERATION

### Endpoint
`POST /api/v1/ai/generate/lesson`

### Authentication
Required. Bearer token in Authorization header.

### What Frontend Must Send

| Field | Required | Type | Constraints | Description |
|-------|----------|------|-------------|-------------|
| course_id | YES | integer | Must exist | The course to add the lesson to |
| type | YES | string | "ARTICLE" or "VIDEO" | Content type of the generated lesson |
| topic | YES | string | 5-200 characters | The topic for AI to generate content about |
| include_quiz | NO | boolean | default: false | Whether to also generate a quiz |
| quiz_config | CONDITIONAL | object | Required if include_quiz is true | Quiz configuration (see below) |

### Quiz Config Object (when include_quiz is true)

| Field | Required | Type | Constraints | Description |
|-------|----------|------|------------|-------------|
| questions_count | NO | integer | 1-20, default: 5 | Number of questions to generate |
| type | NO | string | "QUIZ", "TEST", or "EXAM", default: "QUIZ" | Assessment type |

### Critical Rules

- If `include_quiz` is `true` but `quiz_config` is missing, the request will still succeed with default quiz settings.
- If `topic` is shorter than 5 characters or longer than 200 characters, the backend returns HTTP 422.
- If `type` is not exactly "ARTICLE" or "VIDEO" (case-sensitive), the backend returns HTTP 422.
- The frontend must NOT send `is_active` — AI-generated lessons are ALWAYS created as drafts (`is_active: false`).

### What Frontend Receives

On success (HTTP 201), the response contains the created lesson:

| Field | Type | Description |
|-------|------|-------------|
| id | integer | Unique lesson identifier |
| title | string | AI-generated title |
| content_type | string | "ARTICLE" or "VIDEO" |
| content_url | string or null | URL if VIDEO type |
| content_text | string or null | Text content if ARTICLE type |
| position | integer | Order position in course |
| generated_by_ai | boolean | Always `true` for AI lessons |
| is_active | boolean | Always `false` for AI lessons (draft state) |
| assessment | object or null | Linked quiz if generated |

### Common Frontend Mistakes

- Sending `type` in lowercase ("article") — must be uppercase ("ARTICLE")
- Omitting `course_id` — results in HTTP 422
- Sending empty `topic` — results in HTTP 422
- Assuming lesson is published after creation — it is NOT, it is a draft

---

## 2. AI QUIZ GENERATION

### Endpoint
`POST /api/v1/ai/generate/quiz`

### Authentication
Required. Bearer token in Authorization header.

### What Frontend Must Send

| Field | Required | Type | Constraints | Description |
|-------|----------|------|------------|-------------|
| lesson_id | YES | integer | Must exist | The lesson to attach the quiz to |
| quiz_config | YES | object | Required | Quiz configuration object |
| topic_context | NO | string | Any length | Extra context if lesson content is sparse |

### Quiz Config Object (REQUIRED)

| Field | Required | Type | Constraints | Description |
|-------|----------|------|------------|-------------|
| questions_count | NO | integer | 1-20, default: 5 | Number of questions |
| type | NO | string | "QUIZ", "TEST", or "EXAM", default: "QUIZ" | Assessment type |

### Critical Rules

- The `quiz_config` object is REQUIRED. Unlike AI lesson generation where it is optional, here it is mandatory.
- If `quiz_config` is missing entirely, the backend returns HTTP 422.
- Each lesson can have only ONE assessment. If a quiz already exists for this lesson, the backend returns HTTP 409 Conflict.
- The quiz uses the lesson's content as context. If the lesson has minimal content, provide `topic_context` for better results.

### What Frontend Receives

On success (HTTP 201):

| Field | Type | Description |
|-------|------|-------------|
| id | integer | Assessment identifier |
| title | string | Generated quiz title |
| type | string | "QUIZ", "TEST", or "EXAM" |
| max_score | integer | Maximum possible score (100) |
| lesson_id | integer | The linked lesson ID |
| course_id | integer | The parent course ID |

### Common Frontend Mistakes

- Sending empty object `{}` instead of proper request body
- Omitting `quiz_config` entirely — this is REQUIRED here
- Trying to generate a second quiz for a lesson that already has one

---

## 3. LESSON VISIBILITY RULES

### Who Sees What

| User Role | Sees Active Lessons | Sees Draft Lessons |
|-----------|--------------------|--------------------|
| Not authenticated | YES | NO |
| Student (any) | YES | NO |
| Provider (not owner) | YES | NO |
| Provider (course owner) | YES | YES |
| Admin | YES | YES |

### How It Works

- The backend automatically filters lessons based on the authenticated user.
- Providers only see drafts for courses THEY own.
- The frontend must NOT filter lessons locally based on `is_active`.
- The frontend must display whatever the backend returns.
- If an authenticated user should see drafts, they will be included in the response.

### Critical Rules

- Authentication is OPTIONAL for listing lessons — unauthenticated requests only see active lessons.
- The frontend must send the Authorization header if the user is logged in.
- If the header is missing, the user is treated as unauthenticated (sees only active lessons).
- The backend determines visibility. The frontend must NOT second-guess this.

### What Frontend Receives

The `GET /api/v1/courses/{course_id}/lessons` endpoint returns an array of lessons. Each lesson includes:

| Field | Type | Description |
|-------|------|-------------|
| id | integer | Lesson identifier |
| title | string | Lesson title |
| content_type | string | "ARTICLE", "VIDEO", or "FILE" |
| content_url | string or null | URL for video/file content |
| content_text | string or null | Text for article content |
| position | integer or null | Display order |
| generated_by_ai | boolean | Whether AI created this lesson |
| is_active | boolean | true = published, false = draft |
| assessment | object or null | Linked assessment if exists |

### How Frontend Should Use is_active

- Display a "Draft" badge or indicator when `is_active` is `false`
- Allow publish/unpublish actions only for course owners
- NEVER hide lessons based on `is_active` — show everything the backend returns

---

## 4. LESSON ACTIVATION / PUBLISHING

### Endpoint
`PUT /api/v1/courses/{course_id}/lessons/{lesson_id}`

### Authentication
Required. Only course owner or admin can update.

### What Frontend Must Send

To publish (activate) a draft lesson:

| Field | Required | Type | Value |
|-------|----------|------|-------|
| is_active | YES | boolean | `true` to publish, `false` to unpublish |

To update other fields (any can be combined):

| Field | Required | Type | Description |
|-------|----------|------|-------------|
| title | NO | string | New title |
| content_type | NO | string | "ARTICLE", "VIDEO", or "FILE" |
| content_url | NO | string | New URL |
| content_text | NO | string | New text content |
| position | NO | integer | New position |
| is_active | NO | boolean | Publish state |

### Critical Rules

- To publish a draft lesson, send `{"is_active": true}` — no other fields required.
- The request body must be valid JSON. Empty body or malformed JSON returns HTTP 422.
- The `lesson_id` in the URL must belong to the `course_id` in the URL, otherwise HTTP 404.
- Only the course owner or admin can update. Others receive HTTP 403.

### What Frontend Receives

On success (HTTP 200), the full updated lesson object is returned with all fields including the new `is_active` value.

### Common Frontend Mistakes

- Sending only the URL without a request body
- Sending `is_active` as a string ("true") instead of boolean (true)
- Trying to update a lesson that belongs to a different course
- Not including Authorization header

---

## 5. USER DATA UPDATE

### Endpoint
`PATCH /api/v1/users/{user_id}`

### Authentication
Required. Users can only update their own profile. Admins can update any user.

### What Frontend Must Send

All fields are optional. Only send fields that need to change.

| Field | Required | Type | Constraints | Description |
|-------|----------|------|-------------|-------------|
| full_name | NO | string | Any | User's display name |
| birth_date | NO | string | ISO date format (YYYY-MM-DD) | Birth date |
| grade | NO | string | Any | Educational grade/level |

### Critical Rules

- You CANNOT change `email` through this endpoint.
- You CANNOT change `role` through this endpoint (no privilege escalation).
- You CANNOT change `password` through this endpoint.
- The `user_id` in the URL must match the authenticated user's ID (unless admin).
- If `user_id` does not match and user is not admin, HTTP 403 is returned.

### What Frontend Receives

On success (HTTP 200):

| Field | Type | Description |
|-------|------|-------------|
| id | integer | User identifier |
| email | string | User email (read-only) |
| full_name | string | Updated display name |
| role | string | "STUDENT", "PROVIDER", or "ADMIN" (read-only) |
| birth_date | string or null | Birth date in ISO format |
| grade | string or null | Educational grade |

### Common Frontend Mistakes

- Trying to change email or password through this endpoint
- Using a different user_id than the logged-in user (non-admin)
- Sending date in wrong format (must be YYYY-MM-DD)

---

## 5a. PASSWORD CHANGE

### Endpoint
`POST /api/v1/users/{user_id}/change-password`

### Authentication
Required. Users can ONLY change their own password. Admins CANNOT change other users' passwords via this endpoint.

### What Frontend Must Send

| Field | Required | Type | Constraints | Description |
|-------|----------|------|-------------|-------------|
| old_password | YES | string | Any | Current password for verification |
| new_password | YES | string | 8-64 chars, 1 uppercase, 1 digit | New password |

### Password Requirements
- Minimum 8 characters
- Maximum 64 characters
- At least 1 uppercase letter
- At least 1 digit

### What Frontend Receives

On success (HTTP 200):
```json
{"ok": true, "message": "Password changed successfully"}
```

### Error Responses

| Status | Condition |
|--------|-----------|
| 400 | Current password is incorrect |
| 403 | Trying to change another user's password |
| 422 | New password doesn't meet requirements |

### Critical Rules

- Users can ONLY change their OWN password
- Admins cannot change other users' passwords here (security by design)
- Old password MUST be verified before change
- New password is validated for strength requirements

---

## 6. REQUIRED RELOAD BEHAVIOR

### Rule

After ANY create, update, or delete operation, the frontend MUST reload the affected data from the server.

### Why

- The backend is the source of truth.
- Local state can become stale.
- Other users or background processes may have modified data.
- The backend may have applied transformations (generated IDs, timestamps, positions).

### Specific Reload Requirements

| Operation | What To Reload |
|-----------|---------------|
| AI generate lesson | Reload course lessons list |
| AI generate quiz | Reload the specific lesson (for assessment field) |
| Create lesson | Reload course lessons list |
| Update lesson | Reload the specific lesson OR lessons list |
| Delete lesson | Reload course lessons list |
| Activate/publish lesson | Reload the specific lesson OR lessons list |
| Update user | Reload user profile |

### How To Reload

Call the appropriate GET endpoint immediately after a successful mutation:

- Lessons: `GET /api/v1/courses/{course_id}/lessons`
- Single lesson: Update is returned in response, but reload list if needed
- User: `GET /api/v1/users/{user_id}`

### Critical Rules

- Do NOT rely solely on optimistic updates.
- Do NOT assume the create/update response contains all relationships.
- The mutation response may be sufficient for immediate UI feedback, but a full reload ensures consistency.
- If the reload fails, display an error and prompt the user to refresh.

---

## 7. COURSE SCHEDULE MANAGEMENT

### Overview
Providers can manage course schedules (weekly time slots). Each schedule entry represents one time slot on a specific day of the week.

### Get Schedule
`GET /api/v1/courses/{course_id}/schedules`

**Authentication:** Optional (public endpoint)

**Response:** Array of schedule entries:

| Field | Type | Description |
|-------|------|-------------|
| id | integer | Schedule entry identifier (use for update/delete) |
| day_of_week | integer | 1 (Monday) to 7 (Sunday) |
| time_from | string | Start time in "HH:MM" format |
| time_to | string | End time in "HH:MM" format |

---

### Create Schedule Entry
`POST /api/v1/courses/{course_id}/schedules`

**Authentication:** Required. Course owner or admin only.

**What Frontend Must Send:**

| Field | Required | Type | Constraints | Description |
|-------|----------|------|-------------|-------------|
| course_id | YES | integer | Must match URL | The course ID |
| day_of_week | NO | integer | 1-7 | Day of week (1=Monday, 7=Sunday) |
| time_from | YES | string | "HH:MM:SS" format | Start time |
| time_to | YES | string | "HH:MM:SS" format | End time |

**Example Request Body:**
```json
{
  "course_id": 11,
  "day_of_week": 2,
  "time_from": "16:00:00",
  "time_to": "17:30:00"
}
```

**Response (201):** Created schedule entry with `id` field.

---

### Update Schedule Entry
`PUT /api/v1/courses/{course_id}/schedules/{schedule_id}`

**Authentication:** Required. Course owner or admin only.

**What Frontend Must Send:** Any combination of:

| Field | Required | Type | Description |
|-------|----------|------|-------------|
| day_of_week | NO | integer | New day (1-7) |
| time_from | NO | string | New start time ("HH:MM:SS") |
| time_to | NO | string | New end time ("HH:MM:SS") |

**Response (200):** Updated schedule entry.

---

### Delete Schedule Entry
`DELETE /api/v1/courses/{course_id}/schedules/{schedule_id}`

**Authentication:** Required. Course owner or admin only.

**Response (200):** `{"ok": true}`

---

### Critical Rules

- Time format for CREATE/UPDATE must be "HH:MM:SS" (e.g., "16:00:00")
- Time format in GET response is "HH:MM" (e.g., "16:00")
- `day_of_week` values: 1=Monday, 2=Tuesday, ..., 7=Sunday
- Multiple entries per day are allowed (e.g., morning and afternoon sessions)
- Only course owner or admin can create/update/delete
- Anyone can read schedule (public endpoint)

### Frontend Implementation Notes

- Display schedule as a weekly grid or list
- For each day, allow adding multiple time slots
- To add: call POST with day + times
- To update: call PUT with schedule_id
- To remove: call DELETE with schedule_id
- Reload schedule after any mutation

---

## COMMON HTTP STATUS CODES

| Code | Meaning | Frontend Action |
|------|---------|-----------------|
| 200 | Success (update) | Use response data |
| 201 | Success (create) | Use response data, reload list |
| 400 | Bad request (validation logic) | Show error message |
| 401 | Not authenticated | Redirect to login |
| 403 | Not authorized | Show permission denied message |
| 404 | Resource not found | Show not found message |
| 409 | Conflict (duplicate) | Show conflict message (e.g., quiz already exists) |
| 422 | Validation error (malformed request) | Check request body format |
| 500 | Server error | Show generic error, allow retry |
| 502 | AI generation failed | Show AI error, allow retry |

---

## SUMMARY OF CRITICAL POINTS

1. AI-generated lessons are ALWAYS created as drafts (`is_active: false`)
2. To publish a draft, send `PUT` with `{"is_active": true}`
3. Lesson visibility is determined by backend, not frontend
4. Frontend must NOT filter lessons locally by `is_active`
5. `quiz_config` is REQUIRED for standalone quiz generation, optional for lesson generation
6. All enum values are UPPERCASE: "ARTICLE", "VIDEO", "QUIZ", etc.
7. Dates must be in ISO format: YYYY-MM-DD
8. Boolean values must be actual booleans, not strings
9. Reload data after every mutation
10. Empty or malformed request bodies return HTTP 422
