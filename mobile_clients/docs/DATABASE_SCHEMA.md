# ArtisanHub — Firestore Database Schema

## users/{uid}

| Field | Type | Notes |
|---|---|---|
| email | string | |
| fullName | string | |
| phone | string | |
| role | string | `client` \| `artisan` \| `admin` |
| photoUrl | string? | |
| fcmToken | string? | |
| isActive | bool | default true |
| isSuspended | bool | default false |
| createdAt | timestamp | |
| updatedAt | timestamp | |

## clients/{uid}

| Field | Type | Notes |
|---|---|---|
| fullName, email, phone | string | |
| photoUrl | string? | |
| address, city, state | string? | |
| latitude, longitude | number? | |
| totalBookings | number | |
| favoriteArtisanIds | string[] | |
| createdAt, updatedAt | timestamp | |

## artisans/{uid}

| Field | Type | Notes |
|---|---|---|
| fullName, email, phone | string | |
| businessName, trade, categoryId | string | |
| serviceDescription | string | |
| skills, serviceCategories, certifications, operatingAreas, portfolioUrls | string[] | |
| yearsOfExperience | number | |
| minPrice, maxPrice | number? | |
| address, city, state | string? | |
| latitude, longitude | number? | |
| averageRating | number | |
| totalReviews, totalBookings, completedBookings | number | |
| totalEarnings | number | Display only (no online pay) |
| status | string | `pending` \| `approved` \| `suspended` \| `rejected` |
| isAvailable, acceptsEmergency | bool | |
| ratingBreakdown | map | keys `1`–`5` → counts |
| searchKeywords | string[] | For arrayContains search |
| createdAt, updatedAt | timestamp | |

## categories/{id}

| Field | Type |
|---|---|
| name, icon | string |
| description | string? |
| isActive | bool |
| artisanCount, sortOrder | number |
| createdAt | timestamp |

## bookings/{id}

| Field | Type | Notes |
|---|---|---|
| clientId, clientName, clientPhone | string | |
| artisanId, artisanName, artisanBusinessName, artisanPhone | string | |
| trade, categoryId | string | |
| preferredDate | timestamp | |
| preferredTime | string | e.g. `09:00 AM` |
| address, description | string | |
| city | string? | |
| latitude, longitude | number? | |
| imageUrls | string[] | |
| status | string | pending/accepted/rejected/in_progress/completed/cancelled/rescheduled |
| isEmergency | bool | |
| estimatedCost, finalCost | number? | |
| rejectionReason, cancellationReason, rescheduleNote | string? | |
| completedAt | timestamp? | |
| hasReview | bool | |
| certificateUrl | string? | |
| createdAt, updatedAt | timestamp | |

## reviews/{id}

| Field | Type |
|---|---|
| bookingId, clientId, clientName, artisanId | string |
| rating | number (1–5) |
| comment | string |
| photoUrls | string[] |
| isReported, isHidden | bool |
| reportReason | string? |
| createdAt, updatedAt | timestamp |

## notifications/{id}

| Field | Type |
|---|---|
| userId, title, body, type | string |
| referenceId | string? |
| data | map |
| isRead | bool |
| createdAt | timestamp |

## conversations/{id}

| Field | Type |
|---|---|
| participantIds | string[] |
| participantNames | map\<string,string\> |
| participantPhotos | map |
| lastMessage, lastSenderId | string |
| lastMessageAt | timestamp |
| unreadCounts | map\<string,number\> |
| bookingId | string? |

### conversations/{id}/messages/{messageId}

| Field | Type |
|---|---|
| conversationId, senderId, senderName, receiverId, text | string |
| imageUrl | string? |
| isRead | bool |
| createdAt | timestamp |

## favorites/{id}

| Field | Type |
|---|---|
| clientId, artisanId | string |
| createdAt | timestamp |

## availability/{artisanId}

| Field | Type |
|---|---|
| artisanId | string |
| weeklySchedule | map of day → `{isAvailable, startTime, endTime}` |
| blockedDates | timestamp[] |
| updatedAt | timestamp |

## portfolio/{id}

| Field | Type |
|---|---|
| artisanId, title, imageUrl | string |
| description | string |
| categoryId | string? |
| createdAt | timestamp |

## activity_logs/{id}

| Field | Type |
|---|---|
| actorId, actorName, action, targetType, description | string |
| targetId | string? |
| createdAt | timestamp |
