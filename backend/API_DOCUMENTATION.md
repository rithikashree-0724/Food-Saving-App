# Smart Food Saver API Documentation

Base URL: `http://<SERVER_ORIGIN>/api`

## Auth
- `POST /auth/register`
- `POST /auth/login`
- `POST /auth/verify-otp`
- `POST /auth/resend-otp`
- `POST /auth/forgot-password`
- `POST /auth/reset-password`

## Food
- `POST /food/add` (Donor/Admin)
- `GET /food/donor-stats` (Donor/Admin)
- `GET /food/analytics` (Donor/Admin)
- `GET /food/available`
- `GET /food/safety-check/:id`
- `PUT /food/inventory/:id` (Donor/Admin)
- `GET /food/receipt/:id`
- `GET /food/verification/:id`
- `POST /food/verify-delivery/:id` (Volunteer/NGO/Admin)
- `POST /food/verify-qr` (Volunteer/NGO/Admin)

## NGO
- `GET /ngo/dashboard` (NGO/Admin)
- `GET /ngo/profile` (NGO/Admin)
- `PUT /ngo/profile` (NGO/Admin)
- `POST /ngo/request` (NGO/Admin)
- `POST /ngo/confirm-delivery` (NGO/Admin)

NGO profile supports:
- `org_name`
- `address`
- `capacity`
- `urgency_level`
- `latitude`, `longitude`
- `operating_hours`
- `auto_accept_requests`
- `min_capacity_alert`
- `contact_email`, `contact_phone`

## Volunteer
- `GET /volunteer/tasks` (Volunteer/Admin)
- `POST /volunteer/accept-task` (Volunteer/Admin)
- `POST /volunteer/reject-task` (Volunteer/Admin)
- `POST /volunteer/update-status` (Volunteer/Admin)
- `PUT /volunteer/availability` (Volunteer/Admin)

`POST /volunteer/update-status` accepts optional live location:
- `latitude`
- `longitude`
- `eta`

## Notifications
- `GET /notifications`
- `PUT /notifications/:id/read`
- `GET /notifications/preferences/me`
- `PUT /notifications/preferences/me`
- `POST /notifications/pickup-reminder`
- `POST /notifications/device-token`
- `DELETE /notifications/device-token`

## Admin
- `GET /admin/dashboard` (Admin)
- `GET /admin/users` (Admin)
- `PUT /admin/users/:id/role` (Admin)
- `PUT /admin/users/:id/active` (Admin)

## Required Headers
- `Authorization: Bearer <JWT>`
- `Content-Type: application/json`

## Notes
- OTP returned in API response for dev/testing flow.
- Device push notifications require Firebase configuration on backend + frontend.
- Socket.io is used for real-time status updates and notifications.
